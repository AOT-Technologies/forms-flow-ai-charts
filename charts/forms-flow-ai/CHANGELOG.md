# Changelog
## Unreleased

### Security
  The Keycloak client secrets are generated per installation.

  - New Secret `forms-flow-ai-keycloak-clients` with one secret per Keycloak client. The values are generated
    once, kept on upgrade, and never deleted by Helm. `keycloakClients.existingSecret` uses your own Secret,
    which is required for GitOps tools that render without access to the cluster.
  - A render that cannot see the cluster (helm template, --dry-run, Argo CD, Flux) stops instead of generating
    the client secrets or the websocket key again. Set `keycloakClients.existingSecret` and
    `websocket_encrypt_key` (or the new `websocketKeyExistingSecret`), or `keycloakClients.allowRenderWithoutCluster:
    true` to accept new values at every render.
  - `forms-flow-bpm.clientsecret` no longer has a default. The earlier default was a published value.
  - New value `edition` (`ee` by default). With `edition: ce` every service keeps the single `forms-flow-bpm`
    client and `forms-flow-bpm.clientsecret` is required, because the Community Edition realm is not hardened yet.
  - `websocket_encrypt_key` no longer has a default (it was `FormsFlow.AI`, a published value). Left empty, the
    key is generated once and kept on upgrades in the Secret `forms-flow-ai`; a published value is replaced. It
    encrypts the token on the BPM socket. Upgrade `forms-flow-bpm` after this chart so it picks up the new key.

### Changed
  - The other charts read their client secret from `forms-flow-ai-keycloak-clients`. `KEYCLOAK_CLIENTSECRET`
    stays in the Secret `forms-flow-ai` for this release only, so that pods of charts not upgraded yet keep
    working: with `edition: ce` it is `forms-flow-bpm.clientsecret`, with `edition: ee` the value already in the
    cluster (a new installation gets none). It is removed in the next release.
  - New keys `KEYCLOAK_WEBAPI_CLIENTID`, `KEYCLOAK_MCP_CLIENTID` and `KEYCLOAK_ADMIN_CLIENTID` in the Secret
    `forms-flow-ai`.

### Upgrade notes
  An existing Keycloak realm is not changed by a chart upgrade. Migrate it with `secure_realm.py`; the
  forms-flow-idm chart's README has the steps.

## 8.4.0 (2025-04-14)
### Added
  Support for custom environment variables in configmap template.

  Added env variables in config and secret
    USER_NAME_DISPLAY_CLAIM 
    ENABLE_COMPACT_FORM_VIEW
    FORMIO_DB_NAME
    CHROME_DRIVER_TIMEOUT
    CONFIGURE_LOGS
    AI_FORM_GENERATION_LIMIT_TRIAL
    AI_FORM_GENERATION_LIMIT_PAID
    OPENAI_API_KEY

