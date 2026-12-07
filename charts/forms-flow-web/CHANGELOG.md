# Changelog
## Unreleased

### Security
  - The pods restart when `WEBSOCKET_ENCRYPT_KEY` in the Secret `forms-flow-ai` changed and `helm upgrade` runs.
    The key is now generated per installation (see the forms-flow-ai chart); the web app of the current
    images still needs it in the browser.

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