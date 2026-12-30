# Changelog
## Unreleased

### Security
  - `KEYCLOAK_CLIENTSECRET` comes from `KEYCLOAK_BPM_CLIENT_SECRET` in the Secret
    `forms-flow-ai-keycloak-clients`. The `forms-flow-bpm` client is used by Camunda only.
  - New value `formsflow.keycloakClientsSecret`. The pods restart when that Secret changed and `helm upgrade` runs.
  - The pods restart when `WEBSOCKET_ENCRYPT_KEY` in the Secret `forms-flow-ai` changed and `helm upgrade` runs.
  - New value `formsflow.websocketKeySecret`: read `WEBSOCKET_ENCRYPT_KEY` from a Secret you manage (set it with
    forms-flow-ai's `websocketKeyExistingSecret`). Empty: `formsflow.secret`, as before.
  - New value `camunda.websocket.clientIds` (`WEBSOCKET_CLIENT_IDS`, default `forms-flow-process-gateway`): the
    Keycloak clients that may open the task-event socket. If the process gateway's `BPM_CLIENT_ID` is another
    client, set this value to it; otherwise forms-flow-bpm refuses the gateway and live task events stop.

## 8.4.0 (2026-04-14)
### Changed
  Updated Intentation in deployment yaml