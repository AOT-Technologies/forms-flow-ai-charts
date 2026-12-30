# Changelog
## Unreleased

### Security
  - `REACT_APP_WEBSOCKET_ENCRYPT_KEY` is no longer passed to the browser: the web app does not use it. The key
    stays with forms-flow-bpm (see the forms-flow-ai chart).

## 8.4.0 (2025-04-14)


### Added

  Added env variables in config map and deployment yaml
     URL_PRIVACY_POLICY
     URL_UPGRADE
     URL_CONTACT_SALES
     URL_TERMS_AND_CONDITIONS
     REACT_APP_PRODUCT_FRUIT_WORKSPACE_CODE
     REACT_APP_GOOGLE_ANALYTICS_KEY    
     
  Updated with env variables in `README.md`