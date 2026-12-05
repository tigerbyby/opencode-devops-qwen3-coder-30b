# Инфраструктура SourceGames (Home Lab)

## 1. Домашний кластер K3s
- **Kubeconfig**: `{{KUBECONFIG_PATH}}` (context: `default`, API: `https://{{K8S_API_IP}}:6443`).
- **Node / Ingress LB IP**: `{{K8S_API_IP}}`.
- **Ingress Controller**: Traefik (entrypoints: `web` 80, `websecure` 443).
- **TLS / Cert-Manager**: `letsencrypt-prod` (для prod `<project>.{{BASE_DOMAIN}}`) и `letsencrypt-staging` (для dev `dev-<project>.{{BASE_DOMAIN}}`).
- **StorageClass**: `local-path` (`rancher.io/local-path`) — единственный доступный класс хранения для PVC.
- **Окружения**:
  - Dev: namespace `<project>-dev`, URL `https://dev-<project>.{{BASE_DOMAIN}}`.
  - Prod: namespace `<project>-prod`, URL `https://<project>.{{BASE_DOMAIN}}` (деплой только по прямой команде пользователя через тег `vX.Y.Z`).

## 2. Docker Registry
- **Host**: `{{REGISTRY_HOST}}` (внутри кластера: namespace `registry`, service `registry:5000`).
- **Авторизация**: сервисный пользователь `ci-kaniko` (пароль хранится в `~/.local/registry-ci-kaniko.password`, в GitLab CI передаётся через групповые переменные `REGISTRY_CI_USER` и `REGISTRY_CI_PASSWORD`).

## 3. Домашний GitLab (`{{GITLAB_HOST}}`)
- **Web / API URL**: `https://{{GITLAB_HOST}}`
- **SSH Remote**: `ssh://git@{{GITLAB_HOST}}:{{GITLAB_SSH_PORT}}/{{GITLAB_GROUP}}/<project>.git`
- **Основная группа**: `{{GITLAB_GROUP}}` (`{{GITLAB_HOST}}/groups/{{GITLAB_GROUP}}`).
- **API-токен**: файл `{{GITLAB_TOKEN_PATH}}` (права `0600`, роль Owner в группе `{{GITLAB_GROUP}}`). Использовать только его; в stdout содержимое файла не выводить.
- **GitLab Runner**: групповой runner `{{GITLAB_GROUP}}` (ID `3`, namespace `gitlab-runner`, executor `kubernetes`), принимает только задачи с тегом `k8s` (`run_untagged: false`).

## 4. Flux CD (GitOps)
- **Namespace**: `flux-system` (установлены `source`, `kustomize`, `helm`, `notification`, `image-reflector`, `image-automation`).
- **CLI**: `~/.local/bin/flux`.
- **Секреты в `flux-system`**: `gitlab-deploy-key` (доступ к репозиториям `{{GITLAB_GROUP}}`) и `regcred` (доступ к `{{REGISTRY_HOST}}` для `ImageRepository`).

## 5. GPU-сервер (Ollama + ComfyUI)
- **Хост**: `{{GPU_HOST}}` (локальная сеть).
- **Сервисы**: Ollama (`http://{{GPU_HOST}}:{{OLLAMA_PORT}}`) и ComfyUI (`http://{{GPU_HOST}}:{{COMFYUI_PORT}}`) разделяют общую видеопамять.
- **RAG (ChromaDB)**: БД хранится в `<project>/.chroma`, коллекция `knowledge`, модель эмбеддингов `{{MODEL_PRIMARY}}` на сервере Ollama.

