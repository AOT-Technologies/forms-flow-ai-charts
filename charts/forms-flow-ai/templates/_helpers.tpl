{{/*
Expand the name of the chart.
*/}}
{{- define "forms-flow-ai.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "forms-flow-ai.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "forms-flow-ai.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "forms-flow-ai.labels" -}}
helm.sh/chart: {{ include "forms-flow-ai.chart" . }}
{{ include "forms-flow-ai.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "forms-flow-ai.selectorLabels" -}}
app.kubernetes.io/name: {{ include "forms-flow-ai.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}


{{/* Fullname suffixed with redis-exporter */}}
{{- define "forms-flow-ai.redisExporter.fullname" -}}
{{- printf "redis-exporter"
 -}}
{{- end -}}

{{/*
Return the proper redisExporter image name
*/}}
{{- define "forms-flow-ai.redisExporter.image" -}}
{{- include "common.images.image" ( dict "imageRoot" .Values.redisExporter.image "global" .Values.global ) -}}
{{- end -}}
{{/*
Labels for redis-exporter
*/}}
{{- define "forms-flow-ai.redisExporter.labels" -}}
{{- include "common.labels.standard" ( dict "customLabels" .Values.commonLabels "context" $ ) }}
app.kubernetes.io/component: redis-exporter
{{- end -}}

{{- define "imagePullSecret" }}
{{- printf "{\"auths\": {\"%s\": {\"auth\": \"%s\"}}}" .Values.imageCredentials.registry (printf "%s:%s" .Values.imageCredentials.username .Values.imageCredentials.password | b64enc) | b64enc }}
{{- end }}

{{/*
The edition of the images: ee or ce.
*/}}
{{- define "forms-flow-ai.edition" -}}
{{- $edition := .Values.edition | default "ee" | toString | lower -}}
{{- if not (has $edition (list "ee" "ce")) -}}
{{- fail (printf "edition must be ee or ce, got %q" $edition) -}}
{{- end -}}
{{- $edition -}}
{{- end }}

{{/*
Client secrets that earlier releases published. No installation may use one, except the Community
Edition, whose realm still ships the first.
*/}}
{{- define "forms-flow-ai.publishedClientSecrets" -}}
e4bdbd25-1467-4f7f-b993-bc4b1944c943 786001d6-68a8-4519-903c-bc5b5a870d68
{{- end }}

{{/*
WEBSOCKET_ENCRYPT_KEY values that earlier releases published (Compose and installers, then this chart's
default). They are never kept.
*/}}
{{- define "forms-flow-ai.publishedWebsocketKeys" -}}
giert989jkwrgb@DR55 FormsFlow.AI
{{- end }}

{{/*
"true" when this render can see the cluster (helm install and upgrade); empty when it cannot (helm template,
--dry-run=client, Argo CD, Flux), where lookup finds nothing. Every namespace has the ServiceAccount "default",
and reading it needs only rights in the release's namespace. A namespace that does not exist yet also gives
empty: create it first, or set the values that the messages below name.
*/}}
{{- define "forms-flow-ai.clusterVisible" -}}
{{- if (lookup "v1" "ServiceAccount" .Release.Namespace "default") -}}true{{- end -}}
{{- end }}

{{/*
Stops a render that would generate a secret without seeing the cluster: every such render would generate a
new one. Argument: dict "ctx" $ "what" "<the secret>" "fix" "<the values that avoid it>".
*/}}
{{- define "forms-flow-ai.requireCluster" -}}
{{- if not (or (include "forms-flow-ai.clusterVisible" .ctx) .ctx.Values.keycloakClients.allowRenderWithoutCluster) -}}
  {{- fail (printf "%s: this render cannot see the cluster (helm template, --dry-run, Argo CD, Flux), so it would generate a new value at every render. Set %s, or keycloakClients.allowRenderWithoutCluster=true to accept that" .what .fix) -}}
{{- end -}}
{{- end }}

{{/*
The websocket key: the value from websocket_encrypt_key; else the one already in the cluster, so that it
stays the same on every upgrade; else a new one. A published value is never used. Nothing stored depends
on the key, so replacing one needs only a restart of forms-flow-bpm.
*/}}
{{- define "forms-flow-ai.websocketKey" -}}
{{- $published := splitList " " (include "forms-flow-ai.publishedWebsocketKeys" .) -}}
{{- $value := .Values.websocket_encrypt_key | default "" | toString -}}
{{- if has $value $published -}}
  {{- $value = "" -}}
{{- end -}}
{{- if not $value -}}
  {{- $existing := (lookup "v1" "Secret" .Release.Namespace .Chart.Name).data | default dict -}}
  {{- if hasKey $existing "WEBSOCKET_ENCRYPT_KEY" -}}
    {{- $value = index $existing "WEBSOCKET_ENCRYPT_KEY" | b64dec -}}
    {{- if has $value $published -}}
      {{- $value = "" -}}
    {{- end -}}
  {{- end -}}
{{- end -}}
{{- if not $value -}}
  {{- include "forms-flow-ai.requireCluster" (dict "ctx" . "what" "WEBSOCKET_ENCRYPT_KEY" "fix" "websocket_encrypt_key, or websocketKeyExistingSecret") -}}
  {{- $value = randAscii 64 | sha256sum -}}
{{- end -}}
{{- $value -}}
{{- end }}
