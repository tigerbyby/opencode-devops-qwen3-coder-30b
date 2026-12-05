---
name: comfyui
description: Image generation via ComfyUI.
---

- GPU server address: `GPU_HOST="{{GPU_HOST}}"`, ComfyUI port: `{{COMFYUI_PORT}}`.
- The `/prompt` endpoint accepts a flat object: the key is the node ID, the value is an object with `class_type` and `inputs`; connections are set as `["node_id", output_index]`.
- List of installed checkpoints:
  ```bash
  GPU_HOST="{{GPU_HOST}}"
  curl -s "http://${GPU_HOST}:{{COMFYUI_PORT}}/object_info/CheckpointLoaderSimple" | jq -r '.CheckpointLoaderSimple.input.required.ckpt_name[0][]'
  ```
- Process: load `comfyui-gpu` → check VRAM and the list of checkpoints → send `POST /prompt` → wait for the status in `/history/<prompt_id>` → download via `/view` → check the file size is non-zero (`test -s <file>`).

