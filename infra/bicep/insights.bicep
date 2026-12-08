// Second, small IaC example: the same observability pair as infra/main.tf (Log Analytics + Application Insights) in Bicep.
// Not used by deploy.sh. Build check: az bicep build --file insights.bicep
param name string = 'dotnet-commerce-events'
param location string = resourceGroup().location

var tags = {
  Project: name
  Ephemeral: 'true'
  ManagedBy: 'bicep'
  Owner: 'alvieirvansyah'
}

resource law 'Microsoft.OperationalInsights/workspaces@2023-09-01' = {
  name: 'log-${name}'
  location: location
  tags: tags
  properties: {
    sku: { name: 'PerGB2018' }
    retentionInDays: 30
  }
}

resource appi 'Microsoft.Insights/components@2020-02-02' = {
  name: 'appi-${name}'
  location: location
  kind: 'web'
  tags: tags
  properties: {
    Application_Type: 'web'
    WorkspaceResourceId: law.id
  }
}

output connectionString string = appi.properties.ConnectionString
