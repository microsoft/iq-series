"""Create the Contoso Robotics lakehouse and load deterministic Delta tables.

This script seeds the structured operational data used by the Fabric IQ
cookbook: a small fleet-maintenance dataset for a fictional warehouse
robotics company, "Contoso Robotics". The tables are loaded into a Fabric
lakehouse as managed Delta tables so they can be bound to a gen 2 (TMDL)
ontology by create-fabric-iq-ontology.py.
"""

import argparse
import io
import json
import os
import time
import warnings
from pathlib import Path
from typing import Any

import pyarrow as pa
import pyarrow.parquet as pq
from azure.core.credentials import TokenCredential
from azure.identity import AzureDeveloperCliCredential, DefaultAzureCredential
from azure.storage.filedatalake import DataLakeServiceClient
from dotenv import load_dotenv, set_key

warnings.filterwarnings("ignore", category=SyntaxWarning, module=r"microsoft_fabric_api\..*")

from microsoft_fabric_api import FabricClient  # noqa: E402
from microsoft_fabric_api.generated.lakehouse.models import (  # noqa: E402
    CreateLakehouseRequest,
    LoadTableRequest,
    Parquet,
)

REPO_ROOT = Path(__file__).parents[2]
ENV_PATH = REPO_ROOT / ".env"
ONELAKE_DFS_URL = "https://onelake.dfs.fabric.microsoft.com"
PORTAL_BASE_URL = "https://app.fabric.microsoft.com"
LAKEHOUSE_NAME = "ContosoRoboticsOps"


def require_env(name: str) -> str:
    """Return a required environment setting."""
    value = os.getenv(name, "").strip()
    if not value:
        raise RuntimeError(f"{name} is required for Fabric deployment.")
    return value


def create_credential(tenant_id: str) -> TokenCredential:
    """Use a service principal when configured, otherwise azd/az login."""
    if os.getenv("AZURE_CLIENT_ID") and os.getenv("AZURE_CLIENT_SECRET"):
        return DefaultAzureCredential()
    return AzureDeveloperCliCredential(tenant_id=tenant_id)


# Deterministic sample fleet data. Keep this small and legible: the goal is
# to teach ontology gen 2 concepts, not to model a realistic fleet.
WAREHOUSES = [
    {"WarehouseID": "WH-SEA", "Name": "Seattle Fulfillment Center", "Region": "West"},
    {"WarehouseID": "WH-ATL", "Name": "Atlanta Fulfillment Center", "Region": "East"},
]

SUPPLIERS = [
    {"SupplierID": "SUP-NX", "Name": "Nexus Actuation", "Country": "United States"},
    {"SupplierID": "SUP-HV", "Name": "Helvex Robotics Parts", "Country": "Germany"},
]

COMPONENTS = [
    {"ComponentID": "CMP-ARM-1", "Name": "Articulated Gripper Arm", "Category": "End Effector", "SupplierID": "SUP-NX"},
    {"ComponentID": "CMP-DRV-1", "Name": "Drive Wheel Motor", "Category": "Drivetrain", "SupplierID": "SUP-HV"},
    {"ComponentID": "CMP-SNS-1", "Name": "LIDAR Navigation Sensor", "Category": "Sensor", "SupplierID": "SUP-HV"},
]

ROBOTS = [
    {"RobotID": "RBT-1007", "Model": "ContosoBot X2", "Status": "Active", "WarehouseID": "WH-SEA"},
    {"RobotID": "RBT-1012", "Model": "ContosoBot X2", "Status": "Active", "WarehouseID": "WH-SEA"},
    {"RobotID": "RBT-2004", "Model": "ContosoBot X3", "Status": "Maintenance", "WarehouseID": "WH-ATL"},
]

ROBOT_COMPONENTS = [
    {"RobotID": "RBT-1007", "ComponentID": "CMP-ARM-1"},
    {"RobotID": "RBT-1007", "ComponentID": "CMP-DRV-1"},
    {"RobotID": "RBT-1012", "ComponentID": "CMP-DRV-1"},
    {"RobotID": "RBT-1012", "ComponentID": "CMP-SNS-1"},
    {"RobotID": "RBT-2004", "ComponentID": "CMP-DRV-1"},
    {"RobotID": "RBT-2004", "ComponentID": "CMP-SNS-1"},
]

MAINTENANCE_ORDERS = [
    {"OrderID": "MO-5001", "RobotID": "RBT-2004", "ComponentID": "CMP-DRV-1", "Status": "Open", "ScheduledDate": "2026-10-12"},
    {"OrderID": "MO-5002", "RobotID": "RBT-1012", "ComponentID": "CMP-SNS-1", "Status": "Completed", "ScheduledDate": "2026-09-30"},
]

TABLE_SCHEMAS = {
    "Warehouse": pa.schema(
        [
            pa.field("WarehouseID", pa.string(), nullable=False),
            pa.field("Name", pa.string()),
            pa.field("Region", pa.string()),
        ]
    ),
    "Supplier": pa.schema(
        [
            pa.field("SupplierID", pa.string(), nullable=False),
            pa.field("Name", pa.string()),
            pa.field("Country", pa.string()),
        ]
    ),
    "Component": pa.schema(
        [
            pa.field("ComponentID", pa.string(), nullable=False),
            pa.field("Name", pa.string()),
            pa.field("Category", pa.string()),
            pa.field("SupplierID", pa.string()),
        ]
    ),
    "Robot": pa.schema(
        [
            pa.field("RobotID", pa.string(), nullable=False),
            pa.field("Model", pa.string()),
            pa.field("Status", pa.string()),
            pa.field("WarehouseID", pa.string()),
        ]
    ),
    "RobotComponent": pa.schema(
        [
            pa.field("RobotID", pa.string(), nullable=False),
            pa.field("ComponentID", pa.string(), nullable=False),
        ]
    ),
    "MaintenanceOrder": pa.schema(
        [
            pa.field("OrderID", pa.string(), nullable=False),
            pa.field("RobotID", pa.string()),
            pa.field("ComponentID", pa.string()),
            pa.field("Status", pa.string()),
            pa.field("ScheduledDate", pa.string()),
        ]
    ),
}

TABLE_ROWS = {
    "Warehouse": WAREHOUSES,
    "Supplier": SUPPLIERS,
    "Component": COMPONENTS,
    "Robot": ROBOTS,
    "RobotComponent": ROBOT_COMPONENTS,
    "MaintenanceOrder": MAINTENANCE_ORDERS,
}


def build_tables() -> dict[str, pa.Table]:
    """Build Arrow tables for every lakehouse table from the sample rows."""
    return {
        name: pa.Table.from_pylist(TABLE_ROWS[name], schema=schema)
        for name, schema in TABLE_SCHEMAS.items()
    }


def find_lakehouse(client: FabricClient, workspace_id: str):
    """Find the configured lakehouse by display name."""
    return next(
        (
            item
            for item in client.lakehouse.items.list_lakehouses(workspace_id)
            if item.display_name == LAKEHOUSE_NAME
        ),
        None,
    )


def parquet_bytes(table: pa.Table) -> bytes:
    """Serialize one Arrow table as Parquet."""
    output = io.BytesIO()
    pq.write_table(table, output)
    return output.getvalue()


def run_fabric_operation(operation) -> None:
    """Run a Fabric long-running operation, tolerating the SDK's KeyError('status') bug.

    microsoft-fabric-api raises KeyError('status') from its result callback when the
    completion payload omits the status envelope, even though the operation finishes
    server-side. Treat that specific error as success.
    """
    try:
        operation()
    except KeyError:
        print("Fabric long-running operation returned no status; treating as complete.")


def upload_table(
    credential: TokenCredential,
    client: FabricClient,
    workspace_id: str,
    lakehouse_id: str,
    table_name: str,
    table: pa.Table,
) -> None:
    """Upload Parquet and overwrite one managed Delta table."""
    relative_path = f"Files/robotics-ops/{table_name}.parquet"
    filesystem = DataLakeServiceClient(
        account_url=ONELAKE_DFS_URL, credential=credential
    ).get_file_system_client(workspace_id)
    file_client = filesystem.get_file_client(f"{lakehouse_id}/{relative_path}")
    file_client.upload_data(parquet_bytes(table), overwrite=True)
    run_fabric_operation(
        lambda: client.lakehouse.tables.begin_load_table(
            workspace_id,
            lakehouse_id,
            table_name,
            LoadTableRequest(
                relative_path=relative_path,
                path_type="File",
                file_extension="parquet",
                mode="Overwrite",
                format_options=Parquet(),
            ),
        ).result()
    )


def wait_for_tables(
    client: FabricClient,
    workspace_id: str,
    lakehouse_id: str,
    expected_tables: set[str],
    attempts: int = 12,
) -> set[str]:
    """Wait for loaded Delta tables to appear in the Fabric catalog."""
    missing = expected_tables
    for attempt in range(1, attempts + 1):
        table_names = {
            item.name for item in client.lakehouse.tables.list_tables(workspace_id, lakehouse_id)
        }
        missing = expected_tables - table_names
        if not missing:
            return set()
        if attempt < attempts:
            print(f"Waiting for Fabric table catalog ({attempt}/{attempts}); missing {len(missing)} table(s)...")
            time.sleep(5)
    return missing


def create_lakehouse(client: FabricClient, workspace_id: str):
    """Create the lakehouse, tolerating the Fabric SDK long-running-operation bug.

    When microsoft-fabric-api raises KeyError('status') from its result callback, the
    lakehouse is still created server-side, so resolve it by name once it appears.
    """
    request = CreateLakehouseRequest(
        display_name=LAKEHOUSE_NAME,
        description="Synthetic fleet-maintenance data for Contoso Robotics.",
    )
    try:
        return client.lakehouse.items.begin_create_lakehouse(workspace_id, request).result
    except KeyError:
        print("Fabric create-lakehouse poller returned no status; resolving by name...")
    for attempt in range(1, 13):
        lakehouse = find_lakehouse(client, workspace_id)
        if lakehouse is not None:
            return lakehouse
        print(f"Waiting for lakehouse to appear ({attempt}/12)...")
        time.sleep(5)
    raise RuntimeError(f"Lakehouse '{LAKEHOUSE_NAME}' was not found after creation failed.")


def deploy() -> None:
    """Create or reuse the lakehouse and overwrite all fleet tables."""
    load_dotenv(ENV_PATH, override=False)
    tenant_id = os.getenv("FABRIC_TENANT_ID") or require_env("AZURE_TENANT_ID")
    workspace_id = require_env("FABRIC_WORKSPACE_ID")
    credential = create_credential(tenant_id)
    tables = build_tables()
    try:
        client = FabricClient(credential)
        lakehouse = find_lakehouse(client, workspace_id)
        if lakehouse is None:
            print(f"Creating lakehouse '{LAKEHOUSE_NAME}'...")
            lakehouse = create_lakehouse(client, workspace_id)
        else:
            print(f"Reusing lakehouse '{LAKEHOUSE_NAME}'.")

        for table_name, table in tables.items():
            print(f"Loading {table_name} ({table.num_rows} rows)...")
            upload_table(credential, client, workspace_id, lakehouse.id, table_name, table)

        missing = wait_for_tables(client, workspace_id, lakehouse.id, set(tables))
        if missing:
            raise RuntimeError(f"Fabric did not expose loaded tables: {sorted(missing)}")
    finally:
        credential.close()

    url = f"{PORTAL_BASE_URL}/groups/{workspace_id}/lakehouses/{lakehouse.id}?experience=fabric-developer"
    set_key(ENV_PATH, "FABRIC_LAKEHOUSE_ID", lakehouse.id, quote_mode="never")
    set_key(ENV_PATH, "FABRIC_LAKEHOUSE_URL", url, quote_mode="never")
    print(f"Lakehouse: {LAKEHOUSE_NAME} ({lakehouse.id})")
    print(f"Fabric UI: {url}")


def main() -> None:
    """Validate the sample tables locally and optionally deploy them."""
    parser = argparse.ArgumentParser()
    parser.add_argument("--validate-only", action="store_true", help="Build the tables without Fabric.")
    args = parser.parse_args()
    tables = build_tables()
    print(f"Validated {len(tables)} table(s): {', '.join(tables)}")
    if not args.validate_only:
        deploy()


if __name__ == "__main__":
    main()
