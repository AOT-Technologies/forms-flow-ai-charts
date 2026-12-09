# Changelog
## Unreleased

### Security
  - `KEYCLOAK_CLIENTSECRET` comes from `KEYCLOAK_BPM_CLIENT_SECRET` in the Secret
    `forms-flow-ai-keycloak-clients`. The `forms-flow-bpm` client is used by Camunda only.
  - New value `formsflow.keycloakClientsSecret`. The pods restart when that Secret changed and `helm upgrade` runs.
  - The pods restart when `WEBSOCKET_ENCRYPT_KEY` in the Secret `forms-flow-ai` changed and `helm upgrade` runs.
  - New value `formsflow.websocketKeySecret`: read `WEBSOCKET_ENCRYPT_KEY` from a Secret you manage (set it with
    forms-flow-ai's `websocketKeyExistingSecret`). Empty: `formsflow.secret`, as before.

## 8.4.0 (2026-04-14)
### Changed
  Updated Intentation in deployment yaml