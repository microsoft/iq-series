// ===============================================
// IQ Series — Foundry IQ Infrastructure
// Creates: Azure AI Search, Azure OpenAI (with model deployments),
//          AI Services (Foundry) with Foundry Project,
//          AI Search connection, Azure Blob Storage,
//          and RBAC role assignments
// ===============================================

@description('Your user object ID (az ad signed-in-user show --query id -o tsv)')
param userObjectId string

@description('Resource name prefix')
param resourcePrefix string = 'iqs'

@description('Azure region — must support agentic retrieval (see https://learn.microsoft.com/azure/search/search-region-support)')
param location string = 'eastus'

@description('AI Search SKU')
@allowed(['basic', 'standard', 'standard2', 'standard3'])
param searchServiceSku string = 'standard'

@description('OpenAI service SKU')
@allowed(['S0'])
param openAiSku string = 'S0'

@description('AI Services SKU')
@allowed(['S0'])
param aiServicesSku string = 'S0'

@description('Embedding model name')
@allowed(['text-embedding-3-large'])
param embeddingModelName string = 'text-embedding-3-large'

@description('Embedding model version')
param embeddingModelVersion string = '1'

@description('Embedding model capacity (1K TPM per unit)')
@minValue(1)
@maxValue(200)
param embeddingModelCapacity int = 30

@description('Chat model name')
param chatModelName string = 'gpt-5.4-mini'

@description('Chat model version')
param chatModelVersion string = '2026-03-17'

@description('Chat model capacity (1K TPM per unit)')
@minValue(1)
@maxValue(200)
param chatModelCapacity int = 30

// -----------------------------------------------
// Variables
// -----------------------------------------------

var uniqueSuffix = uniqueString(resourceGroup().id)

var names = {
  search: '${resourcePrefix}-search-${uniqueSuffix}'
  openAi: '${resourcePrefix}-openai-${uniqueSuffix}'
  aiServices: '${resourcePrefix}-ai-${uniqueSuffix}'
  project: '${resourcePrefix}-project'
  searchConnection: 'iq-series-search-connection'
  storage: take('${toLower(resourcePrefix)}st${uniqueSuffix}', 24)
  blobContainer: 'product-manuals'
  embeddingDeployment: 'text-embedding-3-large'
  chatDeployment: chatModelName
}

// -----------------------------------------------
// RBAC role definition IDs
// -----------------------------------------------

var roles = {
  searchServiceContributor: '7ca78c08-252a-4471-8644-bb5ff32d4ba0'
  searchIndexDataContributor: '8ebe5a00-799e-43f5-93ac-243d3dce84a7'
  searchIndexDataReader: '1407120a-92aa-4202-b7e9-c0e197c71c8f'
  cognitiveServicesUser: 'a97b65f3-24c7-4388-baec-2e87135dc908'
  cognitiveServicesContributor: '25fbc0a9-bd7c-42a3-aa1a-3b75d497ee68'
  cognitiveServicesOpenAIUser: '5e0bd9bd-7b93-4f28-af87-19fc36ad61bd'
  storageBlobDataContributor: 'ba92f5b4-2d11-453d-a403-e96b0029c9fe'
  foundryUser: '53ca6127-db72-4b80-b1b0-d745d6d5456d'
}

// ===============================================
// AZURE AI SEARCH
// ===============================================

resource searchService 'Microsoft.Search/searchServices@2023-11-01' = {
  name: names.search
  location: location
  sku: {
    name: searchServiceSku
  }
  properties: {
    replicaCount: 1
    partitionCount: 1
    hostingMode: 'default'
    publicNetworkAccess: 'enabled'
    disableLocalAuth: false
    authOptions: {
      aadOrApiKey: {
        aadAuthFailureMode: 'http401WithBearerChallenge'
      }
    }
    semanticSearch: 'standard'
  }
  identity: {
    type: 'SystemAssigned'
  }
}

// ===============================================
// AZURE OPENAI SERVICE
// ===============================================

resource openAiService 'Microsoft.CognitiveServices/accounts@2023-10-01-preview' = {
  name: names.openAi
  location: location
  sku: {
    name: openAiSku
  }
  kind: 'OpenAI'
  properties: {
    customSubDomainName: names.openAi
    networkAcls: {
      defaultAction: 'Allow'
    }
    publicNetworkAccess: 'Enabled'
    disableLocalAuth: false
  }
  identity: {
    type: 'SystemAssigned'
  }
}

// ===============================================
// AI SERVICES (FOUNDRY)
// ===============================================

resource aiServices 'Microsoft.CognitiveServices/accounts@2025-06-01' = {
  name: names.aiServices
  location: location
  sku: {
    name: aiServicesSku
  }
  kind: 'AIServices'
  properties: {
    customSubDomainName: names.aiServices
    allowProjectManagement: true
    networkAcls: {
      defaultAction: 'Allow'
    }
    publicNetworkAccess: 'Enabled'
    disableLocalAuth: false
  }
  identity: {
    type: 'SystemAssigned'
  }
}

// ===============================================
// FOUNDRY PROJECT
// ===============================================

resource project 'Microsoft.CognitiveServices/accounts/projects@2025-06-01' = {
  parent: aiServices
  name: names.project
  location: location
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    displayName: 'IQ Series Foundry Project'
    description: 'Project for running the IQ Series cookbooks'
  }
  // Account child writes conflict if project creation overlaps model deployment.
  dependsOn: [
    aiServicesChatDeployment
  ]
}

// ===============================================
// AI SEARCH CONNECTION (Project → AI Search)
// ===============================================

resource searchConnection 'Microsoft.CognitiveServices/accounts/projects/connections@2025-06-01' = {
  parent: project
  name: names.searchConnection
  properties: {
    category: 'CognitiveSearch'
    authType: 'AAD'
    target: 'https://${searchService.name}.search.windows.net'
    isSharedToAll: true
    metadata: {
      ApiType: 'Azure'
      ResourceId: searchService.id
    }
  }
}

// ===============================================
// AZURE BLOB STORAGE (for Episode 2 — Blob Knowledge Source)
// ===============================================

resource storageAccount 'Microsoft.Storage/storageAccounts@2023-05-01' = {
  name: names.storage
  location: location
  sku: {
    name: 'Standard_LRS'
  }
  kind: 'StorageV2'
  properties: {
    accessTier: 'Hot'
    allowBlobPublicAccess: false
    minimumTlsVersion: 'TLS1_2'
    supportsHttpsTrafficOnly: true
  }
}

resource blobService 'Microsoft.Storage/storageAccounts/blobServices@2023-05-01' = {
  parent: storageAccount
  name: 'default'
}

resource blobContainer 'Microsoft.Storage/storageAccounts/blobServices/containers@2023-05-01' = {
  parent: blobService
  name: names.blobContainer
  properties: {
    publicAccess: 'None'
  }
}

// ===============================================
// MODEL DEPLOYMENTS
// ===============================================

resource embeddingDeployment 'Microsoft.CognitiveServices/accounts/deployments@2023-10-01-preview' = {
  parent: openAiService
  name: names.embeddingDeployment
  properties: {
    model: {
      format: 'OpenAI'
      name: embeddingModelName
      version: embeddingModelVersion
    }
    raiPolicyName: 'Microsoft.Default'
  }
  sku: {
    name: 'Standard'
    capacity: embeddingModelCapacity
  }
}

resource chatDeployment 'Microsoft.CognitiveServices/accounts/deployments@2023-10-01-preview' = {
  parent: openAiService
  name: names.chatDeployment
  properties: {
    model: {
      format: 'OpenAI'
      name: chatModelName
      version: chatModelVersion
    }
    raiPolicyName: 'Microsoft.Default'
  }
  sku: {
    name: 'GlobalStandard'
    capacity: chatModelCapacity
  }
  dependsOn: [
    embeddingDeployment
  ]
}

// ===============================================
// MODEL DEPLOYMENTS (AI Services / Foundry)
// Deployed on the AI Services account so they
// appear in the Foundry project portal
// ===============================================

resource aiServicesEmbeddingDeployment 'Microsoft.CognitiveServices/accounts/deployments@2023-10-01-preview' = {
  parent: aiServices
  name: names.embeddingDeployment
  properties: {
    model: {
      format: 'OpenAI'
      name: embeddingModelName
      version: embeddingModelVersion
    }
    raiPolicyName: 'Microsoft.Default'
  }
  sku: {
    name: 'Standard'
    capacity: embeddingModelCapacity
  }
}

resource aiServicesChatDeployment 'Microsoft.CognitiveServices/accounts/deployments@2023-10-01-preview' = {
  parent: aiServices
  name: names.chatDeployment
  properties: {
    model: {
      format: 'OpenAI'
      name: chatModelName
      version: chatModelVersion
    }
    raiPolicyName: 'Microsoft.Default'
  }
  sku: {
    name: 'GlobalStandard'
    capacity: chatModelCapacity
  }
  dependsOn: [
    aiServicesEmbeddingDeployment
  ]
}

// ===============================================
// SERVICE PRINCIPAL ROLE ASSIGNMENTS
// (AI Search managed identity → OpenAI & AI Services)
// ===============================================

resource searchToOpenAI_CogServicesUser 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(subscription().id, searchService.name, roles.cognitiveServicesOpenAIUser)
  properties: {
    principalId: searchService.identity.principalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', roles.cognitiveServicesOpenAIUser)
  }
}

resource searchToAIServices_CogServicesUser 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(subscription().id, searchService.name, roles.cognitiveServicesUser)
  properties: {
    principalId: searchService.identity.principalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', roles.cognitiveServicesUser)
  }
}

// Grant the Foundry project's managed identity Search Index Data Reader on the
// search service so the agent can call the Knowledge Base MCP endpoint and read
// indexed content (keyless ProjectManagedIdentity auth). Without this, the agent
// + MCP flow fails with masked 401/405 errors during tool invocation.
resource projectToSearch_searchIndexReader 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(resourceGroup().id, searchService.name, project.name, roles.searchIndexDataReader)
  scope: searchService
  properties: {
    principalId: project.identity.principalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', roles.searchIndexDataReader)
  }
}

// ===============================================
// USER ROLE ASSIGNMENTS
// ===============================================

// Search Service Contributor
resource userRole_searchContributor 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(resourceGroup().id, searchService.name, userObjectId, roles.searchServiceContributor)
  scope: searchService
  properties: {
    principalId: userObjectId
    principalType: 'User'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', roles.searchServiceContributor)
  }
}

// Search Index Data Reader
resource userRole_searchIndexReader 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(resourceGroup().id, searchService.name, userObjectId, roles.searchIndexDataReader)
  scope: searchService
  properties: {
    principalId: userObjectId
    principalType: 'User'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', roles.searchIndexDataReader)
  }
}

// Search Index Data Contributor
resource userRole_searchIndexContributor 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(resourceGroup().id, searchService.name, userObjectId, roles.searchIndexDataContributor)
  scope: searchService
  properties: {
    principalId: userObjectId
    principalType: 'User'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', roles.searchIndexDataContributor)
  }
}

// Cognitive Services Contributor (OpenAI)
resource userRole_openAiContributor 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(resourceGroup().id, openAiService.name, userObjectId, roles.cognitiveServicesContributor)
  scope: openAiService
  properties: {
    principalId: userObjectId
    principalType: 'User'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', roles.cognitiveServicesContributor)
  }
}

// Cognitive Services Contributor (AI Services / Foundry)
resource userRole_aiServicesContributor 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(resourceGroup().id, aiServices.name, userObjectId, roles.cognitiveServicesContributor)
  scope: aiServices
  properties: {
    principalId: userObjectId
    principalType: 'User'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', roles.cognitiveServicesContributor)
  }
}

// Foundry User (AI Services / Foundry) — Cognitive Services Contributor is
// control-plane only; creating and running agents requires data-plane actions.
resource userRole_aiServicesFoundryUser 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(resourceGroup().id, aiServices.name, userObjectId, roles.foundryUser)
  scope: aiServices
  properties: {
    principalId: userObjectId
    principalType: 'User'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', roles.foundryUser)
  }
}

// Storage Blob Data Contributor (for Episode 2 — upload docs to blob)
resource userRole_storageBlobContributor 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(resourceGroup().id, storageAccount.name, userObjectId, roles.storageBlobDataContributor)
  scope: storageAccount
  properties: {
    principalId: userObjectId
    principalType: 'User'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', roles.storageBlobDataContributor)
  }
}

// ===============================================
// DATA SEEDING (Keyless Container Apps runner)
// Creates search index, uploads sample data,
// knowledge source, and knowledge base so the
// MCP endpoint is ready to use immediately
// ===============================================

@description('Seed sample data and create knowledge base during deployment')
param seedData bool = true

resource seedIdentity 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' = if (seedData) {
  name: '${resourcePrefix}-seed-${uniqueSuffix}'
  location: location
}

// Grant the seed identity Search Service Contributor on the search service
resource seedRole_searchContributor 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (seedData) {
  name: guid(resourceGroup().id, searchService.name, 'seed', roles.searchServiceContributor)
  scope: searchService
  properties: {
    principalId: seedData ? seedIdentity!.properties.principalId : ''
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', roles.searchServiceContributor)
  }
}

// Grant the seed identity Search Index Data Contributor on the search service
resource seedRole_searchIndexContributor 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (seedData) {
  name: guid(resourceGroup().id, searchService.name, 'seed', roles.searchIndexDataContributor)
  scope: searchService
  properties: {
    principalId: seedData ? seedIdentity!.properties.principalId : ''
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', roles.searchIndexDataContributor)
  }
}

// Grant the seed identity Cognitive Services User on the OpenAI service
// (required for knowledge base model validation)
resource seedRole_cogServicesUser 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (seedData) {
  name: guid(resourceGroup().id, openAiService.name, 'seed', roles.cognitiveServicesUser)
  scope: openAiService
  properties: {
    principalId: seedData ? seedIdentity!.properties.principalId : ''
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', roles.cognitiveServicesUser)
  }
}

resource seedEnvironment 'Microsoft.App/managedEnvironments@2025-01-01' = if (seedData) {
  name: '${resourcePrefix}-seed-env-${uniqueSuffix}'
  location: location
  properties: {
    workloadProfiles: [
      {
        name: 'Consumption'
        workloadProfileType: 'Consumption'
      }
    ]
  }
}

resource seedRunner 'Microsoft.App/containerApps@2025-01-01' = if (seedData) {
  name: '${resourcePrefix}-seed-${uniqueSuffix}'
  location: location
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: {
      '${seedIdentity!.id}': {}
    }
  }
  properties: {
    environmentId: seedEnvironment!.id
    workloadProfileName: 'Consumption'
    configuration: {
      activeRevisionsMode: 'Single'
      ingress: {
        external: false
        targetPort: 8080
        transport: 'http'
        allowInsecure: false
      }
    }
    template: {
      containers: [
        {
          name: 'seed'
          image: 'python:3.12-slim-bookworm'
          command: [
            '/bin/sh'
            '-c'
            loadTextContent('scripts/seed-data.sh')
            'seed-data.sh'
          ]
          args: [
            '--serve'
          ]
          env: [
            { name: 'AZURE_CLIENT_ID', value: seedData ? seedIdentity!.properties.clientId : '' }
            { name: 'SEARCH_ENDPOINT', value: 'https://${searchService.name}.search.windows.net' }
            { name: 'AOAI_ENDPOINT', value: openAiService.properties.endpoint }
            { name: 'EMBEDDING_MODEL', value: embeddingModelName }
            { name: 'EMBEDDING_DEPLOYMENT', value: names.embeddingDeployment }
            { name: 'GPT_MODEL', value: chatModelName }
            { name: 'GPT_DEPLOYMENT', value: names.chatDeployment }
            { name: 'SEED_SCRIPT', value: loadTextContent('scripts/seed_data.py') }
            { name: 'SEED_REQUIREMENTS', value: loadTextContent('scripts/requirements.txt') }
          ]
          resources: {
            cpu: json('0.5')
            memory: '1Gi'
          }
          // The script opens this port only after seeding and verification succeed.
          probes: [
            {
              type: 'Startup'
              tcpSocket: {
                port: 8080
              }
              periodSeconds: 10
              failureThreshold: 180
              timeoutSeconds: 1
            }
            {
              type: 'Readiness'
              httpGet: {
                path: '/ready'
                port: 8080
              }
              periodSeconds: 5
              failureThreshold: 3
              timeoutSeconds: 1
            }
          ]
        }
      ]
      scale: {
        minReplicas: 0
        maxReplicas: 1
        cooldownPeriod: 300
        rules: [
          {
            name: 'http'
            http: {
              metadata: {
                concurrentRequests: '1'
              }
            }
          }
        ]
      }
    }
  }
  dependsOn: [
    seedRole_searchContributor
    seedRole_searchIndexContributor
    seedRole_cogServicesUser
    chatDeployment
    searchToOpenAI_CogServicesUser
    searchToAIServices_CogServicesUser
  ]
}

// ===============================================
// OUTPUTS
// ===============================================

@description('AI Search endpoint')
output searchEndpoint string = 'https://${searchService.name}.search.windows.net'

@description('AI Search admin API key')
output searchApiKey string = searchService.listAdminKeys().primaryKey

@description('Azure OpenAI endpoint')
output openAiEndpoint string = openAiService.properties.endpoint

@description('AI Services endpoint')
output aiServicesEndpoint string = aiServices.properties.endpoint

@description('AI Services name')
output aiServicesName string = aiServices.name

@description('Embedding deployment name')
output embeddingDeploymentName string = embeddingDeployment.name

@description('Chat deployment name')
output chatDeploymentName string = chatDeployment.name

@description('Chat model name (use as AOAI_GPT_MODEL in .env)')
output chatModelName string = chatModelName

@description('Search service name')
output searchServiceName string = searchService.name

@description('OpenAI service name')
output openAiServiceName string = openAiService.name

@description('Foundry project endpoint')
output foundryProjectEndpoint string = 'https://${names.aiServices}.services.ai.azure.com/api/projects/${project.name}'

@description('AI Search connection name (use in .env)')
output searchConnectionName string = searchConnection.name

@description('Blob Storage connection string (use as BLOB_CONNECTION_STRING in .env)')
output blobConnectionString string = 'DefaultEndpointsProtocol=https;AccountName=${storageAccount.name};AccountKey=${storageAccount.listKeys().keys[0].value};EndpointSuffix=${environment().suffixes.storage}'

@description('Blob container name (use as BLOB_CONTAINER_NAME in .env)')
output blobContainerName string = blobContainer.name

@description('Resource location')
output resourceLocation string = location

@description('Knowledge base name (for MCP endpoint)')
output knowledgeBaseName string = 'earth-knowledge-base'

@description('MCP endpoint URL (connect agents to the knowledge base)')
output mcpEndpoint string = 'https://${searchService.name}.search.windows.net/knowledgebases/earth-knowledge-base/mcp'

@description('Automatic seeding runner name (empty when seedData is false)')
output seedRunnerName string = seedData ? seedRunner!.name : ''
