@description('The name of the Azure Function App')
param functionAppName string = 'func-aks-scaler-${uniqueString(resourceGroup().id)}'

@description('The name of the storage account for the function app')
param storageAccountName string = 'st${uniqueString(resourceGroup().id)}'

@description('The name of the App Service Plan')
param appServicePlanName string = 'plan-aks-scaler-${uniqueString(resourceGroup().id)}'

@description('The Azure region where resources will be deployed')
param location string = resourceGroup().location

@description('AKS Cluster Name')
param aksClusterName string

@description('AKS Node Pool Name')
param aksNodePoolName string

@description('Azure Subscription ID')
param subscriptionId string = subscription().subscriptionId

@description('Resource Group containing the AKS cluster')
param aksResourceGroupName string

@description('Maximum node count for the node pool')
param maxNodeCount int = 10

@description('Initial minimum node count')
param initialMinNodeCount int = 1

@description('Function execution schedule (cron expression)')
param scheduleExpression string = '*/30 * * * * *' // Every 30 seconds

// Storage Account for Function App
resource storageAccount 'Microsoft.Storage/storageAccounts@2023-01-01' = {
  name: storageAccountName
  location: location
  sku: {
    name: 'Standard_LRS'
  }
  kind: 'StorageV2'
  properties: {
    accessTier: 'Hot'
    supportsHttpsTrafficOnly: true
    minimumTlsVersion: 'TLS1_2'
  }
}

// App Service Plan (Linux Consumption)
resource appServicePlan 'Microsoft.Web/serverfarms@2023-01-01' = {
  name: appServicePlanName
  location: location
  sku: {
    name: 'Y1'
    tier: 'Dynamic'
  }
  kind: 'functionapp'
  properties: {
    reserved: true // Required for Linux
  }
}

// Function App
resource functionApp 'Microsoft.Web/sites@2023-01-01' = {
  name: functionAppName
  location: location
  kind: 'functionapp,linux'
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    serverFarmId: appServicePlan.id
    reserved: true
    siteConfig: {
      linuxFxVersion: 'DOCKER|mcr.microsoft.com/azure-functions/dotnet-isolated:4-appservice'
      appSettings: [
        {
          name: 'AzureWebJobsStorage'
          value: 'DefaultEndpointsProtocol=https;AccountName=${storageAccount.name};EndpointSuffix=${environment().suffixes.storage};AccountKey=${storageAccount.listKeys().keys[0].value}'
        }
        {
          name: 'WEBSITE_CONTENTAZUREFILECONNECTIONSTRING'
          value: 'DefaultEndpointsProtocol=https;AccountName=${storageAccount.name};EndpointSuffix=${environment().suffixes.storage};AccountKey=${storageAccount.listKeys().keys[0].value}'
        }
        {
          name: 'WEBSITE_CONTENTSHARE'
          value: toLower(functionAppName)
        }
        {
          name: 'FUNCTIONS_EXTENSION_VERSION'
          value: '~4'
        }
        {
          name: 'FUNCTIONS_WORKER_RUNTIME'
          value: 'custom'
        }
        {
          name: 'SCM_DO_BUILD_DURING_DEPLOYMENT'
          value: 'false'
        }
        // Environment variables for the script
        {
          name: 'AKS_CLUSTER_NAME'
          value: aksClusterName
        }
        {
          name: 'AKS_NODE_POOL_NAME'
          value: aksNodePoolName
        }
        {
          name: 'AKS_RESOURCE_GROUP_NAME'
          value: aksResourceGroupName
        }
        {
          name: 'AZURE_SUBSCRIPTION_ID'
          value: subscriptionId
        }
        {
          name: 'MAX_NODE_COUNT'
          value: string(maxNodeCount)
        }
        {
          name: 'INITIAL_MIN_NODE_COUNT'
          value: string(initialMinNodeCount)
        }
        {
          name: 'SCHEDULE_EXPRESSION'
          value: scheduleExpression
        }
      ]
    }
    httpsOnly: true
  }
}

// Role assignment for AKS management
// Azure Kubernetes Service Contributor Role
resource aksContributorRoleDefinition 'Microsoft.Authorization/roleDefinitions@2022-04-01' existing = {
  scope: subscription()
  name: 'ed7f3fbd-7b88-4dd4-9017-9adb7ce333f8' // AKS Contributor role ID
}

resource roleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(functionApp.id, aksContributorRoleDefinition.id, aksResourceGroupName)
  scope: resourceGroup(aksResourceGroupName)
  properties: {
    roleDefinitionId: aksContributorRoleDefinition.id
    principalId: functionApp.identity.principalId
    principalType: 'ServicePrincipal'
  }
}

output functionAppName string = functionApp.name
output functionAppId string = functionApp.id
output principalId string = functionApp.identity.principalId
