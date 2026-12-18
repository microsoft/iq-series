# Fabric IQ Cookbook: Query an ontology and a data agent through MCP

This folder contains the hands-on cookbook for Fabric IQ in The IQ Series.

## 📋 Prerequisites

- **Microsoft Fabric workspace** on a paid Fabric capacity (F2 or higher), with the [ontology tenant settings](https://learn.microsoft.com/fabric/iq/ontology/overview-tenant-settings) and [Fabric data agent tenant settings](https://learn.microsoft.com/fabric/data-science/data-agent-tenant-settings) enabled
- **Azure CLI** installed ([Install guide](https://learn.microsoft.com/cli/azure/install-azure-cli))
- **Python 3.10+** installed

## 🚀 Provision the lakehouse, ontology, and data agent

See the [Fabric-IQ README](../README.md) for full setup steps. In short, from the repo root:

```bash
pip install -r Fabric-IQ/cookbook/requirements.txt
az login
python infra/scripts/create-fabric-iq-lakehouse.py
python infra/scripts/create-fabric-iq-ontology.py
python infra/scripts/create-fabric-iq-data-agent.py
```

## ⚙️ Environment variables

The setup scripts write everything the notebook needs to the **repo-root** `.env`. The notebook finds that file automatically:

```env
FABRIC_WORKSPACE_ID=<your-fabric-workspace-id>
FABRIC_ONTOLOGY_ID=<written by create-fabric-iq-ontology.py>
FABRIC_ONTOLOGY_MCP_URL=<written by create-fabric-iq-ontology.py>
FABRIC_DATA_AGENT_MCP_URL=<written by create-fabric-iq-data-agent.py>
```

## 📓 Cookbook notebook

The [**Fabric IQ cookbook**](./fabric-iq-ontology-and-data-agent.ipynb) walks through:

1. Inspecting a deployed gen 2 (TMDL) ontology definition: entities, properties, and entity relationships
2. Using the Ontology Agent in the Fabric portal to build or evolve an ontology conversationally
3. Querying the ontology through its MCP endpoint with the `ask_ontology` tool
4. Querying a published Fabric data agent through its MCP endpoint, and opening the deep link to see the query it ran

### Quick start

1. Install dependencies: `pip install -r requirements.txt`
2. Sign in to Azure: run `az login` in a terminal
3. Run the three setup scripts above
4. Open `fabric-iq-ontology-and-data-agent.ipynb` in VS Code and run the cells

## 🤖 Use Fabric IQ from GitHub Copilot

Both endpoints are standard MCP servers that sign you in with your Microsoft Entra account, so they don't need API keys or headers. To use the data agent from GitHub Copilot in VS Code:

1. Open the Command Palette and run **MCP: Add Server**.
2. Select **HTTP**, then paste the `FABRIC_DATA_AGENT_MCP_URL` value from `.env`.
3. Name the server `fabric-iq-data-agent`, then sign in when VS Code prompts you.
4. In Copilot Chat, ask: *"Which robots use a component from the supplier of RBT-2004's drive motor?"*

Use `FABRIC_ONTOLOGY_MCP_URL` the same way to add the ontology's `ask_ontology` tool.

## Additional resources

- [Fabric-IQ README](../README.md)
- [Fabric ontology overview](https://learn.microsoft.com/fabric/iq/ontology/overview)
- [Use the Ontology Agent (preview)](https://learn.microsoft.com/fabric/iq/ontology/how-to-use-ontology-agent)
- [Fabric data agent concepts](https://learn.microsoft.com/fabric/data-science/concept-data-agent)
