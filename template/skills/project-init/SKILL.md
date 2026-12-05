---
name: project-init
description: New project initialization, plan, and readiness criteria.
---

# Project Initialization

1. Choose the project directory in `{{PROJECTS_DIR}}/<name>`. If it needs to be created, delegate to the coder only the creation of the directory/scaffold, not `PLAN.md`.
2. Before creating the plan, check that the current Location/working directory of OpenCode is the root of this project. If the session is in a parent directory or in another project, ask the user to switch it; do not write `PLAN.md` to an absolute external path.
3. The orchestrator himself creates `PLAN.md` via a relative path in the root of the current project: goal, stages with atomic tasks, stack/constraints and readiness criteria. Do not delegate the creation or update of `PLAN.md` to the coder. In the atomic plan items use checkboxes `- [ ]` / `- [x]`; the task text does not change when marking.
4. Code Mode `execute` — an isolated JS-runtime, not a file system: do not use `require("fs")`, `require("path")`, `import("fs")` or `fs.*`. Create `PLAN.md` with the native file tool; delegate directories and other files to the coder.
5. Determine the real check commands for the project stack. Do not create a fake `run_check.sh` that always returns success.
6. After the plan and source code appear, index the project root with the direct MCP tool `rag_ingest_project`; check the index with a point query `rag_query_knowledge`. Do not index secrets, kubeconfig, `.env` or credential files.
7. During initialization and publication in GitLab, load `gitlab-workflow` and follow the current GitLab/CI regulation from `knowledge.md`.

## Expert consultation during initialization (only if needed)
- For a standard stack and infrastructure (HTML/React/Node, Nginx, Docker, GitLab CI, K3s/Flux) **do NOT call `@expert`** — use the local templates from `gitlab-workflow` and `k8s-deploy`.
- Call `@expert` (1 time before creating `PLAN.md`) **ONLY if** the user's task contains an unfamiliar library, rare SDK or external API for which the current package version, build configuration or call syntax needs to be clarified.
- Pass a specific technical question to `@expert` (e.g.: *“The current configuration and minimal dependencies for <library> in Node 20”*), not a general request “give advice on the project”.

## Dependency generation rules (anti-hallucination)
1. NEVER write `package.json` manually with package versions from memory.
2. Initialize the project via `npm create vite@latest . -- --template react-ts` (or `npm init -y`), and install dependencies only with the command `npm install <package>` — so `npm` itself will pick compatible versions from the registry and create `package-lock.json`.
3. If a specific UI library was not specified in the user's request, use plain CSS / CSS Modules (without `@mui/material` and heavy UI kits).

## Python project initialization (strict order)
1. **Version sync (`@orchestrator` -> `@expert`):** before generating code, clarify with `@expert` the current base Python Docker image (e.g., `python:3.13-slim`) and compatible libraries of the chosen stack.
2. **Installation and tests in Docker (`@coder`):**
   - Add `.venv/` and `__pycache__/` to `.gitignore` (do not create `.venv` on the host).
   - Use ONLY the same base image `<python_image>` that is specified in `Dockerfile` and `.gitlab-ci.yml`.
   - Run package installation, tests and `requirements.txt` export inside the container:
     ```bash
     docker run --rm -v "$PWD:/app" -w /app <python_image> sh -c "
       pip install --no-cache-dir --trusted-host pypi.org --trusted-host files.pythonhosted.org <packages_list> &&
       pytest &&
       pip freeze > requirements.txt
     "
     ```
   - NEVER write versions `==X.Y.Z` into `requirements.txt` manually from memory and do not run `pip freeze` from the system Python host.
3. **CI and Dockerfile:**
   - Use a single tag `<python_image>` in `Dockerfile` and `.gitlab-ci.yml`.
   - Use `pip install --no-cache-dir --trusted-host pypi.org --trusted-host files.pythonhosted.org -r requirements.txt`.
