---
name: comfyui-gpu
description: Безопасная генерация через ComfyUI при общей GPU-памяти с Ollama на сервере GPU.
---

- ComfyUI (порт `{{COMFYUI_PORT}}`) и Ollama (порт `{{OLLAMA_PORT}}`) работают на одном GPU удалённого сервера `{{GPU_HOST}}`. НЕ вызывай локальные `nvidia-smi` или `ollama ps`.
- НИКОГДА не используй `pkill` или `systemctl restart ollama`.
- **Освобождение VRAM перед генерацией:**
  Перед отправкой workflow в ComfyUI проверь свободную память через `http://{{GPU_HOST}}:{{COMFYUI_PORT}}/system_stats` (`devices[0].vram_free`). Если свободно меньше 8 ГБ (`8589934592` байт), штатно выгрузи висящие в памяти модели Ollama через API (`keep_alive: 0`):
  ```bash
  GPU_HOST="{{GPU_HOST}}"
  for m in $(curl -s "http://${GPU_HOST}:{{OLLAMA_PORT}}/api/ps" | jq -r '.models[].name'); do
    curl -s "http://${GPU_HOST}:{{OLLAMA_PORT}}/api/generate" -d "{\"model\": \"${m}\", \"keep_alive\": 0}" > /dev/null
  done
  sleep 2
  ```
- Если после выгрузки моделей `vram_free` всё равно не хватает для чекпоинта — верни `BLOCKED`.
