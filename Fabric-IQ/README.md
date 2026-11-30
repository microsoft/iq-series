<h1 align="center">Fabric IQ</h1>

**Fabric IQ** unifies business semantics across data, models, and systems to power intelligent agents and decisions grounded in a live, holistic view of the business.

This folder contains a hands-on Jupyter notebook cookbook covering **ontology gen 2** (the TMDL-based ontology format), the **Ontology Agent** that builds and operates ontologies conversationally in the Fabric portal, and the **Fabric Ontology knowledge source** that grounds a Foundry IQ knowledge base in a live ontology.

> **👉 New here?** Follow the [Get Started](#-get-started) steps below to provision a Fabric lakehouse and ontology, then open the [cookbook](./cookbook/) and run it end-to-end.

## 📓 Cookbook

| **Notebook**                                                                                   | **Description**                                                                                                    |
|--------------------------------------------------------------------------------------------------|---------------------------------------------------------------------------------------------------------------------|
| [Fabric IQ: Ontology gen 2 to a grounded knowledge base](./cookbook/fabric-iq-ontology-to-knowledge-base.ipynb) | Inspect a gen 2 ontology, learn the Ontology Agent workflow, then create a Fabric Ontology knowledge source and query a knowledge base |

## 🚀 Get Started

### 1. Prerequisites

- Everything in the [Foundry IQ prerequisites](../Foundry-IQ/README.md), plus:
- A **Microsoft Fabric workspace** on a capacity that meets the [ontology tenant settings](https://learn.microsoft.com/fabric/iq/ontology/overview-tenant-settings)
- Your Azure AI Search service and Fabric workspace must be in the **same Microsoft Entra ID tenant**
- The `microsoft-fabric-api` Python package (included in `cookbook/requirements.txt`)

### 2. Deploy the shared Azure resources

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://aka.ms/iq-series/deploytoazure)

This is the same AI Search + Azure OpenAI deployment used by the Foundry IQ episodes. If you've already deployed it for another part of the series, reuse that resource group and skip to step 3.

### 3. Create a Fabric workspace

1. In the [Fabric portal](https://app.fabric.microsoft.com), create (or reuse) a workspace on a capacity with ontology support enabled.
2. Copy the workspace ID from the browser URL (`.../groups/<workspace-id>/...`).
3. Add it to your `.env` file in the repo root:

   ```env
   FABRIC_WORKSPACE_ID=<your-workspace-id>
   ```

### 4. Seed the lakehouse and deploy the gen 2 ontology

These scripts create the **Contoso Robotics** fleet-maintenance sample data (robots, components, suppliers, maintenance orders) and bind a gen 2 (TMDL) ontology to it. Run them from the repo root:

```bash
pip install -r Fabric-IQ/cookbook/requirements.txt
az login
python infra/scripts/create-fabric-iq-lakehouse.py
python infra/scripts/create-fabric-iq-ontology.py
```

Both scripts write their output IDs and portal URLs back into `.env` (`FABRIC_LAKEHOUSE_ID`, `FABRIC_ONTOLOGY_ID`, `FABRIC_ONTOLOGY_UI_URL`).

> **Prefer the conversational route?** You can skip `create-fabric-iq-ontology.py` and instead open the lakehouse in the Fabric portal, create a new ontology item, and use **Start with Ontology agent** to draft and apply the same entities and relationships by chatting with the agent. The cookbook's Step 3 walks through this.

### 5. Run the cookbook

1. Create a `.env` file inside `cookbook/` with your AI Search and Azure OpenAI values (see the [cookbook README](./cookbook/README.md))
2. Open [`fabric-iq-ontology-to-knowledge-base.ipynb`](./cookbook/fabric-iq-ontology-to-knowledge-base.ipynb) in VS Code and run the cells in order

## 🔗 Learn More

- [Fabric ontology overview](https://learn.microsoft.com/fabric/iq/ontology/overview)
- [Use the Ontology Agent (preview)](https://learn.microsoft.com/fabric/iq/ontology/how-to-use-ontology-agent)
- [Create a Fabric Ontology knowledge source](https://learn.microsoft.com/azure/search/agentic-knowledge-source-how-to-fabric-ontology)
