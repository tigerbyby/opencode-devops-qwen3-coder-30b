---
name: gitlab-workflow
description: GitOps-правила GitLab (репозитории, ветки, MR, CI/CD, Issues, Milestones).
---

- Git — источник правды; агенты не применяют манифесты, только через Git+pipeline.
- Ветки: `dev`, `master`, релизные — только через MR; прямой push в защищённые ветки — ошибка.
- Feature → push → MR в `dev` → merge после green pipeline + PASS тестера.
- Prod: release MR в `master` → тег `vX.Y.Z` → сборка → Flux reconcile (semver).
- Flux-коммиты — с `[skip ci]`; job `build` не срабатывает на коммиты от `flux`.

- **Правило передачи ошибки дальше (в отчёт оркестратору или в `@expert`):**
  Передавай ТОЛЬКО дословные строки из секции `=== EXACT ERRORS ===` (например: `npm error code DEPTH_ZERO_SELF_SIGNED_CERT`, название образа/инструмента и стадию `test`/`build`). НИКОГДА не подменяй текст ошибки своими предположениями (вроде «возможно дело во FluxCD»).

## Диагностика упавшего Pipeline (обязательно перед правками)
1. Получить последний pipeline проекта `<project>` (например, `<project>`):
   ```bash
   GITLAB_HOST="{{GITLAB_HOST}}"
   TOKEN=$(tr -d '\n' < {{GITLAB_TOKEN_PATH}})
   curl -s -H "PRIVATE-TOKEN: $TOKEN" "https://{GITLAB_HOST}/api/v4/projects/{{GITLAB_GROUP}}%2F<project>/pipelines?per_page=1"
   ```
2. Получить jobs пайплайна `<pipeline_id>`:
   ```bash
   GITLAB_HOST="{{GITLAB_HOST}}"
   TOKEN=$(tr -d '\n' < {{GITLAB_TOKEN_PATH}})
   curl -s -H "PRIVATE-TOKEN: $TOKEN" "https://{GITLAB_HOST}/api/v4/projects/{{GITLAB_GROUP}}%2F<project>/pipelines/<pipeline_id>/jobs"
   ```
3. Извлечь точную ошибку из лога упавшего job `<job_id>`:
   ```bash
   GITLAB_HOST="{{GITLAB_HOST}}"
   TOKEN=$(tr -d '\n' < {{GITLAB_TOKEN_PATH}})
   curl -s -H "PRIVATE-TOKEN: $TOKEN" "https://{GITLAB_HOST}/api/v4/projects/{{GITLAB_GROUP}}%2F<project>/jobs/<job_id>/trace" | grep -iE -C 5 "error|fatal|failed|E404|ERESOLVE|self_signed" | tail -n 50
   ```

## Создание нового проекта в GitLab (`@coder`) — строго после проверки на существование
- НИКОГДА не выводи `{{GITLAB_TOKEN_PATH}}` в stdout.
- **Шаг 1. Поиск существующего проекта (обязательно перед `POST /projects`):**
  Проверь точное совпадение и похожие имена в группе `{{GITLAB_GROUP}}` (например, чтобы не создать `<project>-project`, когда уже есть `<project>`):
  ```bash
  GITLAB_HOST="{{GITLAB_HOST}}"
  TOKEN=$(tr -d '\n' < {{GITLAB_TOKEN_PATH}})
  PROJECT="<project>"

  curl -s -H "PRIVATE-TOKEN: \$TOKEN" "https://\({GITLAB_HOST}/api/v4/groups/{{GITLAB_GROUP}}/projects?search=\){PROJECT}" | jq -r '.[] | "\(.id)\t\(.path)\t\(.ssh_url_to_repo)"'
  ```
- **Шаг 2. Выбор действия по результату поиска:**
  1. Если в списке есть проект с точным `path` (`<project>`) или явный дубль по смыслу (например, `<project>-project` / `<project>-app`) — **НЕ создавай новый проект**. Привяжи текущий репозиторий к существующему SSH URL (`ssh://git@{{GITLAB_HOST}}:{{GITLAB_SSH_PORT}}/{{GITLAB_GROUP}}/<найденный_path>.git`) и запушь в `dev`.
  2. Если подходящего проекта нет — узнай `namespace_id` группы `{{GITLAB_GROUP}}` и создай проект:
     ```bash
     NS_ID=\$(curl -s -H "PRIVATE-TOKEN: $TOKEN" "https://{GITLAB_HOST}/api/v4/namespaces/{{GITLAB_GROUP}}" | jq -r '.id')
     curl -s -X POST "https://\${GITLAB_HOST}/api/v4/projects" \
       -H "PRIVATE-TOKEN: \$TOKEN" \
       -H "Content-Type: application/json" \
       -d "{\"name\":\"\${PROJECT}\",\"path\":\"\({PROJECT}\",\"namespace_id\":\){NS_ID},\"visibility\":\"private\",\"initialize_with_readme\":false}"
     ```
- **Шаг 3. Привязка remote и push:**
  ```bash
  git branch -M dev
  git remote remove origin 2>/dev/null || true
  git remote add origin "ssh://git@{{GITLAB_HOST}}:{{GITLAB_SSH_PORT}}/{{GITLAB_GROUP}}/\${PROJECT}.git"
  git push -u origin dev
  ```


## Эталонный `.gitlab-ci.yml`
- При создании или починке `.gitlab-ci.yml` бери за основу шаблон `{{USER_HOME}}/.config/opencode/skills/gitlab-workflow/gitlab-ci.template.yml`.
- **Запрещено** смешивать `workflow: rules` и устаревший `only:`/`except:` в джобах — используй только `rules:`.
- Теги образов для совместимости с Flux `ImagePolicy`:
  - ветка `dev` -> `v0.1.${CI_PIPELINE_IID}`
  - git-тег `vX.Y.Z` -> `${CI_COMMIT_TAG}`
- Для авторизации Kaniko используй строго `printf '{"auths":{"%s":{"auth":"%s"}}}'` без экранирования кавычек `\"` внутри одинарных кавычек.

