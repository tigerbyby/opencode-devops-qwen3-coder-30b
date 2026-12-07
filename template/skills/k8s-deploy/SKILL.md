---
name: k8s-deploy
description: "GitOps deployment rules in K3s dev/prod: namespace, build, deployment via Git+CI, rollout, checks."
---

- Git is the source of truth; deployment only via Git+pipeline (kaniko) → Flux.
- dev: merge to `dev` → Flux GitRepository(dev) → overlays/dev.
- prod: release MR to `master` → tag `vX.Y.Z` → build → Flux reconcile (semver).
- Agents: read-only; writing — via Flux reconcile.

## Commands
- Read: `kubectl --kubeconfig ... --context {{K8S_CONTEXT}} -n <ns>-dev get ...`; `flux get ... -n flux-system`.
- reconcile (coder): `flux reconcile source git <project>-dev -n flux-system`; `flux reconcile kustomization <project>-dev --with-source -n flux-system`.

## Full dev deployment
1. feature → push → MR to `dev`; green pipeline + PASS of the tester; merge.
2. wait for the `dev` pipeline success → image `v0.1.<iid>`.
3. `flux reconcile source git` + `reconcile kustomization --with-source`.
4. rollout status; URL → 200.
5. In `dev` the `letsencrypt-staging` is used (an untrusted CA for local `curl`), therefore perform the HTTPS check in `dev` with the `-k` flag: `curl -k -I -s -o /dev/null -w "%{http_code}" https://dev-<project>.{{BASE_DOMAIN}}` (expected `200`, and in `kubectl get certificate -n <project>-dev` — `Ready=True`).

## Templates
The main instructions are here; all manifest templates and helm-chart are in the same directory:
- `deployment.yaml`, `service.yaml`, `ingress.yaml`, `kustomization.yaml` — basic (base).
- `overlays-dev-kustomization.yaml`, `overlays-dev-namespace.yaml` — dev overlay.
- `overlays-prod-kustomization.yaml`, `overlays-prod-namespace.yaml` — prod overlay.
- `flux-dev.yaml`, `flux-prod.yaml` — Flux CD.
- `kube-k3s-local-config` — kubeconfig of the home K3s.

## Cluster constants
- Kubeconfig: `{{KUBECONFIG_PATH}}`
- Context: `default`
- Shortening below: `K="kubectl --kubeconfig {{KUBECONFIG_PATH}} --context {{K8S_CONTEXT}}"` and `F="flux --kubeconfig {{KUBECONFIG_PATH}} --context {{K8S_CONTEXT}}"`

## Commands of diagnostics and reconcile (`@kubernetes`)
- Status of sources and kustomization:
  `$F get sources git -n flux-system && $F get kustomizations -n flux-system`
- Forced reconcile (dev):
  `$F reconcile source git <project>-dev -n flux-system && $F reconcile kustomization <project>-dev --with-source -n flux-system`
- Forced reconcile (prod):
  `$F reconcile source git <project>-prod -n flux-system && $F reconcile kustomization <project>-prod --with-source -n flux-system`
- Check of pods, events and rollout:
  `$K -n <project>-dev get pods,events && $K -n <project>-dev rollout status deployment/<app> --timeout=120s`

## Kustomize validation before push (`@coder` / `@tester`)
Before committing changes to `k8s/` you must check the rendering of manifests locally:
- `kubectl kustomize k8s/overlays/dev > /dev/null`
- `kubectl kustomize k8s/overlays/prod > /dev/null`

## Image auto-update (Image Automation)
- Template: `flux-image-automation.yaml` (`ImageRepository`, `ImagePolicy`, `ImageUpdateAutomation`).
- In `k8s/overlays/dev/kustomization.yaml` next to `newTag:` a marker is mandatory:
  `newTag: v0.1.0 # {"$imagepolicy": "flux-system:<project>-dev:tag"}`
- Force tag update after CI build (`@kubernetes`):
  `$F reconcile image repository <project> -n flux-system && $F reconcile image update <project>-dev -n flux-system`

## Mandatory conditions for Flux Image Automation
If `ImageRepository` or `ImageUpdateAutomation` do not update `newTag` in Git, check 2 requirements:
1. **Secret `regcred` in namespace `flux-system`:** `ImageRepository` looks for `regcred` only in its own namespace (`flux-system`).
   - Check: `$K -n flux-system get secret regcred`
2. **Write permissions for `gitlab-deploy-key` in GitLab:** for `ImageUpdateAutomation` to work (push of a `[skip ci]` commit to `dev`) the `gitlab-deploy-key` key in the GitLab repository settings (`Settings -> Repository -> Deploy keys`) must have the **Grant write permissions to this key** option enabled (and the `dev` branch must allow push for Deploy keys).

- **Docker Registry Tag Sorting (`sort -V`):**
  - Registry `/v2/<repo>/tags/list` returns tags in lexical order (NOT semver order, and `CI_PIPELINE_IID` numbers may have gaps — e.g. jumping from `v0.1.25` to `v0.1.48`).
  - NEVER guess `v0.1.<N+1>`! Always get the real latest tag with `| jq -r '.tags[]' | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | sort -V | tail -n 1`.

- **NEVER Leave `newTag:` Empty in `kustomization.yaml`:**
  - Writing `newTag: # {"$imagepolicy": "..."}` with an empty value before `#` makes Kustomize omit the tag, causing Kubernetes to pull `:latest` (`ErrImagePull: latest: not found`)!
  - ALWAYS put a real existing semver tag before the comment: `newTag: v0.1.<latest_iid> # {"$imagepolicy": "flux-system:<project>-dev:tag"}`.
