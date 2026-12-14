# Changelog
## 8.5.0
### Changed
  Process engine calls go through forms-flow-process-gateway: BPM_API_URL
  is forms-flow-ai's PROCESS_GATEWAY_SERVICE_URL (was BPM_API_SERVICE_URL,
  Camunda directly). Added BPM_API_PREFIX (forms-flow-ai BPM_API_URL_PREFIX).

### Added (admin billing & usage)
  Added FREE_PLAN_NAME, FREE_PLAN_SUBMISSION_LIMIT, REDIS_ENABLED, REDIS_CLUSTER,
  REDIS_URL, REDIS_USAGE_TTL, USAGE_INIT_LOCK_TTL and USAGE_INIT_MAX_ATTEMPTS to
  ConfigMap, Deployment and values.yaml (default trialPeriod: "30").

### Changed
  Updated image tag to v8.4.0 and appVersion to 8.4.0.

## 8.4.0 (2026-05-05)

### Added

  Added env variables
    STRIPE_WEBHOOK_SECRET
    STRIPE_SECRET_KEY
    STRIPE_PUBLISHABLE_KEY
    STRIPE_PRICING_TABLE_ID
    TRIAL_PERIOD
