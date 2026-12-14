{{/*
forms-flow-offline-worker helpers, in the style of forms-flow-api. Objects are named with
common.names.fullname: the release name when it contains the chart name
(install the release as "forms-flow-offline-worker"), or fullnameOverride.
*/}}

{{/* The objects' name. */}}
{{- define "forms-flow-offline-worker.name" -}}
{{- include "common.names.fullname" . -}}
{{- end -}}

{{/*
Labels for objects other than the Deployment (ConfigMaps, Jobs, ...).
Usage: {{ include "forms-flow-offline-worker.labels" (dict "name" "<object name>" "component" "x" "context" $) }}
An object named other than the chart (an init Job) gets its own
app.kubernetes.io/name, so its pods are not selected by the Service.
*/}}
{{- define "forms-flow-offline-worker.labels" -}}
{{- $custom := .context.Values.commonLabels | default dict -}}
{{- if ne .name (include "common.names.fullname" .context) -}}
{{- $custom = merge (dict "app.kubernetes.io/name" .name) $custom -}}
{{- end -}}
{{ include "common.labels.standard" (dict "customLabels" $custom "context" .context) }}
app.kubernetes.io/component: {{ .component }}
{{- end -}}

{{/* Create the name of the service account to use. */}}
{{- define "forms-flow-offline-worker.serviceAccountName" -}}
{{- if .Values.serviceAccount.create -}}
{{- default (include "common.names.fullname" .) .Values.serviceAccount.name -}}
{{- else -}}
{{- default "default" .Values.serviceAccount.name -}}
{{- end -}}
{{- end -}}

{{/* Return the proper forms-flow-offline-worker image name. */}}
{{- define "forms-flow-offline-worker.image" -}}
{{ include "common.images.image" (dict "imageRoot" .Values.image "global" .Values.global) }}
{{- end -}}

{{/* Another image (init containers, Jobs). Usage: {{ include "forms-flow-offline-worker.images.image" (dict "image" .Values.busybox.image "context" $) }} */}}
{{- define "forms-flow-offline-worker.images.image" -}}
{{ include "common.images.image" (dict "imageRoot" .image "global" .context.Values.global) }}
{{- end -}}

{{/* Return the proper Docker Image Registry Secret Names (the Deployment's images). */}}
{{- define "forms-flow-offline-worker.imagePullSecrets" -}}
{{- $imgs := list .Values.image -}}
{{- if and .Values.waitForInitJobs.image .Values.waitForInitJobs.image.repository -}}
{{- $imgs = append $imgs .Values.waitForInitJobs.image -}}
{{- end -}}
{{- include "common.images.renderPullSecrets" (dict "images" $imgs "context" $) -}}
{{- end -}}

{{/* imagePullSecrets for other images. Usage: {{ include "forms-flow-offline-worker.pullSecrets" (dict "images" (list .Values.image) "context" $) | nindent 6 }} */}}
{{- define "forms-flow-offline-worker.pullSecrets" -}}
{{- include "common.images.renderPullSecrets" (dict "images" .images "context" .context) -}}
{{- end -}}

{{/*
An env var read from the forms-flow-ai ConfigMap / Secret (formsflow.configmap / formsflow.secret).
Usage: {{ include "forms-flow-offline-worker.aiConfig" (list "NATS_URL" "OFFLINE_NATS_URL" $) }}
*/}}
{{- define "forms-flow-offline-worker.aiConfig" -}}
{{- $ctx := index . 2 -}}
- name: {{ index . 0 }}
  valueFrom: {configMapKeyRef: {name: {{ $ctx.Values.formsflow.configmap | quote }}, key: {{ index . 1 }}}}
{{- end -}}

{{- define "forms-flow-offline-worker.aiSecret" -}}
{{- $ctx := index . 2 -}}
- name: {{ index . 0 }}
  valueFrom: {secretKeyRef: {name: {{ $ctx.Values.formsflow.secret | quote }}, key: {{ index . 1 }}}}
{{- end -}}

{{/*
Init container: waits until each init Job (waitForInitJobs.jobs:
forms-flow-queue-init, forms-flow-objectstore-init) has either been deleted by
Helm (404 / NotFound after hook-succeeded cleanup) or reached condition
Complete=True (for example, if Helm timed out before deleting the finished
Job, or the Job was applied without hook deletion). A running or Failed Job
keeps the pod waiting until timeout.
*/}}
{{- define "forms-flow-offline-worker.waitForInitJobs" -}}
{{- with .Values.waitForInitJobs.jobs -}}
{{- $w := $.Values.waitForInitJobs -}}
{{- $img := $.Values.image -}}
{{- if and $w.image $w.image.repository -}}
{{- $img = $w.image -}}
{{- end -}}
- name: wait-for-init-jobs
  image: {{ include "common.images.image" (dict "imageRoot" $img "global" $.Values.global) }}
  imagePullPolicy: {{ $img.pullPolicy | default "IfNotPresent" | quote }}
  env:
    - name: POD_NAMESPACE
      value: {{ include "common.names.namespace" $ | quote }}
    - name: WAIT_TIMEOUT
      value: {{ $w.timeout | quote }}
  command: ["python", "-B", "-c"]
  args:
    - |
      import json, os, re, ssl, sys, time, urllib.error, urllib.request
      ns, raw = os.environ["POD_NAMESPACE"], os.environ.get("WAIT_TIMEOUT", "900s").strip()
      parts = re.findall(r"(\d+)([hms])", raw)
      secs = sum(int(v) * {"h": 3600, "m": 60, "s": 1}[u] for v, u in parts) if parts else int(raw)
      deadline = time.monotonic() + secs
      host = os.environ["KUBERNETES_SERVICE_HOST"]
      host = f"[{host}]" if ":" in host else host
      base = f"https://{host}:{os.environ['KUBERNETES_SERVICE_PORT']}/apis/batch/v1/namespaces/{ns}/jobs"
      token = open("/var/run/secrets/kubernetes.io/serviceaccount/token").read().strip()
      ctx = ssl.create_default_context(cafile="/var/run/secrets/kubernetes.io/serviceaccount/ca.crt")
      opener = urllib.request.build_opener(urllib.request.ProxyHandler({}), urllib.request.HTTPSHandler(context=ctx))
      headers = {"Authorization": f"Bearer {token}"}
      pending = sys.argv[1:]
      while pending:
          still = []
          for j in pending:
              req = urllib.request.Request(f"{base}/{j}", headers=headers)
              try:
                  with opener.open(req, timeout=10) as r:
                      st = json.load(r).get("status", {})
                  conds = {c.get("type"): c.get("status") for c in st.get("conditions", [])}
                  if conds.get("Complete") == "True":
                      print(f"job/{j}: complete", flush=True)
                  else:
                      print(f"job/{j}: waiting (active={st.get('active', 0)}, failed={st.get('failed', 0)}, conditions={conds})", flush=True)
                      still.append(j)
              except urllib.error.HTTPError as e:
                  if e.code == 404:
                      print(f"job/{j}: not found (already deleted / done)", flush=True)
                  else:
                      print(f"job/{j}: HTTP {e.code}", flush=True)
                      still.append(j)
              except Exception as e:
                  print(f"job/{j}: {e}", flush=True)
                  still.append(j)
          if not still:
              sys.exit(0)
          if time.monotonic() >= deadline:
              print(f"Timed out after {raw} waiting for: {', '.join(still)}", flush=True)
              sys.exit(1)
          pending = still
          time.sleep(5)
    {{- range $.Values.waitForInitJobs.jobs }}
    - {{ . | quote }}
    {{- end }}
  resources: {{- toYaml $w.resources | nindent 4 }}
{{- end }}
{{- end -}}
