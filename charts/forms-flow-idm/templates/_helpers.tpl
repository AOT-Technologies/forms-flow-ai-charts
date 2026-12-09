{{/*
Name of the Keycloak objects. It is the name that the Bitnami Keycloak chart gave them in earlier
versions of this chart, so an upgrade changes the existing objects in place.
*/}}
{{- define "forms-flow-idm.keycloak.fullname" -}}
{{- printf "%s-keycloak" (include "common.names.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end }}

{{/*
Selector of the Keycloak pods. A StatefulSet's selector cannot change, so these three stay as they were.
*/}}
{{- define "forms-flow-idm.keycloak.selectorLabels" -}}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/name: keycloak
app.kubernetes.io/component: keycloak
{{- end }}

{{- define "forms-flow-idm.keycloak.labels" -}}
{{ include "forms-flow-idm.keycloak.selectorLabels" . }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
app.kubernetes.io/version: {{ .Values.keycloak.image.tag | quote }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "forms-flow-idm.edition" -}}
{{- $edition := .Values.edition | default "ee" | toString | lower -}}
{{- if not (has $edition (list "ee" "ce")) -}}
{{- fail (printf "edition must be ee or ce, got %q" $edition) -}}
{{- end -}}
{{- $edition -}}
{{- end }}

{{/*
The path Keycloak is served under, without a trailing slash ("" for the root).
*/}}
{{- define "forms-flow-idm.keycloak.path" -}}
{{- .Values.keycloak.httpRelativePath | default "/" | trimSuffix "/" -}}
{{- end }}

{{/*
Keycloak's public URL, with a trailing slash.
*/}}
{{- define "forms-flow-idm.keycloak.publicUrl" -}}
{{- $host := tpl (required "keycloak.ingress.hostname is required: the public host name of Keycloak" .Values.keycloak.ingress.hostname | toString) . -}}
{{- printf "https://%s%s/" $host (include "forms-flow-idm.keycloak.path" .) -}}
{{- end }}

{{/*
The image that holds the realm, themes and extensions.
*/}}
{{- define "forms-flow-idm.customizations.image" -}}
{{- $image := .Values.keycloak.customizations.image -}}
{{- $default := ternary "formsflow/keycloak-customizations" "formsflow/keycloak-customizations-ee" (eq (include "forms-flow-idm.edition" .) "ce") -}}
{{- $tag := required "keycloak.customizations.image.tag is required: the formsflow.ai version whose realm, themes and extensions Keycloak gets, for example v8.4.0" $image.tag -}}
{{- printf "%s/%s:%s" $image.registry ($image.repository | default $default) $tag -}}
{{- end }}

{{- define "forms-flow-idm.keycloak.adminSecretName" -}}
{{- .Values.keycloak.auth.existingSecret | default (include "forms-flow-idm.keycloak.fullname" .) -}}
{{- end }}

{{- /* The Bitnami Keycloak chart's name (<release>-keycloak-externaldb), so an upgrade keeps the same Secret. */}}
{{- define "forms-flow-idm.keycloak.databaseSecretName" -}}
{{- .Values.keycloak.externalDatabase.existingSecret | default (printf "%s-externaldb" (include "forms-flow-idm.keycloak.fullname" .)) -}}
{{- end }}
