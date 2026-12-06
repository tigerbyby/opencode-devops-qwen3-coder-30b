---
name: gitlab-workflow
description: GitLab GitOps rules (repositories, branches, MR, CI/CD, Issues, Milestones).
---

- Git is the source of truth; agents do not apply manifests, only via Git+pipeline.
- Branches: `dev`, `master`, releases only via MR; a direct push to protected branches is an error.
- Feature → push → MR to `dev` → merge after green pipeline + PASS of the tester.
- Prod: release MR to `master` → tag `vX.Y.Z` → build → Flux reconcile (semver).
- Flux commits — with `[skip ci]`; the `build` job does not trigger on commits from `flux`.

- **Error handoff rule (to the orchestrator or to `@expert`):**
  Forward ONLY the verbatim strings from the `=== EXACT ERRORS ===` section (e.g.: `npm error code DEPTH_ZERO_SELF_SIGNED_CERT`, the image/tool name and the `test`/`build` stage). NEVER substitute the error text with your own assumptions (e.g., "it might be FluxCD").

## Diagnostics of a failed Pipeline (mandatory before edits)
1. Get the latest pipeline of the project `<project>` (e.g., `<project>`):
   ```bash
   GITLAB_HOST="{{GITLAB_HOST}}"
   TOKEN=$(tr -d '\n' < {{GITLAB_TOKEN_PATH}})
   curl -s -H "PRIVATE-TOKEN: $TOKEN" "https://${GITLAB_HOST}/api/v4/projects/{{GITLAB_GROUP}}%2F<project>/pipelines?per_page=1" | jq -c '.[0] | {id, iid, sha, ref, status}'
   ```
2. Get the jobs of pipeline `<pipeline_id>`:
   ```bash
   GITLAB_HOST="{{GITLAB_HOST}}"
   TOKEN=$(tr -d '\n' < {{GITLAB_TOKEN_PATH}})
   curl -s -H "PRIVATE-TOKEN: $TOKEN" "https://${GITLAB_HOST}/api/v4/projects/{{GITLAB_GROUP}}%2F<project>/pipelines/<pipeline_id>/jobs" | jq -c '[.[] | {id, name, stage, status, failure_reason}]'
   ```
3. Extract the exact error from the log of the failed job `<job_id>`:
   ```bash
   GITLAB_HOST="{{GITLAB_HOST}}"
   TOKEN=$(tr -d '\n' < {{GITLAB_TOKEN_PATH}})
   curl -s -H "PRIVATE-TOKEN: $TOKEN" "https://${GITLAB_HOST}/api/v4/projects/{{GITLAB_GROUP}}%2F<project>/jobs/<job_id>/trace" | grep -iE -C 5 "error|fatal|failed|E404|ERESOLVE|self_signed" | tail -n 50
   ```

## Creating a new project in GitLab (`@coder`) — strictly after the existence check
- NEVER output `{{GITLAB_TOKEN_PATH}}` to stdout.
- **Step 1. Search for an existing project (mandatory before `POST /projects`):**
  Check exact matches and similar names in the `{{GITLAB_GROUP}}` group (e.g., to avoid creating `<project>-project` when there is already a `<project>`):
  ```bash
  GITLAB_HOST="{{GITLAB_HOST}}"
  TOKEN=$(tr -d '\n' < {{GITLAB_TOKEN_PATH}})
  PROJECT="<project>"

  curl -s -H "PRIVATE-TOKEN: $TOKEN" "https://${GITLAB_HOST}/api/v4/groups/{{GITLAB_GROUP}}/projects?search=${PROJECT}" | jq -r '.[] | "\(.id)\t\(.path)\t\(.ssh_url_to_repo)"'
  ```
- **Step 2. Choose an action based on the search result:**
  1. If there is a project with the exact `path` (`<project>`) or an explicit duplicate by meaning (e.g., `<project>-project` / `<project>-app`) — **do NOT create a new project**. Attach the current repository to the existing SSH URL (`ssh://git@{{GITLAB_HOST}}:{{GITLAB_SSH_PORT}}/{{GITLAB_GROUP}}/<found_path>.git`) and push to `dev`.
  2. If there is no suitable project — find out the `namespace_id` of the `{{GITLAB_GROUP}}` group and create the project:
     ```bash
     NS_ID=$(curl -s -H "PRIVATE-TOKEN: $TOKEN" "https://${GITLAB_HOST}/api/v4/namespaces/{{GITLAB_GROUP}}" | jq -r '.id')
     curl -s -X POST "https://${GITLAB_HOST}/api/v4/projects" \
       -H "PRIVATE-TOKEN: $TOKEN" \
       -H "Content-Type: application/json" \
       -d "{\"name\":\"${PROJECT}\",\"path\":\"${PROJECT}\",\"namespace_id\":${NS_ID},\"visibility\":\"private\",\"initialize_with_readme\":false}" | jq -c '{id, path, ssh_url_to_repo}'
     ```
- **Step 3. Attach remote and push:**
  ```bash
  git branch -M dev
  git remote remove origin 2>/dev/null || true
  git remote add origin "ssh://git@{{GITLAB_HOST}}:{{GITLAB_SSH_PORT}}/{{GITLAB_GROUP}}/${PROJECT}.git"
  git push -u origin dev
  ```

## Reference `.gitlab-ci.yml`
- When creating or fixing `.gitlab-ci.yml`, base it on the template `{{USER_HOME}}/.config/opencode/skills/gitlab-workflow/gitlab-ci.template.yml`.
- **FORBIDDEN** to mix `workflow: rules` and the outdated `only:`/`except:` in jobs — use `rules:` only.
- Image tags for Flux `ImagePolicy` compatibility:
  - branch `dev` -> `v0.1.${CI_PIPELINE_IID}`
  - git tag `vX.Y.Z` -> `${CI_COMMIT_TAG}`
- For Kaniko authorization, use strictly `printf '{"auths":{"%s":{"auth":"%s"}}}'` without escaping quotes `\"` inside single quotes.

- **GitLab API Compact Output (Anti-Compaction Rule):**
  - GitLab API returns minified single-line JSON (~20k+ tokens). NEVER pipe `curl` to `grep` directly!
  - ALWAYS filter GitLab API responses with `jq` (e.g., `| jq -r '.[] | "\(.id)\t\(.path)\t\(.ssh_url_to_repo)"'`) or `python3 -c` so stdout stays under 30 lines.

## Enabling `gitlab-deploy-key` on a GitLab Project (`@coder` — mandatory for FluxCD & Image Automation)
- NEVER create manual setup markdown files (`DEPLOY_KEY_SETUP_INSTRUCTIONS.md`, `FINAL_TASK_SUMMARY.md`) — `@coder` MUST enable the deploy key directly via GitLab API using `{{GITLAB_TOKEN_PATH}}`!
- In GitLab, `gitlab-deploy-key` is already registered on the server/other projects in `{{GITLAB_GROUP}}`. Find its `KEY_ID`, enable it on `{{GITLAB_GROUP}}%2F<project>`, and grant write permissions (`can_push: true`):
  ```bash
  GITLAB_HOST="{{GITLAB_HOST}}"
  TOKEN=$(tr -d "\n" < {{GITLAB_TOKEN_PATH}})
  PROJECT="<project>"
  KEY_ID=$(for pid in $(curl -s -H "PRIVATE-TOKEN: $TOKEN" "https://${GITLAB_HOST}/api/v4/groups/{{GITLAB_GROUP}}/projects?per_page=20" | jq -r ".[] | .id"); do curl -s -H "PRIVATE-TOKEN: $TOKEN" "https://${GITLAB_HOST}/api/v4/projects/${pid}/deploy_keys" | jq -r ".[] | .id"; done | head -n 1)
  curl -s -X POST "https://${GITLAB_HOST}/api/v4/projects/{{GITLAB_GROUP}}%2F${PROJECT}/deploy_keys/${KEY_ID}/enable" \
    -H "PRIVATE-TOKEN: $TOKEN" | jq -c '{id, title, can_push}'
  curl -s -X PUT "https://${GITLAB_HOST}/api/v4/projects/{{GITLAB_GROUP}}%2F${PROJECT}/deploy_keys/${KEY_ID}" \
    -H "PRIVATE-TOKEN: $TOKEN" -H "Content-Type: application/json" \
    -d '{"can_push": true}' | jq -c '{id, title, can_push}'
  ```

## Checking `.gitlab-ci.yml` Validity via GitLab CI Lint API
If a pipeline has `status == "failed"` and `0 jobs` (`[]`), check YAML validity immediately:
```bash
curl -s -H "PRIVATE-TOKEN: $TOKEN" "https://{{GITLAB_HOST}}/api/v4/projects/{{GITLAB_GROUP}}%2F<project>/ci/lint" | jq -c '{valid, errors}'
```
