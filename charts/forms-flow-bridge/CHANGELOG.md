# Changelog
## 8.5.0

### Added
  New chart for offline form submissions: forms-flow-bridge.
  Shared settings are read from the forms-flow-ai ConfigMap and Secret
  (see forms-flow-ai 8.5.0).

### Changed
  Updated image tag and appVersion to v8.4.0; added natsUser ("offline-bridge").
  Updated wait-for-init-jobs to poll the Kubernetes API with the chart's own
  image (python) and proceed when init Jobs are deleted (404) or Complete, and
  raised waitForInitJobs resource requests to 50m/64Mi (128Mi limit).

### Fixed
  Fixed secretKeyRef OFFLINE_NATS_BRIDGE_PASSWORD -> OFFLINE_BRIDGE_NATS_PASSWORD
  in deployment.yaml.
