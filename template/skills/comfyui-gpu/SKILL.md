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

- **Note on `--lowvram` VRAM reporting:** ComfyUI on `{{GPU_HOST}}` runs with `--lowvram`, so `vram_free` normally reports `~2.3–3.1 GB` (`2444492800`–`3128164352` bytes) even when Ollama `/api/ps` is empty. Do NOT loop checking `vram_free` once Ollama models are unloaded — proceed directly to generation!
- **Canonical Working ComfyUI Text-to-Image API Workflow (CRITICAL — checkpoints on this server do NOT embed CLIP/VAE, NEVER use `CheckpointLoaderSimple`):**
  - Use `UNETLoader` (`z_image_turbo_bf16.safetensors`) + `CLIPLoader` (`qwen_3_4b.safetensors`, `type: "lumina2"`) + `VAELoader` (`ae.safetensors`) + `EmptySD3LatentImage`:
  ```python
  # POST http://{{GPU_HOST}}:{{COMFYUI_PORT}}/prompt with json={"prompt": workflow}
  workflow = {
      "1": {"class_type": "UNETLoader", "inputs": {"unet_name": "z_image_turbo_bf16.safetensors", "weight_dtype": "default"}},
      "2": {"class_type": "CLIPLoader", "inputs": {"clip_name": "qwen_3_4b.safetensors", "type": "lumina2", "device": "default"}},
      "3": {"class_type": "VAELoader", "inputs": {"vae_name": "ae.safetensors"}},
      "4": {"class_type": "CLIPTextEncode", "inputs": {"text": pos_prompt, "clip": ["2", 0]}},
      "5": {"class_type": "CLIPTextEncode", "inputs": {"text": "", "clip": ["2", 0]}},
      "6": {"class_type": "EmptySD3LatentImage", "inputs": {"width": 1024, "height": 1024, "batch_size": 1}},
      "7": {"class_type": "KSampler", "inputs": {
          "model": ["1", 0], "positive": ["4", 0], "negative": ["5", 0], "latent_image": ["6", 0],
          "seed": seed, "steps": 8, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": 1.0
      }},
      "8": {"class_type": "VAEDecode", "inputs": {"samples": ["7", 0], "vae": ["3", 0]}},
      "9": {"class_type": "SaveImage", "inputs": {"images": ["8", 0], "filename_prefix": "gen"}}
  }
  # Poll GET http://{{GPU_HOST}}:{{COMFYUI_PORT}}/history/{prompt_id} (NOTE: response is keyed by prompt_id!)
  import time, urllib.request, json
  deadline = time.time() + 90
  while time.time() < deadline:
      hist = json.loads(urllib.request.urlopen(f"http://{{GPU_HOST}}:{{COMFYUI_PORT}}/history/{prompt_id}").read())
      if prompt_id in hist and "outputs" in hist[prompt_id]:
          img = hist[prompt_id]["outputs"]["9"]["images"][0]
          break
      time.sleep(2)
  else:
      raise TimeoutError(f"ComfyUI timeout for {prompt_id}")
  # Download GET http://{{GPU_HOST}}:{{COMFYUI_PORT}}/view?filename={img["filename"]}&subfolder={img["subfolder"]}&type={img["type"]}
  ```
