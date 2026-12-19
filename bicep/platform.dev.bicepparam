// dev — stage 2. Identifiers only; the one secret is fetched from the
// vault at deploy time by whoever runs this, never written down.
using 'platform.bicep'

param env = 'dev'
param location = 'francecentral'
param staticWebAppLocation = 'eastus2'

// francecentral answered SkuNotAvailable for B1ms on the new subscription
// (2026-12-06). North Europe: same price, ~20 ms from the apps.
param postgresLocation = 'northeurope'
// And a new name: the failed francecentral create left ARM holding the old
// one there (InvalidResourceLocation).
param postgresServerName = 'psql-milestone-command-dev-ne'

// ⚠️ Runbook step 0. The environment ca-api-gateway already lives in was
// created by hand and its name was not recorded. Find it:
//   az containerapp env list -g rg-milestone-command-dev --query "[].name" -o tsv
// and put it here. Leaving the default creates a second environment and
// moves the gateway to a new FQDN — every front end's api-config.ts
// carries the current one.
param containerEnvName = readEnvironmentVariable('MC_CONTAINER_ENV_NAME', 'cae-milestone-command-dev')

param imageTag = 'main'

// Option C of the 2026-12 cost study (runbook §8.2): nothing runs while
// nobody uses it. 1 brings every service back to always-on (~+€52/month).
param warmReplicas = 0

// The AI template assistant (runbook §8.3): two ways to the same model,
// either or both. Foundry once ai.bicep has been deployed; Anthropic's own
// API once the vault holds anthropic-api-key. Neither = switched off, and
// the estate is otherwise unchanged.
param assistantFoundryResource = readEnvironmentVariable('MC_ASSISTANT_FOUNDRY_RESOURCE', '')
param assistantAnthropicDirect = readEnvironmentVariable('MC_ASSISTANT_ANTHROPIC_DIRECT', 'false') == 'true'
param assistantPrimary = readEnvironmentVariable('MC_ASSISTANT_PRIMARY', 'foundry')

// Users and roles, and adding members from it (runbook §8.5). Identifiers
// only. Switched on 2026-12-19 at the owner's request: the client manages
// their people from the app, not from Entra.
param apiServicePrincipalId = '090607af-36fa-466a-ae3c-6b86eada4e7a'
param directoryAccess = true
param memberDomain = 'rachidouahmanetdioutlook.onmicrosoft.com'

// The tenant every service pins issuer-uri to. An identifier, in every
// token; also the default in each application.yml.
param entraTenantId = '66b0550e-81b1-4eed-8d93-8d140e161105'

// The administrator password, read out of the vault by the deployer's own
// identity as the deployment is submitted. Requires the bootstrap step
// (runbook §1) to have run once. Subscription id is an identifier.
param postgresAdminPassword = az.getSecret(
  '925f34c3-d3cd-4136-bba0-4f72dfec49d1',
  'rg-milestone-command-dev',
  'kv-mc-milestone-dev',
  'pg-admin-password'
)

// One-time: administer Postgres as yourself, without the password. Set
// MC_PG_ENTRA_ADMIN_OBJECT_ID / _UPN on the deploy that ADDS you, then never
// again — re-declaring an existing administrator fails (42710). Done for
// the owner on 2026-09-19.
param postgresEntraAdminObjectId = readEnvironmentVariable('MC_PG_ENTRA_ADMIN_OBJECT_ID', '')
param postgresEntraAdminLogin = readEnvironmentVariable('MC_PG_ENTRA_ADMIN_UPN', '')
