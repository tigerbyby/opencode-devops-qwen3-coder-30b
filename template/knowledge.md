# SourceGames Infrastructure (Home Lab)

## 1. Home K3s Cluster
- **Kubeconfig**: `{{KUBECONFIG_PATH}}` (context: `default`, API: `https://{{K8S_API_IP}}:6443`).
- **Node / Ingress LB IP**: `{{K8S_API_IP}}`.
- **Ingress Controller**: Traefik (entrypoints: `web` 80, `websecure` 443).
- **TLS / Cert-Manager**: `letsencrypt-prod` (for prod `<project>.{{BASE_DOMAIN}}`) and `letsencrypt-staging` (for dev `dev-<project>.{{BASE_DOMAIN}}`).
- **StorageClass**: `local-path` (`rancher.io/local-path`) — the only available storage class for PVC.
- **Environments**:
  - Dev: namespace `<project>-dev`, URL `https://dev-<project>.{{BASE_DOMAIN}}`.
  - Prod: namespace `<project>-prod`, URL `https://<project>.{{BASE_DOMAIN}}` (deployment only via a direct user command using the `vX.Y.Z` tag).

## 2. Docker Registry
- **Host**: `{{REGISTRY_HOST}}` (in the cluster: namespace `registry`, service `registry:5000`).
- **Authorization**: service user `ci-kaniko` (password is stored in `~/.local/registry-ci-kaniko.password`, passed in GitLab CI via group variables `REGISTRY_CI_USER` and `REGISTRY_CI_PASSWORD`).

## 3. Home GitLab (`{{GITLAB_HOST}}`)
- **Web / API URL**: `https://{{GITLAB_HOST}}`
- **SSH Remote**: `ssh://git@{{GITLAB_HOST}}:{{GITLAB_SSH_PORT}}/{{GITLAB_GROUP}}/<project>.git`
- **Main group**: `{{GITLAB_GROUP}}` (`{{GITLAB_HOST}}/groups/{{GITLAB_GROUP}}`).
- **API token**: file `{{GITLAB_TOKEN_PATH}}` (permissions `0600`, Owner role in group `{{GITLAB_GROUP}}`). Use it only; do not output the file contents to stdout.
- **GitLab Runner**: group runner `{{GITLAB_GROUP}}` (ID `3`, namespace `gitlab-runner`, executor `kubernetes`), accepts only jobs with the `k8s` tag (`run_untagged: false`).

## 4. Flux CD (GitOps)
- **Namespace**: `flux-system` (installed: `source`, `kustomize`, `helm`, `notification`, `image-reflector`, `image-automation`).
- **CLI**: `~/.local/bin/flux`.
- **Secrets in `flux-system`**: `gitlab-deploy-key` (access to `{{GITLAB_GROUP}}` repositories) and `regcred` (access to `{{REGISTRY_HOST}}` for `ImageRepository`).

## 5. GPU Server (Ollama + ComfyUI)
- **Host**: `{{GPU_HOST}}` (local network).
- **Services**: Ollama (`http://{{GPU_HOST}}:{{OLLAMA_PORT}}`) and ComfyUI (`http://{{GPU_HOST}}:{{COMFYUI_PORT}}`) share the same GPU memory.
- **RAG (ChromaDB)**: DB is stored in `<project>/.chroma`, collection `knowledge`, embedding model `{{MODEL_PRIMARY}}` on the Ollama server.

