# Changelog
## 8.5.0

### Added
  New chart for offline form submissions: forms-flow-queue.
  Shared settings are read from the forms-flow-ai ConfigMap and Secret
  (see forms-flow-ai 8.5.0).

### Changed
  Updated appVersion and init-job image tag to v8.4.0; raised busybox resource
  requests/limits to 50m/64Mi.

### Fixed
  Fixed hyphenated .Values.init-job template lookup using index .Values "init-job"
  and removed double quoting on NATS_USER in queue-init-job-configmap.yaml.
