// Reusable resource group deployment template.
// Creates a resource group based on project, environment and location parameters.
// Used with New-AzSubscriptionDeployment at subscription scope.
targetScope = 'subscription'

param project string
@allowed([
  'dev'
  'test'
  'prod'
])
param environment string
param resourceGroupLocation string

var resourceGroupName = 'rg-${environment}-${project}'

resource rg 'Microsoft.Resources/resourceGroups@2025-04-01' = {
  name: resourceGroupName
  location: resourceGroupLocation
  tags: {
    Environment: environment
    Project: project
  }
}
