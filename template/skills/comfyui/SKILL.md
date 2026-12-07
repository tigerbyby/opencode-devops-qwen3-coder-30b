---
name: comfyui
description: Image generation via ComfyUI.
---

- GPU server address: `GPU_HOST="{{GPU_HOST}}"`, ComfyUI port: `{{COMFYUI_PORT}}`.
- **CRITICAL:** Checkpoints on this server do NOT contain CLIP or VAE (`CheckpointLoaderSimple` fails with `clip input is invalid: None`). NEVER query `CheckpointLoaderSimple`.
- Always use the canonical `UNETLoader` (`z_image_turbo_bf16.safetensors`) + `CLIPLoader` (`qwen_3_4b.safetensors`, `type: "lumina2"`) + `VAELoader` (`ae.safetensors`) workflow from `comfyui-gpu`.
- Process: load `comfyui-gpu` → unload Ollama models if `vram_free < 8 GB` (do not loop if `--lowvram` reports `~2.3–3.1 GB`) → run ONE Python script that posts `{"prompt": workflow}` to `http://${GPU_HOST}:{{COMFYUI_PORT}}/prompt`, polls `/history/<prompt_id>`, downloads via `/view`, and verifies `test -s <file>`.
