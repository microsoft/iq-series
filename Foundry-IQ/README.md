<h1 align="center">Foundry IQ</h1>

**Foundry IQ** is about Unlocking Knowledge for your Agents; connecting structured and unstructured data across Azure, SharePoint, OneLake, and the web so agents can access permission-aware knowledge.

This folder contains the Foundry IQ episodes of The Microsoft IQ Series, including hands-on Jupyter notebook cookbooks with step-by-step guidance.

> **👉 New here? Start with Episode 1.** Follow the [Get Started](#-get-started) steps below to deploy your Azure resources, then open the [Episode 1 cookbook](./1-Foundry-IQ-Unlocking-Knowledge-for-Agents/cookbook/) and run it end-to-end. Episodes build on each other, so working through them in order (1 → 2 → 3) gives you the smoothest learning path.

## 📚 Episodes

| **Episode**                                                                                                                          | **Description**                                                                    | **Video**       | **Cookbook**                                                                         |
|--------------------------------------------------------------------------------------------------------------------------------------|------------------------------------------------------------------------------------|-----------------|-------------------------------------------------------------------------------------|
| [Foundry IQ: Unlocking Knowledge for your Agents](./1-Foundry-IQ-Unlocking-Knowledge-for-Agents/README.md)                                    | Understand Foundry IQ's core components and how it fits into the agent architecture | [Watch Now 🎥](https://aka.ms/iq-series/episode1)     | [Cookbook](./1-Foundry-IQ-Unlocking-Knowledge-for-Agents/cookbook/)                |
| [Foundry IQ: Building the Data Pipeline with Knowledge Sources](./2-Foundry-IQ-Building-the-Data-Pipeline-with-Knowledge-Sources/README.md)      | Learn how different content enters Foundry IQ from various sources                 | [Watch Now 🎥](https://aka.ms/iq-series/episode2)     | [Cookbook](./2-Foundry-IQ-Building-the-Data-Pipeline-with-Knowledge-Sources/cookbook/) |
| [Foundry IQ: Querying the Multi-Source AI Knowledge Bases](./3-Foundry-IQ-Querying-the-Multi-Source-AI-Knowledge-Bases/README.md)                | Dive into Knowledge Bases and multi-source query paths                             | [Watch Now 🎥](https://aka.ms/iq-series/episode3)     | [Cookbook](./3-Foundry-IQ-Querying-the-Multi-Source-AI-Knowledge-Bases/cookbook/)      |

## 🚀 Get Started

### 1. Deploy to Azure

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://aka.ms/iq-series/deploytoazure)

Click the button above to deploy all required Azure resources: AI Search, Azure OpenAI, a Foundry project, Azure Blob Storage, and seeded sample data with a ready-to-use knowledge base.

In the deployment form:

- **Create a new resource group** (e.g., `iq-series-rg`): click **Create new** under the Resource group field
- Enter your **User Object ID**: run the following in a terminal to get it:

```bash
az login
az ad signed-in-user show --query id -o tsv
```

- Customize the resource prefix, location, and SKUs as needed, then click **Review + create**

Once deployment completes, copy the **Azure AI Search endpoint** and **API key** from the deployment **Outputs** tab. You'll need them in the next step.

> **⚠️ Troubleshooting: Deployment script failed?**
>
> Some Azure tenants enforce policies that block key-based access on storage accounts. This can cause the **data seeding script** to fail while all other resources deploy successfully. If this happens, your Azure resources (AI Search, OpenAI, Foundry project, etc.) are fully deployed — only the sample data and knowledge base setup is missing. You can seed the data manually using either of these alternatives:
>
> 1. **Run the Episode 1 cookbook**: Open the [Episode 1 cookbook](./1-Foundry-IQ-Unlocking-Knowledge-for-Agents/cookbook/) and run it end-to-end — it indexes the same NASA "Earth at Night" sample data to your AI Search and creates the knowledge source and knowledge base.
> 2. **Seed via Foundry IQ UI**: Create an index in AI Search manually using the [NASA Earth at Night dataset](https://raw.githubusercontent.com/Azure-Samples/azure-search-sample-data/main/nasa-e-book/earth-at-night-json/documents.json), then create a knowledge source and knowledge base pointing to it through the Foundry IQ portal.

### 2. Learn with Copilot

[![Open in GitHub Codespaces](https://github.com/codespaces/badge.svg)](https://aka.ms/iq-series/learnwithcopilot)

Launch a Codespace and start exploring Foundry IQ with GitHub Copilot. Copilot connects to your deployed knowledge base via MCP. Ask questions about your data and get grounded, cited answers.

1. Click the button above to open a Codespace
2. Open `.vscode/mcp.json` and replace the two placeholders with your values from the deployment **Outputs** tab:
   - `<your-search-service>` → your AI Search service name
   - `<your-search-api-key>` → your AI Search admin API key
3. **Enable the foundry-iq tool (important!):** Open **Copilot Chat**, click the **🔧 Tools** icon at the top of the chat panel. Scroll through the tool list and find **foundry-iq** — toggle it **on**. If you skip this step, Copilot won't be able to query your knowledge base.
4. Ask Copilot questions about your knowledge base, try these:

   - *"What does Earth look like at night from space?"*
   - *"How do scientists use nighttime lights to study urbanization?"*
   - *"What are the brightest regions on Earth at night and why?"*

5. Open any cookbook notebook and use Copilot to help you learn and experiment:

   - *"Explain what this notebook does step by step"*
   - *"What is a knowledge source vs a knowledge base?"*
   - *"Help me create a new knowledge base with a different index"*

> You can also use the repo locally. Clone the repo, open in VS Code, update `.vscode/mcp.json` with your values, and the MCP server appears in Copilot Chat Tools.

### 3. Run the Cookbooks

The cookbook notebooks **reuse the same Azure resources** you deployed in Step 1 — you do **not** need to redeploy for each episode. Each cookbook folder needs its own `.env` file with your endpoint values:

1. Go to the Azure portal → your deployment → **Outputs** tab
2. Create a `.env` file inside the episode's `cookbook/` folder (e.g., `1-Foundry-IQ-Unlocking-Knowledge-for-Agents/cookbook/.env`)
3. Paste the values from the Outputs tab — see each cookbook's README for the exact variables needed

> **📍 Where does the `.env` file go?** Each episode's `cookbook/` folder expects its own `.env` file. The notebooks load it with `dotenv` relative to the notebook's location.

### 4. Troubleshooting

#### Python environment

- Check your version with `python --version`. The cookbooks need **Python 3.10 or later**.
- Use a virtual environment so the notebook kernel and your packages stay in sync. From the repo root:

  ```bash
  python -m venv .venv
  # Windows (PowerShell)
  .venv\Scripts\Activate.ps1
  # macOS / Linux
  source .venv/bin/activate
  python -m pip install -U azure-search-documents==12.1.0b1 azure-ai-projects azure-identity python-dotenv ipykernel
  ```

- If PowerShell blocks `Activate.ps1`, run `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned` once, then activate again.
- If `pip install` fails with SSL or proxy errors on a managed device, your network may block the Python package index. Try a different network or a cloud environment such as GitHub Codespaces.

#### Notebook kernel in VS Code

- Install the **Python** and **Jupyter** extensions for VS Code.
- Open the notebook, select **Select Kernel** (top right) → **Python Environments**, and choose the `.venv` you created.
- `ModuleNotFoundError` usually means the kernel uses a different interpreter than the one you installed packages into. Run `import sys; print(sys.executable)` in a cell. If it doesn't point to your `.venv`, switch kernels, or install into the active kernel with `%pip install <package>` and restart the kernel.

#### Sign-in and permissions

The cookbooks authenticate with `DefaultAzureCredential`, which picks up your Azure CLI sign-in.

- Run `az login` in a terminal, then **restart the notebook kernel** so the new sign-in is used. If you have access to multiple tenants, use `az login --tenant <tenant-id>`.
- Confirm the subscription with `az account show`. Switch with `az account set --subscription <subscription-id>`.
- `DefaultAzureCredential failed to retrieve a token` or `CredentialUnavailableError` means no usable sign-in was found. Run `az login` again and restart the kernel.
- `AADSTS` errors mentioning a tenant usually mean you're signed in to the wrong tenant. Sign in with `az login --tenant <tenant-id>`.
- **401 or 403 from Azure AI Search** usually means a role assignment is missing or still propagating. New role assignments can take up to 10 minutes. Make sure you entered **your own** User Object ID in the deployment form, then list your roles:

  ```bash
  az role assignment list --assignee $(az ad signed-in-user show --query id -o tsv) --all -o table
  ```

- **Agent creation fails with a permission error** (for example, `agents/write`): creating and running agents needs the **Foundry User** role on the AI Services account. Cognitive Services Contributor only covers management operations. Assign the role to yourself:

  ```bash
  AI_SERVICES_ID=$(az cognitiveservices account list -g <resource-group> --query "[?kind=='AIServices'].id" -o tsv)
  az role assignment create --role "Foundry User" --assignee $(az ad signed-in-user show --query id -o tsv) --scope $AI_SERVICES_ID
  ```