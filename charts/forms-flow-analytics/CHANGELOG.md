# Changelog
## 8.5.0
### Changed
  Set server.env.SCRIPT_NAME to "/redash" and server livenessProbe/readinessProbe
  paths to /redash/ping. Updated appVersion to 8.4.0.

### Fixed
  Added absolute_redirect off; and /redash redirect to /redash/ in proxy-config.yaml.
  Added deepCopy for default server probes in server-deployment.yaml and fixed
  imagePullSecrets template whitespace trimming in server, scheduler and worker
  deployments.

## 8.4.0 (2026-04-14)
