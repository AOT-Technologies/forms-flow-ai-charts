# Changelog
## Unreleased

### Security
  - webapi logs in to Keycloak as its own client. `BPM_CLIENT_ID` comes from `KEYCLOAK_WEBAPI_CLIENTID` and
    `BPM_CLIENT_SECRET` from `KEYCLOAK_WEBAPI_CLIENT_SECRET` in the Secret `forms-flow-ai-keycloak-clients`.
  - New variable `BPM_TENANT_CLIENT_SECRET`: the secret that the `{tenant}-forms-flow-bpm` clients share.
  - New value `formsflow.keycloakClientsSecret`. The pods restart when that Secret changed and `helm upgrade` runs.

## 8.4.0 (2026-04-14)

### Added
  Added env variables

    AI_FORM_GENERATION_LIMIT_TRIAL
    AI_FORM_GENERATION_LIMIT_PAID
    OPENAI_API_KEY