// ============================================================
// AI — the Foundry resource behind the AI template assistant
// ============================================================
// One Microsoft Foundry (AI Services) account with one Claude deployment,
// called by template-service's managed identity with an Entra token. No
// keys: local auth is off.
//
//   az deployment group what-if -g rg-milestone-command-dev \
//     -f bicep/ai.bicep -p bicep/ai.dev.bicepparam
//   az deployment group create  -g rg-milestone-command-dev \
//     -f bicep/ai.bicep -p bicep/ai.dev.bicepparam
//
// then platform.bicep with assistantFoundryResource set (runbook §8.3).
//
// Cost: nothing while unused — no fixed charge for the account or a
// Global Standard deployment. Tokens are billed through the Azure
// Marketplace at Anthropic's standard rates. template-service caps the
// month at 40 drafts (~€19 on Opus 5.5); docs/ai-template-assistant-study.md.
//
// ⚠️ Separate from platform.bicep, for two reasons. It is OPTIONAL: the
// estate runs without it and the assistant answers 503. And deploying it
// ACCEPTS A MARKETPLACE OFFER on the subscription — the modelProviderData
// below is the subscriber's attestation, which the Cognitive Services
// provider uses to accept Anthropic's terms on their behalf. That is the
// subscription owner's decision, made once, deliberately, not a side
// effect of rolling the platform.

targetScope = 'resourceGroup'

@description('Environment discriminator: dev, prod')
@allowed(['dev', 'prod'])
param env string

@description('Region. In Europe, Claude on Foundry is offered in swedencentral only, as Global Standard (requests may be processed outside the EU; there is no EU data zone for Claude yet). Checked 2026-12-08 against Microsoft Learn\'s region tables.')
param location string = 'swedencentral'

@description('Account name; also its subdomain, and the `resource` the SDK builds https://{resource}.services.ai.azure.com/anthropic from.')
param accountName string = 'ai-milestone-command-${env}'

@description('Claude model, and the deployment name template-service calls (ASSISTANT_MODEL).')
param claudeModel string = 'claude-opus-5-5'

@description('Model version on Foundry.')
param claudeModelVersion string = '1'

@description('Global Standard capacity: a rate limit, not a reservation — nothing is charged for it.')
param capacity int = 25

// ---- the Marketplace attestation: the subscriber's facts, no defaults ----

@description('Legal name of the organisation subscribing to Claude through the Azure Marketplace.')
@minLength(1)
param claudeOrganizationName string

@description('Two-letter country code of that organisation, e.g. FR.')
@minLength(2)
@maxLength(2)
param claudeCountryCode string

@description('Industry, lowercase as in the Foundry portal.')
@allowed(['technology', 'finance', 'healthcare', 'education', 'retail', 'manufacturing', 'government', 'media', 'other'])
param claudeIndustry string

// ---- what stage 1 created ---------------------------------------------

resource identity 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' existing = {
  name: 'id-mc-apps-${env}'
}

// ---- the account --------------------------------------------------------

resource account 'Microsoft.CognitiveServices/accounts@2025-10-01-preview' = {
  name: accountName
  location: location
  kind: 'AIServices'
  sku: {
    name: 'S0'
  }
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    customSubDomainName: accountName
    allowProjectManagement: true
    publicNetworkAccess: 'Enabled'
    // Entra only. A key would be one more secret to rotate and one more
    // way in; the only caller has a managed identity.
    disableLocalAuth: true
  }
}

// Cognitive Services User: the least-privilege role for keyless model calls
// (data action Microsoft.CognitiveServices/accounts/MaaS/*), on this
// account only. Held by the identity every app shares, which is the one
// template-service runs as.
var cognitiveServicesUserRoleId = 'a97b65f3-24c7-4388-baec-2e87135dc908'

resource appsCanCallModels 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(account.id, identity.id, cognitiveServicesUserRoleId)
  scope: account
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', cognitiveServicesUserRoleId)
    principalId: identity.properties.principalId
    principalType: 'ServicePrincipal'
  }
}

// ---- the model ------------------------------------------------------------

resource claude 'Microsoft.CognitiveServices/accounts/deployments@2025-10-01-preview' = {
  parent: account
  name: claudeModel
  sku: {
    name: 'GlobalStandard'
    capacity: capacity
  }
  properties: {
    model: {
      format: 'Anthropic'
      name: claudeModel
      version: claudeModelVersion
    }
    // ⚠️ The attestation. Deploying with it accepts the Azure Marketplace
    // offer for Anthropic Claude on this subscription (see the header).
    // Bicep 0.47's type data predates the property (BCP037); Microsoft's
    // own Claude sample (Azure-Samples/claude, infra-bicep) sends it as-is.
    #disable-next-line BCP037
    modelProviderData: {
      organizationName: claudeOrganizationName
      countryCode: claudeCountryCode
      industry: claudeIndustry
    }
    versionUpgradeOption: 'OnceNewDefaultVersionAvailable'
    raiPolicyName: 'Microsoft.DefaultV2'
  }
  // So the first call after a deploy does not race RBAC propagation.
  dependsOn: [appsCanCallModels]
}

output accountName string = account.name
output endpoint string = 'https://${account.name}.services.ai.azure.com/anthropic'
output deployment string = claude.name
