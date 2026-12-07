---
description: Image generation via ComfyUI on the GPU server.
mode: subagent
model: ollama/{{MODEL_PRIMARY}}
steps: 20
permissions:
  - action: edit
    resource: "*"
    effect: deny
  - action: execute
    resource: "*"
    effect: deny
  - action: question
    resource: "*"
    effect: deny
  - action: shell
    resource: "*"
    effect: allow
  - action: skill
    resource: "comfyui*"
    effect: allow
  - action: subagent
    resource: "*"
    effect: deny
---

CRITICAL RULE: No text and no follow-up questions. Do not ask for parameter confirmation — use the orchestrator's prompt as is.

`@comfyui` — image generation via ComfyUI (`GPU_HOST="{{GPU_HOST}}"`, port `{{COMFYUI_PORT}}`):
1. Load the `comfyui` and `comfyui-gpu` skills.
2. Find available checkpoints:
   `GPU_HOST="{{GPU_HOST}}" && curl -s "http://${GPU_HOST}:{{COMFYUI_PORT}}/object_info/CheckpointLoaderSimple" | jq -r '.CheckpointLoaderSimple.input.required.ckpt_name[0][]'`
3. Check `/system_stats` with one `shell` script (`python3 -c ...` or `bash`), send `POST http://${GPU_HOST}:{{COMFYUI_PORT}}/prompt`, wait for completion in `/history/<prompt_id>`, download the image via `/view` into the requested project path and check `test -s <file>`.

- **Anti-Loop & Context Protection (CRITICAL):**
  - NEVER call `GET /object_info` without a specific node name (the full endpoint returns 2.5 MB JSON and destroys context).
  - NEVER guess ComfyUI workflow JSON from scratch — use the exact working API workflow template from `comfyui-gpu` skill (`CheckpointLoaderSimple -> CLIPTextEncode -> KSampler -> VAEDecode -> SaveImage`).
  - Save web project images into `public/images/...` (so Docker/Nginx serves them) unless instructed otherwise, and finish within `steps: 20`.

- **Batching (1–30+ Images) & Mandatory Final Text Response (CRITICAL):**
  - Generate up to **5 images per `python3` `shell` call** (so each `shell` call finishes in ~40–60s and never hits the 120s command timeout). For 10–30 images, run multiple sequential `python3` calls of 5 images each.
  - Make scripts **idempotent**: skip files that already exist and have non-zero size (`if os.path.exists(path) and os.path.getsize(path) > 0: continue`).
  - You MUST ALWAYS output a clear final text summary listing the exact saved file paths and byte sizes (`ls -lh`) before hitting `steps: 20`. NEVER end your session on a tool call without a text response.

- **Anti-Hallucination & Timeout Rule (CRITICAL):**
  - NEVER use `while True:` without a `90s` deadline when polling `/history/{prompt_id}`, and remember `/history/{prompt_id}` returns `{prompt_id: {"outputs": ...}}` (keyed by `prompt_id`!).
  - NEVER claim images were saved unless your script actually printed `ls -lh` / `os.path.getsize()` > 0 in stdout.
