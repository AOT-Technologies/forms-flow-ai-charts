# Forms-flow-idm

The **formsflow.ai** framework can be connected to any OpenID Connect compliant identity server. To date, we have
only tested [Keycloak](https://github.com/keycloak/keycloak). This chart installs Keycloak with the formsflow.ai
realm, themes and extensions, and a PostgreSQL database for it.

> If you have an external Keycloak, you do not need this chart. See the formsflow.ai documentation for the realm
> configuration.

## What the chart installs

- **Keycloak**, from the official image `quay.io/keycloak/keycloak`, as a StatefulSet with a Service and an Ingress.
- **An init container** from the `keycloak-customizations` image of your formsflow.ai version. It copies the realm
  file, the themes and the extensions into the Keycloak pod.
- **PostgreSQL** (the `postgresql-ha` chart), which holds Keycloak's data. Keycloak keeps nothing in its own pod.

Keycloak creates the formsflow.ai realm from the realm file at its first start. It never changes an existing realm
afterwards, also not when the chart is upgraded.

## Prerequisites

- Kubernetes 1.23+
- Helm 3.8.0+
- The **forms-flow-ai chart, installed first** in the same namespace. This chart reads from it:
  - the ConfigMap `forms-flow-ai`: the public URLs, which become the redirect URIs of the login clients;
  - the Secret `forms-flow-ai-keycloak-clients`: one secret per Keycloak client, which Keycloak puts into the
    realm when it creates it.

## Installing the chart

```console
helm upgrade --install forms-flow-idm forms-flow-idm \
  --set keycloak.ingress.hostname=KEYCLOAK_HOST \
  --set keycloak.ingress.ingressClassName=INGRESS_CLASS \
  --set keycloak.customizations.image.tag=FORMSFLOW_VERSION \
  --set postgresql-ha.postgresql.podSecurityContext.enabled=true
```

Two values have no default:

| Value | Meaning |
|---|---|
| `keycloak.ingress.hostname` | The public host name of Keycloak. Keycloak is served at `https://<hostname>/auth/` |
| `keycloak.customizations.image.tag` | The formsflow.ai version. The realm in this image must match your services |

Do not use a `keycloak-customizations` tag from before the security hardening with `edition: ee`. Its realm holds a
client secret that is published in the formsflow.ai repositories, and the services of this release cannot log in to
it. **Minimum tag:** the first formsflow.ai release that includes the Keycloak hardening (FWF-6781); `v8.4.0` and
earlier are from before it. The chart does not check the tag, so install the charts only together with that
release.

The `-ee` realm image may be in a private registry. Then create an image pull secret in the namespace and pass it
with `--set keycloak.imagePullSecrets[0]=<pull secret name>`; it is used for both images.

**Multi-tenant installations with forms-flow-admin:** no imported realm has the `forms-flow-admin` client that the
admin API logs in with. After Keycloak is up, create it (and any other missing client) with
`secure_realm.py create-clients` from forms-flow-ai-ee `forms-flow-idm/migration`, with the Secret
`forms-flow-ai-keycloak-clients` as the env file, as in "Helm installations" of its `SECURE_REALM.md`:

```console
kubectl -n <namespace> get secret forms-flow-ai-keycloak-clients \
  -o go-template='{{range $k, $v := .data}}{{$k}}={{$v | base64decode}}{{"\n"}}{{end}}' > clients.env
uv run secure_realm.py create-clients --multitenant --env-file clients.env --apply
```

Keep `clients.env` outside any repository and delete it afterwards. Then install forms-flow-admin.

## Startup check

Keycloak does not start when:

- one of the client secrets `KEYCLOAK_BPM_CLIENT_SECRET`, `KEYCLOAK_WEBAPI_CLIENT_SECRET`,
  `KEYCLOAK_GATEWAY_CLIENT_SECRET` or `KEYCLOAK_MCP_CLIENT_SECRET` is missing, or is a secret that an earlier
  release published;
- the web or Camunda URL is missing or is not an `http(s)` URL.

The pod log names the variable. The secrets come from the Secret `forms-flow-ai-keycloak-clients`.

## Editions

Set `edition` to the same value as in the forms-flow-ai chart.

| `edition` | Realm image (default) | Client secrets |
|---|---|---|
| `ee` (default) | `formsflow/keycloak-customizations-ee` | Checked at startup |
| `ce` | `formsflow/keycloak-customizations` | Not checked. The Community Edition realm is not hardened yet: it has one shared client with a published secret |

## Parameters

### formsflow.ai parameters

| Name | Description | Value |
|---|---|---|
| `edition` | Edition of the images: `ee` or `ce` | `ee` |
| `formsflow.configmap` | Name of the forms-flow-ai ConfigMap | `forms-flow-ai` |
| `formsflow.keycloakClientsSecret` | Name of the Secret with the Keycloak client secrets | `forms-flow-ai-keycloak-clients` |
| `mcpUrl` | Public URL of forms-flow-mcp. Keycloak allows the MCP login only from it. Empty when MCP is not deployed | `""` |
| `mcpEnabled` | `true` when forms-flow-mcp is deployed: rendering then stops when `mcpUrl` is empty | `false` |
| `existingSecret` | Name of an existing Secret with extra environment variables for Keycloak, in place of the chart's `forms-flow-idm` Secret. Then set `keycloak.extraEnvVarsSecret` to the same name | `""` |

### Keycloak parameters

These are all the Keycloak values that the chart reads.

| Name | Description | Value |
|---|---|---|
| `keycloak.image.registry` | Keycloak image registry | `quay.io` |
| `keycloak.image.repository` | Keycloak image repository | `keycloak/keycloak` |
| `keycloak.image.tag` | Keycloak image tag | `26.7.2` |
| `keycloak.image.pullPolicy` | Keycloak image pull policy | `IfNotPresent` |
| `keycloak.customizations.image.registry` | Registry of the realm image | `docker.io` |
| `keycloak.customizations.image.repository` | Repository of the realm image. Empty: chosen by `edition` | `""` |
| `keycloak.customizations.image.tag` | **Required.** The formsflow.ai version | `""` |
| `keycloak.customizations.image.pullPolicy` | Pull policy of the realm image | `Always` |
| `keycloak.imagePullSecrets` | Names of image pull secrets, for both images | `[]` |
| `keycloak.replicas` | Number of Keycloak pods. More than one needs `keycloak.cache.enabled: true` | `1` |
| `keycloak.auth.adminUser` | Name of the first admin user (master realm) | `admin` |
| `keycloak.auth.adminPassword` | Its password. Empty: generated once and kept | `""` |
| `keycloak.auth.existingSecret` | Name of a Secret with the admin password | `""` |
| `keycloak.auth.passwordSecretKey` | Key of the admin password in the Secret | `admin-password` |
| `keycloak.production` | `true` runs `kc.sh start`, `false` runs `kc.sh start-dev` | `true` |
| `keycloak.httpRelativePath` | Path that Keycloak is served under. formsflow.ai expects `/auth` | `/auth/` |
| `keycloak.proxyHeaders` | Proxy headers that Keycloak trusts: `xforwarded` or `forwarded` | `xforwarded` |
| `keycloak.extraArgs` | Extra arguments for `kc.sh` | `""` |
| `keycloak.cache.enabled` | `true` lets several pods share their caches, through the database | `false` |
| `keycloak.extraEnvVars` | Extra environment variables for the Keycloak container | `JAVA_OPTS_APPEND` |
| `keycloak.extraEnvVarsSecret` | Name of a Secret whose keys become environment variables | `forms-flow-idm` |
| `keycloak.externalDatabase.host` | Database host | `forms-flow-idm-postgresql-pgpool` |
| `keycloak.externalDatabase.port` | Database port | `5432` |
| `keycloak.externalDatabase.user` | Database user | `postgres` |
| `keycloak.externalDatabase.database` | Database name | `postgres` |
| `keycloak.externalDatabase.password` | Database password | `postgres` |
| `keycloak.externalDatabase.existingSecret` | Name of a Secret with the database password | `""` |
| `keycloak.externalDatabase.existingSecretPasswordKey` | Key of the database password in the Secret | `db-password` |
| `keycloak.resources` | Requests and limits of the Keycloak container | `500m`/`2Gi` requested, `700m`/`3Gi` limit |
| `keycloak.podSecurityContext` | Security context of the pod | `{}` |
| `keycloak.containerSecurityContext` | Security context of the Keycloak container | `{}` |
| `keycloak.podAnnotations` | Extra annotations for the pod | `{}` |
| `keycloak.nodeSelector`, `keycloak.tolerations`, `keycloak.affinity` | Pod scheduling | empty |
| `keycloak.service.type` | Type of the Keycloak Service | `ClusterIP` |
| `keycloak.ingress.enabled` | Create an Ingress | `true` |
| `keycloak.ingress.hostname` | **Required.** Public host name of Keycloak | |
| `keycloak.ingress.ingressClassName` | Ingress class | `""` |
| `keycloak.ingress.annotations` | Ingress annotations | proxy buffer size `300k` |
| `keycloak.ingress.pathType` | Path type of the Ingress rule | `ImplementationSpecific` |
| `keycloak.ingress.tls` | Add a TLS entry for the host name, with the Secret `<hostname>-tls` | `false` |
| `keycloak.ingress.extraTls` | Extra TLS entries | `[{}]` |

### Database parameters

The `postgresql-ha.*` values are passed to the Bitnami
[postgresql-ha chart](https://github.com/bitnami/charts/tree/main/bitnami/postgresql-ha). `values.yaml` lists the
ones this chart sets. To use your own database, set `postgresql-ha.enabled=false` and the
`keycloak.externalDatabase.*` values.

## Upgrading from a version that used the Bitnami Keycloak chart

Earlier versions of this chart ran Keycloak through the Bitnami Keycloak chart and its image. This version has its
own templates and runs the official image.

**The upgrade is in place.** The StatefulSet, Services, Ingress, ConfigMap and Secrets keep their names, so
`helm upgrade` changes them where they are. Keycloak's data is in PostgreSQL and is not touched; Keycloak upgrades
its database schema at the first start. The generated admin password is kept.

**Check your values.** The chart reads only the values in the table above. Other `keycloak.*` values that the
Bitnami chart accepted are ignored without a message. In particular:

| Earlier value | Now |
|---|---|
| `keycloak.image.*` pointing at `bitnamilegacy/keycloak` | Remove it, or point it at an official Keycloak image |
| `keycloak.initContainers` | Replaced by `keycloak.customizations.image.*` |
| `keycloak.extraVolumes`, `keycloak.extraVolumeMounts` | Not read. The realm, themes and extensions are mounted by the chart |
| `keycloak.proxy`, `keycloak.tls.*` | Not read. Keycloak serves HTTP behind the Ingress and trusts `keycloak.proxyHeaders` |
| `keycloak.extraEnvVars` with `KEYCLOAK_*` variables of the Bitnami image | Use Keycloak's own `KC_*` variables |
| `keycloak.ingress.pathtype` | `keycloak.ingress.pathType` |

The NetworkPolicy, PodDisruptionBudget and self-signed certificate Secret of the Bitnami chart are removed by the
upgrade.

**The existing realm is not changed by the upgrade.** It keeps the published `forms-flow-bpm` secret and the old
permissions until you migrate it. Do this in one maintenance window:

1. Upgrade the forms-flow-ai chart. It creates the Secret `forms-flow-ai-keycloak-clients` with new secrets.
2. Upgrade this chart.
3. Write the new secrets to a file, and let `secure_realm.py` put them into Keycloak and harden the realm:

   ```console
   kubectl -n NAMESPACE get secret forms-flow-ai-keycloak-clients \
     -o go-template='{{range $k, $v := .data}}{{$k}}={{$v | base64decode}}{{"\n"}}{{end}}' > clients.env
   uv run secure_realm.py create-clients --env-file clients.env --apply
   uv run secure_realm.py rotate-secret  --env-file clients.env --apply
   uv run secure_realm.py fix --web-url ... --bpm-url ... --apply
   uv run secure_realm.py verify --web-url ...
   ```

   The tool is in the formsflow.ai repository, with the full runbook: `forms-flow-idm/migration/SECURE_REALM.md`.
4. Upgrade the other formsflow.ai charts, so the services start with the new secrets.
5. Delete `clients.env`.

## Uninstalling

`helm uninstall forms-flow-idm` removes Keycloak. The PostgreSQL volumes stay, as Kubernetes keeps the volume
claims of a StatefulSet. If you install again on those volumes, Keycloak finds its realm and does not import the
realm file again: the client secrets in the realm are then the ones from the first installation.
