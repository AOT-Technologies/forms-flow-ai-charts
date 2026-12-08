# Changelog
## 8.5.0

### Added
  New chart for offline form submissions: forms-flow-objectstore.
  Shared settings are read from the forms-flow-ai ConfigMap and Secret
  (see forms-flow-ai 8.5.0).

### Changed
  Updated image tag and appVersion to v8.4.0 and raised busybox resource
  requests/limits to 50m/64Mi.

### Fixed
  Fixed hyphenated .Values.init-job template lookup using index .Values "init-job".
