# Changelog
## 8.5.0

### Added
  New chart for offline form submissions: forms-flow-edge.
  Shared settings are read from the forms-flow-ai ConfigMap and Secret
  (see forms-flow-ai 8.5.0).

### Changed
  Updated image tag and appVersion to v8.4.0; raised ExtraContainer requests to
  50m/64Mi and updated container resources to requests 100m/256Mi and limits
  500m/1Gi.
