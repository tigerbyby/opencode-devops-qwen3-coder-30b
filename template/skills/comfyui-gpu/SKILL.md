---
name: comfyui-gpu
description: Safe image generation via ComfyUI with shared GPU memory with Ollama on the GPU server.
---

- ComfyUI (port `{{COMFYUI_PORT}}`) and Ollama (port `{{OLLAMA_PORT}}`) run on one GPU of the remote server `{{GPU_HOST}}`. Do NOT run local `nvidia-smi` or `ollama ps`.
- NEVER use `pkill` or `systemctl restart ollama`.
- **VRAM release before generation:**
  Before sending a workflow to ComfyUI, check the free memory via `http://{{GPU_HOST}}:{{COMFYUI_PORT}}/system_stats` (`devices[0].vram_free`). If less than 8 GB is free (`8589934592` bytes), release idle Ollama models via API (`keep_alive: 0`):
  ```bash
  GPU_HOST="{{GPU_HOST}}"
  for m in $(curl -s "http://${GPU_HOST}:{{OLLAMA_PORT}}/api/ps" | jq -r '.models[].name'); do
    curl -s "http://${GPU_HOST}:{{OLLAMA_PORT}}/api/generate" -d "{\"model\": \"${m}\", \"keep_alive\": 0}" > /dev/null
  done
  sleep 2
  ```
- If after unloading the models `vram_free` is still insufficient for the checkpoint — return `BLOCKED`.
