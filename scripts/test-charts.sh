#!/usr/bin/env bash
# Lints every chart and checks what the security-relevant templates render.
#
# It needs only helm (no plugin, no cluster). Without a cluster, `lookup` finds nothing, so the
# generate-once behaviour of the client secrets is not covered here.
#
# Usage: scripts/test-charts.sh        (HELM=/path/to/helm to choose the binary)
set -uo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
HELM="${HELM:-helm}"
failures=0
OUT="$(mktemp)"
trap 'rm -f "$OUT"' EXIT

pass() { echo "  ok    $1"; }
fail() { echo "  FAIL  $1"; failures=$((failures + 1)); }

# render <chart> <helm template args...>: writes the manifest (or the error) to $OUT
render() {
  local chart="$1"; shift
  "$HELM" template "$chart" "charts/$chart" -n test "$@" > "$OUT" 2>&1
}
# has "<text>" "<description>": the last render contains the text
has() { if grep -qF -- "$1" "$OUT"; then pass "$2"; else fail "$2 (missing: $1)"; fi; }
# hasnt "<text>" "<description>": the last render does not contain the text
hasnt() { if grep -qF -- "$1" "$OUT"; then fail "$2 (found: $1)"; else pass "$2"; fi; }
# refuses "<text>" "<description>" <chart> <args...>: rendering fails and the error contains the text
refuses() {
  local text="$1" what="$2"; shift 2
  if render "$@"; then fail "$what (rendered, expected an error)"
  elif grep -qF -- "$text" "$OUT"; then pass "$what"
  else fail "$what (wrong error: $(tail -n 1 "$OUT" | cut -c1-160))"; fi
}
# count "<text>": number of lines of the last render that contain the text
count() { grep -cF -- "$1" "$OUT"; }

PUBLISHED_1="e4bdbd25-1467-4f7f-b993-bc4b1944c943"
PUBLISHED_2="786001d6-68a8-4519-903c-bc5b5a870d68"
# helm template cannot see a cluster; the guard against regenerating secrets is tested on its own below.
AI_BARE=(--set Domain=example.com)
AI=("${AI_BARE[@]}" --set keycloakClients.allowRenderWithoutCluster=true)
IDM=(--set keycloak.ingress.hostname=kc.example.com --set keycloak.customizations.image.tag=v0.0.0)

echo "== dependencies and lint"
for dir in charts/*/; do
  chart="$(basename "$dir")"
  if ! "$HELM" dependency build "$dir" > "$OUT" 2>&1; then fail "$chart: dependency build ($(tail -n 1 "$OUT"))"; continue; fi
  if "$HELM" lint "$dir" "${AI[@]}" "${IDM[@]}" > "$OUT" 2>&1; then pass "$chart: lint"; else fail "$chart: lint"; grep -E "ERROR" "$OUT" | head -5; fi
done

echo "== forms-flow-ai: Keycloak client secrets"
render forms-flow-ai "${AI[@]}" || fail "forms-flow-ai renders"
hasnt "$PUBLISHED_1" "no published secret in the default render"
hasnt "$PUBLISHED_2" "no second published secret in the default render"
hasnt "KEYCLOAK_CLIENTSECRET:" "ee, new installation: the shared Secret holds no client secret"
has 'name: "forms-flow-ai-keycloak-clients"' "the client-secrets Secret is rendered"
has "helm.sh/resource-policy: keep" "Helm never deletes the client-secrets Secret"
for key in BPM WEBAPI GATEWAY MCP ADMIN TENANT_BPM; do has "KEYCLOAK_${key}_CLIENT_SECRET:" "key KEYCLOAK_${key}_CLIENT_SECRET"; done
has 'KEYCLOAK_WEBAPI_CLIENTID: "forms-flow-webapi"' "webapi has its own client (ee)"
has 'KEYCLOAK_MCP_CLIENTID: "forms-flow-mcp"' "MCP has its own client (ee)"
has 'KEYCLOAK_ADMIN_CLIENTID: "forms-flow-admin"' "the admin API has its own client (ee)"

render forms-flow-ai "${AI[@]}" --set keycloakClients.existingSecret=my-secret || fail "renders with existingSecret"
hasnt 'name: "forms-flow-ai-keycloak-clients"' "no Secret is created when existingSecret is set"

refuses "edition: ce needs forms-flow-bpm.clientsecret" "ce without the realm's secret is refused" forms-flow-ai "${AI[@]}" --set edition=ce
refuses "forms-flow-bpm.clientsecret is only for edition: ce" "a fixed secret with ee is refused" forms-flow-ai "${AI[@]}" --set forms-flow-bpm.clientsecret=abc
refuses "edition must be ee or ce" "an unknown edition is refused" forms-flow-ai "${AI[@]}" --set edition=pro

render forms-flow-ai "${AI[@]}" --set edition=ce --set forms-flow-bpm.clientsecret=the-ce-secret || fail "renders with edition ce"
ce_value="$(printf 'the-ce-secret' | base64)"
has "KEYCLOAK_BPM_CLIENT_SECRET: \"$ce_value\"" "ce: bpm uses the given secret"
has "KEYCLOAK_WEBAPI_CLIENT_SECRET: \"$ce_value\"" "ce: webapi shares it"
hasnt "KEYCLOAK_GATEWAY_CLIENT_SECRET: \"$ce_value\"" "ce: the gateway secret is still generated"
has 'KEYCLOAK_WEBAPI_CLIENTID: "forms-flow-bpm"' "ce: webapi uses the forms-flow-bpm client"
has 'KEYCLOAK_CLIENTSECRET: "the-ce-secret"' "ce: KEYCLOAK_CLIENTSECRET is kept for one release (charts not upgraded yet)"

echo "== forms-flow-ai: renders without the cluster"
refuses "keycloakClients: this render cannot see the cluster" "client secrets are not generated without the cluster" forms-flow-ai "${AI_BARE[@]}" --set websocket_encrypt_key=my-own-websocket-key
refuses "WEBSOCKET_ENCRYPT_KEY: this render cannot see the cluster" "the websocket key is not generated without the cluster" forms-flow-ai "${AI_BARE[@]}" --set keycloakClients.existingSecret=my-secret
render forms-flow-ai "${AI_BARE[@]}" --set keycloakClients.existingSecret=my-secret --set websocket_encrypt_key=my-own-websocket-key \
  && pass "renders without the cluster when both are given" || fail "renders without the cluster when both are given"
render forms-flow-ai "${AI_BARE[@]}" --set keycloakClients.existingSecret=my-secret --set websocketKeyExistingSecret=my-ws \
  && pass "renders without the cluster with websocketKeyExistingSecret" || fail "renders with websocketKeyExistingSecret"
hasnt "WEBSOCKET_ENCRYPT_KEY:" "websocketKeyExistingSecret: Secret forms-flow-ai has no websocket key"

echo "== forms-flow-ai: websocket key"
render forms-flow-ai "${AI[@]}" || fail "forms-flow-ai renders"
hasnt "giert989jkwrgb@DR55" "no published websocket key in the default render"
hasnt 'WEBSOCKET_ENCRYPT_KEY: "FormsFlow.AI"' "the old chart default is gone"
if grep -qE '^  WEBSOCKET_ENCRYPT_KEY: "[0-9a-f]{64}"$' "$OUT"; then pass "a websocket key is generated"; else fail "no generated websocket key"; fi
for old in "FormsFlow.AI" "giert989jkwrgb@DR55"; do
  render forms-flow-ai "${AI[@]}" --set-string "websocket_encrypt_key=$old" || fail "renders with websocket_encrypt_key=$old"
  hasnt "WEBSOCKET_ENCRYPT_KEY: \"$old\"" "a published websocket key ($old) is replaced"
done
render forms-flow-ai "${AI[@]}" --set websocket_encrypt_key=my-own-websocket-key || fail "renders with an own websocket key"
has 'WEBSOCKET_ENCRYPT_KEY: "my-own-websocket-key"' "an own websocket key is kept"
render forms-flow-bpm || fail "forms-flow-bpm renders"
has "checksum/websocket-key:" "forms-flow-bpm: restarts when the websocket key changes"
if grep -A4 -F -- "- name: WEBSOCKET_ENCRYPT_KEY" "$OUT" | grep -qF -- 'name: "forms-flow-ai"'; then pass "forms-flow-bpm: websocket key from Secret forms-flow-ai by default"; else fail "forms-flow-bpm: websocket key source (default)"; fi
render forms-flow-bpm --set formsflow.websocketKeySecret=my-ws || fail "forms-flow-bpm renders with websocketKeySecret"
if grep -A4 -F -- "- name: WEBSOCKET_ENCRYPT_KEY" "$OUT" | grep -qF -- 'name: "my-ws"'; then pass "forms-flow-bpm: websocket key from formsflow.websocketKeySecret"; else fail "forms-flow-bpm: websocketKeySecret not used"; fi
render forms-flow-bpm || fail "forms-flow-bpm renders"
if grep -A1 -F -- "- name: WEBSOCKET_CLIENT_IDS" "$OUT" | grep -qF -- 'value: "forms-flow-process-gateway"'; then pass "forms-flow-bpm: only the gateway's client may open the task-event socket by default"; else fail "forms-flow-bpm: WEBSOCKET_CLIENT_IDS default"; fi
render forms-flow-bpm --set 'camunda.websocket.clientIds=my-gateway\,other' || fail "forms-flow-bpm renders with camunda.websocket.clientIds"
if grep -A1 -F -- "- name: WEBSOCKET_CLIENT_IDS" "$OUT" | grep -qF -- 'value: "my-gateway,other"'; then pass "forms-flow-bpm: WEBSOCKET_CLIENT_IDS from camunda.websocket.clientIds"; else fail "forms-flow-bpm: camunda.websocket.clientIds not used"; fi
render forms-flow-web || fail "forms-flow-web renders"
hasnt "REACT_APP_WEBSOCKET_ENCRYPT_KEY" "forms-flow-web: the websocket key is not sent to the browser"

echo "== services read their own client"
check_service() {  # <chart> <env var> <key>
  render "$1" || { fail "$1 renders"; return; }
  if grep -A4 -F -- "- name: $2" "$OUT" | grep -qF -- "key: $3"; then pass "$1: $2 comes from $3"; else fail "$1: $2 does not come from $3"; fi
}
check_service forms-flow-api BPM_CLIENT_ID KEYCLOAK_WEBAPI_CLIENTID
check_service forms-flow-api BPM_CLIENT_SECRET KEYCLOAK_WEBAPI_CLIENT_SECRET
check_service forms-flow-api BPM_TENANT_CLIENT_SECRET KEYCLOAK_TENANT_BPM_CLIENT_SECRET
check_service forms-flow-bpm KEYCLOAK_CLIENTSECRET KEYCLOAK_BPM_CLIENT_SECRET
check_service forms-flow-mcp MCP_OIDC_CLIENT_ID KEYCLOAK_MCP_CLIENTID
check_service forms-flow-mcp MCP_OIDC_CLIENT_SECRET KEYCLOAK_MCP_CLIENT_SECRET
check_service forms-flow-admin KEYCLOAK_ADMIN_CLIENT KEYCLOAK_ADMIN_CLIENTID
check_service forms-flow-admin KEYCLOAK_ADMIN_SECRET KEYCLOAK_ADMIN_CLIENT_SECRET
check_service forms-flow-admin BPM_CLIENT_SECRET KEYCLOAK_TENANT_BPM_CLIENT_SECRET
for chart in forms-flow-api forms-flow-bpm forms-flow-mcp forms-flow-admin; do
  render "$chart" && hasnt "key: KEYCLOAK_CLIENTSECRET" "$chart: no reference to the removed shared key"
  has "checksum/keycloak-clients:" "$chart: restarts when the client secrets change"
done

echo "== forms-flow-idm: Keycloak"
refuses "keycloak.customizations.image.tag is required" "a missing realm image tag is refused" forms-flow-idm --set keycloak.ingress.hostname=kc.example.com
refuses "keycloak.ingress.hostname is required" "a missing host name is refused" forms-flow-idm --set keycloak.customizations.image.tag=v0.0.0
refuses "edition must be ee or ce" "an unknown edition is refused" forms-flow-idm "${IDM[@]}" --set edition=pro

render forms-flow-idm "${IDM[@]}" || fail "forms-flow-idm renders"
has "image: quay.io/keycloak/keycloak:" "Keycloak runs from the official image"
hasnt "bitnami/keycloak" "no Bitnami Keycloak image"
hasnt "bitnamilegacy/keycloak" "no bitnamilegacy Keycloak image"
has "image: docker.io/formsflow/keycloak-customizations-ee:v0.0.0" "ee: the realm comes from the ee image"
for name in KEYCLOAK_BPM_CLIENT_SECRET KEYCLOAK_WEBAPI_CLIENT_SECRET KEYCLOAK_GATEWAY_CLIENT_SECRET KEYCLOAK_MCP_CLIENT_SECRET; do
  if grep -A5 -F -- "- name: $name" "$OUT" | grep -qF -- 'name: "forms-flow-ai-keycloak-clients"'; then pass "Keycloak gets $name from the Secret"; else fail "Keycloak does not get $name from the Secret"; fi
done
has "key: FORMSFLOW_WEB_URL" "Keycloak gets the web URL"
has "key: BPM_API_URL" "Keycloak gets the Camunda URL"
has "is a client secret that was published in an earlier release" "the startup check is in the pod"
has 'value: "ee"' "the startup check is on (ee)"
# An upgrade changes the existing objects in place only while these stay as the Bitnami chart had them.
has "name: forms-flow-idm-keycloak-env-vars" "ConfigMap name is unchanged"
has "serviceName: forms-flow-idm-keycloak-headless" "StatefulSet serviceName is unchanged"
has "podManagementPolicy: Parallel" "StatefulSet podManagementPolicy is unchanged"
[ "$(count 'app.kubernetes.io/name: keycloak')" -ge 4 ] && pass "selector label name=keycloak is unchanged" || fail "selector label name=keycloak"
[ "$(count 'app.kubernetes.io/component: keycloak')" -ge 4 ] && pass "selector label component=keycloak is unchanged" || fail "selector label component=keycloak"
has 'KC_HOSTNAME: "https://kc.example.com/auth"' "Keycloak's public URL"
has "name: forms-flow-idm-keycloak-externaldb" "external DB Secret keeps the Bitnami name"

render forms-flow-idm "${IDM[@]}" --set edition=ce || fail "forms-flow-idm renders with edition ce"
has "image: docker.io/formsflow/keycloak-customizations:v0.0.0" "ce: the realm comes from the ce image"
has 'value: "ce"' "ce: the secret check is off"

render forms-flow-idm "${IDM[@]}" --set mcpUrl=https://mcp.example.com || fail "forms-flow-idm renders with mcpUrl"
has 'value: "https://mcp.example.com"' "the MCP URL reaches Keycloak"
refuses "mcpUrl is required when mcpEnabled is true" "mcpEnabled without mcpUrl is refused" forms-flow-idm "${IDM[@]}" --set mcpEnabled=true
render forms-flow-idm "${IDM[@]}" --set mcpEnabled=true --set mcpUrl=https://mcp.example.com \
  && pass "mcpEnabled with mcpUrl renders" || fail "mcpEnabled with mcpUrl renders"

echo
if [ "$failures" -eq 0 ]; then echo "All chart checks passed."; else echo "$failures chart check(s) FAILED."; fi
exit "$((failures > 0))"
