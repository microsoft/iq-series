# Fabric IQ Cookbook: Ontology gen 2 to a grounded knowledge base

This folder contains the hands-on cookbook for Fabric IQ in The IQ Series.

## 📋 Prerequisites

- **Azure Subscription** with permissions to create resources and assign roles
- **Microsoft Fabric workspace** in the same Microsoft Entra ID tenant as your Azure AI Search service, on a capacity that meets the [ontology tenant settings](https://learn.microsoft.com/fabric/iq/ontology/overview-tenant-settings)
- **Azure CLI** installed and configured ([Install guide](https://learn.microsoft.com/cli/azure/install-azure-cli))
- **Python 3.10+** installed

## 🚀 Provision the lakehouse and ontology

See the [Fabric-IQ README](../README.md) for full setup steps. In short, from the repo root:

```bash
pip install -r Fabric-IQ/cookbook/requirements.txt
az login
python infra/scripts/create-fabric-iq-lakehouse.py
python infra/scripts/create-fabric-iq-ontology.py
```

## ⚙️ Environment variables

Create a `.env` file **in this folder** (`Fabric-IQ/cookbook/.env`). If you've already deployed the shared AI Search + Azure OpenAI resources for another part of the series, reuse those values:

```env
SEARCH_ENDPOINT=https://<your-search-service>.search.windows.net
AOAI_ENDPOINT=https://<your-openai-resource>.openai.azure.com
AOAI_GPT_MODEL=gpt-5.4-mini
AOAI_GPT_DEPLOYMENT=gpt-5.4-mini
AZURE_TENANT_ID=<your-tenant-id>
FABRIC_WORKSPACE_ID=<your-fabric-workspace-id>
FABRIC_ONTOLOGY_ID=<written automatically by create-fabric-iq-ontology.py>
```

`FABRIC_ONTOLOGY_ID` is written to the repo-root `.env` by `create-fabric-iq-ontology.py`. Copy it (and the other values) into this folder's `.env`.

## 📓 Cookbook notebook

The [**Fabric IQ cookbook**](./fabric-iq-ontology-to-knowledge-base.ipynb) walks through:

1. Inspecting a deployed gen 2 (TMDL) ontology definition: entities, properties, and entity relationships
2. Using the Ontology Agent in the Fabric portal to build or evolve an ontology conversationally
3. Creating a Fabric Ontology knowledge source and a Foundry IQ knowledge base
4. Querying the knowledge base with a delegated user token and reviewing `fabricOntology` references

### Quick start

1. Install dependencies: `pip install -r requirements.txt`
2. Sign in to Azure: run `az login` in a terminal
3. Create a `.env` file with the values above
4. Open `fabric-iq-ontology-to-knowledge-base.ipynb` in VS Code and run the cells

## Additional resources

- [Fabric-IQ README](../README.md)
- [Fabric ontology overview](https://learn.microsoft.com/fabric/iq/ontology/overview)
- [Use the Ontology Agent (preview)](https://learn.microsoft.com/fabric/iq/ontology/how-to-use-ontology-agent)
- [Create a Fabric Ontology knowledge source](https://learn.microsoft.com/azure/search/agentic-knowledge-source-how-to-fabric-ontology)
