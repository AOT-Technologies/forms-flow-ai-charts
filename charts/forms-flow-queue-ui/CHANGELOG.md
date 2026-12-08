# Changelog
## 8.5.0

### Added
  New chart for offline form submissions: forms-flow-queue-ui.
  Shared settings are read from the forms-flow-ai ConfigMap and Secret
  (see forms-flow-ai 8.5.0).

### Changed
  Updated appVersion to v8.4.0 and raised busybox, ExtraContainer and container
  resource requests to 50m/64Mi.

### Fixed
  Fixed secretKeyRef OFFLINE_NATS_VIEWER_PASSWORD -> OFFLINE_VIEWER_NATS_PASSWORD
  in deployment.yaml.
