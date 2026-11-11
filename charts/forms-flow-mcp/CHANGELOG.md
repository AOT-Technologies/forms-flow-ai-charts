# Changelog
## Unreleased

### Security
  - MCP logs in to Keycloak as its own client. `MCP_OIDC_CLIENT_ID` comes from `KEYCLOAK_MCP_CLIENTID` and
    `MCP_OIDC_CLIENT_SECRET` from `KEYCLOAK_MCP_CLIENT_SECRET` in the Secret `forms-flow-ai-keycloak-clients`.
  - New value `formsflow.keycloakClientsSecret`. The pods restart when that Secret changed and `helm upgrade` runs.
  - Set `mcpUrl` in the forms-flow-idm chart to the public URL of MCP, so Keycloak allows its login callback.

## 8.4.0 (2026-4-28)

### Changed
  Updated image tag to v8.4.0.
### Updates
Added Env variables for forms-flow-ai-mcp.
 MCP_MULTI_TENANCY_ENABLED
  MCP_SERVER_HOST
  MCP_SERVER_PORT
  MCP_FORMSFLOW_ADMIN_URL
  FORMSFLOW_BEARER_TOKEN
  MCP_USERNAME
  MCP_PASSWORD
  MCP_ROPC_CLIENT_ID
  MCP_ROPC_CLIENT_SECRET