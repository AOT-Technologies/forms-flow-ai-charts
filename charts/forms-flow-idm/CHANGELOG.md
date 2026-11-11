# Changelog
## Unreleased

### Changed
  Keycloak runs from the official image `quay.io/keycloak/keycloak:26.7.2`, with this chart's own templates. The
  Bitnami Keycloak chart and the `bitnamilegacy/keycloak` image are no longer used.

  - An existing release is upgraded in place: the object names are unchanged and Keycloak keeps its database.
  - The chart reads only the values listed in the README. Other `keycloak.*` values of the Bitnami chart are
    ignored; see "Upgrading" in the README.
  - `keycloak.customizations.image.tag` is required: the formsflow.ai version whose realm, themes and extensions
    Keycloak gets. The earlier default `formsflow/keycloak-customizations:v7.3.0` held a realm with a published
    client secret.
  - New values `edition`, `formsflow.configmap`, `formsflow.keycloakClientsSecret`, `mcpUrl`.

### Security
  - Keycloak gets one secret per client from the Secret `forms-flow-ai-keycloak-clients` and the public URLs from
    the ConfigMap `forms-flow-ai`. The realm takes its client secrets and redirect URIs from them.
  - Keycloak does not start with a missing or published client secret, or with a missing or invalid public URL.

### Upgrade notes
  An existing realm is not changed by the upgrade and keeps the published `forms-flow-bpm` secret. Migrate it
  with `secure_realm.py`; see "Upgrading" in the README.

## 8.4.0 (2025-04-14)

### Added
  Updated with the following new custom env variables

  FF_ADMIN_API_URL
  FF_KEYCLOAK_PUBLIC_URL
  HUBSPOT_ENABLED
  HUBSPOT_BASE_URL
  HUBSPOT_ACCESS_TOKEN
  HUBSPOT_PIPELINE_ID
  HUBSPOT_DEAL_STAGE_ID
  HUBSPOT_OWNER_ID
  HUBSPOT_DEAL_SOURCE
 
 Updated with new mount volume of sidecar customization for provider dir