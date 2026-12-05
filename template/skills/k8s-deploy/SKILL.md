---
name: k8s-deploy
description: GitOps-правила деплоя в K3s dev/prod: namespace, сборка, деплой через Git+CI, rollout, проверки.
---

- Git — источник правды; деплой только через Git+pipeline (kaniko) → Flux.
- dev: merge в `dev` → Flux GitRepository(dev) → overlays/dev.
- prod: release MR в `master` → тег `vX.Y.Z` → сборка → Flux reconcile (semver).
- Агенты: только read; запись — через Flux reconcile.

## Команды
- Чтение: `kubectl --kubeconfig ... --context {{K8S_CONTEXT}} -n <ns>-dev get ...`; `flux get ... -n flux-system`.
- reconcile (coder): `flux reconcile source git <project>-dev -n flux-system`; `flux reconcile kustomization <project>-dev --with-source -n flux-system`.

## Полный деплой dev
1. feature → push → MR в `dev`; green pipeline + PASS тестера; merge.
2. ждать pipeline `dev` success → образ `v0.1.<iid>`.
3. `flux reconcile source git` + `reconcile kustomization --with-source`.
4. rollout status; URL → 200.
5. В `dev` используется `letsencrypt-staging` (недоверенный CA для локального `curl`), поэтому проверку HTTPS в `dev` выполняй с флагом `-k`: `curl -k -I -s -o /dev/null -w "%{http_code}" https://dev-<project>.{{BASE_DOMAIN}}` (ожидается `200`, а в `kubectl get certificate -n <project>-dev` — `Ready=True`).

## Шаблоны
Основные инструкции — здесь; все шаблоны манифестов и helm-chart — в этой же директории:
- `deployment.yaml`, `service.yaml`, `ingress.yaml`, `kustomization.yaml` — базовые (base).
- `overlays-dev-kustomization.yaml`, `overlays-dev-namespace.yaml` — dev overlay.
- `overlays-prod-kustomization.yaml`, `overlays-prod-namespace.yaml` — prod overlay.
- `flux-dev.yaml`, `flux-prod.yaml` — Flux CD.
- `kube-k3s-local-config` — kubeconfig домашнего K3s.

## Константы кластера
- Kubeconfig: `{{KUBECONFIG_PATH}}`
- Context: `default`
- Сокращение ниже: `K="kubectl --kubeconfig {{KUBECONFIG_PATH}} --context {{K8S_CONTEXT}}"` и `F="flux --kubeconfig {{KUBECONFIG_PATH}} --context {{K8S_CONTEXT}}"`

## Команды диагностики и reconcile (`@kubernetes`)
- Статус источников и kustomization:
  `$F get sources git -n flux-system && $F get kustomizations -n flux-system`
- Принудительный reconcile (dev):
  `$F reconcile source git <project>-dev -n flux-system && $F reconcile kustomization <project>-dev --with-source -n flux-system`
- Принудительный reconcile (prod):
  `$F reconcile source git <project>-prod -n flux-system && $F reconcile kustomization <project>-prod --with-source -n flux-system`
- Проверка подов, событий и rollout:
  `$K -n <project>-dev get pods,events && $K -n <project>-dev rollout status deployment/<app> --timeout=120s`

## Валидация Kustomize перед пушем (`@coder` / `@tester`)
Перед коммитом изменений в `k8s/` обязательно проверь рендер манифестов локально:
- `kubectl kustomize k8s/overlays/dev > /dev/null`
- `kubectl kustomize k8s/overlays/prod > /dev/null`

## Автообновление образов (Image Automation)
- Шаблон: `flux-image-automation.yaml` (`ImageRepository`, `ImagePolicy`, `ImageUpdateAutomation`).
- В `k8s/overlays/dev/kustomization.yaml` рядом с `newTag:` обязателен маркер:
  `newTag: v0.1.0 # {"$imagepolicy": "flux-system:<project>-dev:tag"}`
- Принудительно обновить тег после сборки CI (`@kubernetes`):
  `$F reconcile image repository <project> -n flux-system && $F reconcile image update <project>-dev -n flux-system`

## Обязательные условия для Flux Image Automation
Если `ImageRepository` или `ImageUpdateAutomation` не обновляют `newTag` в Git, проверь 2 требования:
1. **Секрет `regcred` в namespace `flux-system`:** `ImageRepository` ищет `regcred` только в своём namespace (`flux-system`).
   - Проверка: `$K -n flux-system get secret regcred`
2. **Права на запись у `gitlab-deploy-key` в GitLab:** для работы `ImageUpdateAutomation` (push коммита `[skip ci]` в `dev`) у ключа `gitlab-deploy-key` в настройках репозитория GitLab (`Settings -> Repository -> Deploy keys`) должна быть включена опция **Grant write permissions to this key** (и ветка `dev` должна разрешать push для Deploy keys).

