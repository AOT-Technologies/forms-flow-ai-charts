# Changelog
## Unreleased

### Security
  - The admin API logs in to Keycloak as its own client. `KEYCLOAK_ADMIN_CLIENT` comes from
    `KEYCLOAK_ADMIN_CLIENTID` and `KEYCLOAK_ADMIN_SECRET` from `KEYCLOAK_ADMIN_CLIENT_SECRET`.
  - `BPM_CLIENT_SECRET`, the secret that a new tenant's bpm client gets, comes from
    `KEYCLOAK_TENANT_BPM_CLIENT_SECRET`.
  - New value `formsflow.keycloakClientsSecret`. The pods restart when that Secret changed and `helm upgrade` runs.

## 8.4.0 (2026-05-05)

### Added

  Added env variables
    STRIPE_WEBHOOK_SECRET
    STRIPE_SECRET_KEY
    STRIPE_PUBLISHABLE_KEY
    STRIPE_PRICING_TABLE_ID
    TRIAL_PERIOD
