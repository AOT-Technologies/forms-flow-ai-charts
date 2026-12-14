# Changelog
## 8.5.0

### Added
  New chart for offline form submissions: forms-flow-offline-worker.
  Shared settings are read from the forms-flow-ai ConfigMap and Secret
  (see forms-flow-ai 8.5.0).
  Process engine calls go through forms-flow-process-gateway: BPM_API_URL
  is forms-flow-ai's PROCESS_GATEWAY_SERVICE_URL, with BPM_API_URL_PREFIX.

### Changed
  Updated image tag and appVersion to v8.4.0. Updated wait-for-init-jobs to poll
  the Kubernetes API with the chart's own image (python) and proceed when init
  Jobs are deleted (404) or Complete, raised waitForInitJobs resource requests
  to 50m/64Mi (128Mi limit), and updated container resources to requests
  100m/256Mi and limits 500m/1Gi.
