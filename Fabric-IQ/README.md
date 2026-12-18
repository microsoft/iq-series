<h1 align="center">Fabric IQ</h1>

**Fabric IQ** unifies business semantics across data, models, and systems to power intelligent agents and decisions grounded in a live, holistic view of the business.

This folder contains a hands-on Jupyter notebook cookbook covering **ontology gen 2** (the TMDL-based ontology format), the **Ontology Agent** that builds and evolves ontologies conversationally in the Fabric portal, and the two **MCP endpoints** that let any agent query Fabric IQ: the ontology's `ask_ontology` tool for relationship questions, and a published **Fabric data agent** for analytical questions.

> **👉 New here?** Follow the [Get Started](#-get-started) steps below to provision a Fabric lakehouse, ontology, and data agent, then open the [cookbook](./cookbook/) and run it end-to-end.

## 📓 Cookbook

| **Notebook** | **Description** |
|--------------|-----------------|
| [Fabric IQ: Query an ontology and a data agent through MCP](./cookbook/fabric-iq-ontology-and-data-agent.ipynb) | Inspect a gen 2 ontology, learn the Ontology Agent workflow, then query the ontology and a Fabric data agent through their MCP endpoints |

## 🚀 Get Started

### 1. Prerequisites

- A **Microsoft Fabric workspace** on a paid Fabric capacity (F2 or higher), with the [ontology tenant settings](https://learn.microsoft.com/fabric/iq/ontology/overview-tenant-settings) and [Fabric data agent tenant settings](https://learn.microsoft.com/fabric/data-science/data-agent-tenant-settings) enabled
- **Azure CLI** installed ([Install guide](https://learn.microsoft.com/cli/azure/install-azure-cli)), signed in with `az login` to the tenant that hosts your Fabric workspace
- **Python 3.10+** installed

You don't need the Foundry IQ Azure resources (AI Search, Azure OpenAI) for this cookbook.

### 2. Create a Fabric workspace

1. In the [Fabric portal](https://app.fabric.microsoft.com), create (or reuse) a workspace on a capacity with ontology support enabled.
2. Copy the workspace ID from the browser URL (`.../groups/<workspace-id>/...`).
3. Add it to the `.env` file in the repo root:

   ```env
   FABRIC_WORKSPACE_ID=<your-workspace-id>
   ```

### 3. Seed the lakehouse and deploy the ontology and data agent

These scripts create the **Contoso Robotics** fleet-maintenance sample data (robots, components, suppliers, warehouses, maintenance orders), bind a gen 2 (TMDL) ontology to it, and publish a Fabric data agent over the lakehouse and the ontology. Run them in order from the repo root:

```bash
pip install -r Fabric-IQ/cookbook/requirements.txt
az login
python infra/scripts/create-fabric-iq-lakehouse.py
python infra/scripts/create-fabric-iq-ontology.py
python infra/scripts/create-fabric-iq-data-agent.py
```

The scripts write their output IDs, portal URLs, and both MCP URLs back into `.env` (`FABRIC_LAKEHOUSE_ID`, `FABRIC_ONTOLOGY_ID`, `FABRIC_ONTOLOGY_MCP_URL`, `FABRIC_DATA_AGENT_ID`, `FABRIC_DATA_AGENT_MCP_URL`). All three are safe to rerun.

> **Prefer the conversational route?** You can skip `create-fabric-iq-ontology.py` and instead open the lakehouse in the Fabric portal, create a new ontology item, and use **Start with Ontology agent** to draft and apply the entities and relationships by chatting with the agent. The cookbook's Step 3 walks through this.

### 4. Run the cookbook

Open [`fabric-iq-ontology-and-data-agent.ipynb`](./cookbook/fabric-iq-ontology-and-data-agent.ipynb) in VS Code and run the cells in order. The notebook reads the repo-root `.env`, so there's nothing else to configure.

## 🔗 Learn More

- [Fabric ontology overview](https://learn.microsoft.com/fabric/iq/ontology/overview)
- [Use the Ontology Agent (preview)](https://learn.microsoft.com/fabric/iq/ontology/how-to-use-ontology-agent)
- [Fabric data agent concepts](https://learn.microsoft.com/fabric/data-science/concept-data-agent)
