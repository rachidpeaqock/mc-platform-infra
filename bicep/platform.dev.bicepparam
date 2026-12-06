// dev — stage 2. Identifiers only; the one secret is fetched from the
// vault at deploy time by whoever runs this, never written down.
using 'platform.bicep'

param env = 'dev'
param location = 'francecentral'
param staticWebAppLocation = 'eastus2'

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
