// dev — the AI template assistant's Foundry resource (runbook §8.3).
using 'ai.bicep'

param env = 'dev'
param location = 'swedencentral'
param claudeModel = 'claude-opus-5-5'

// ⚠️ The Marketplace attestation is the subscription owner's own
// statement, so it is not written down here: whoever deploys sets it, and
// the deployment fails until they do.
//   $env:MC_CLAUDE_ORG_NAME = '…'
//   $env:MC_CLAUDE_COUNTRY  = 'FR'
//   $env:MC_CLAUDE_INDUSTRY = 'technology'
param claudeOrganizationName = readEnvironmentVariable('MC_CLAUDE_ORG_NAME')
param claudeCountryCode = readEnvironmentVariable('MC_CLAUDE_COUNTRY')
param claudeIndustry = readEnvironmentVariable('MC_CLAUDE_INDUSTRY')
