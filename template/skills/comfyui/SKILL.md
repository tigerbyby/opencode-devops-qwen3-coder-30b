---
name: comfyui
description: Генерация изображений через ComfyUI.
---

- Адрес сервера GPU: `GPU_HOST="{{GPU_HOST}}"`, порт ComfyUI: `{{COMFYUI_PORT}}`.
- Эндпоинт `/prompt` принимает плоский объект: ключ — ID ноды, значение — объект с `class_type` и `inputs`; связи задаются как `["node_id", output_index]`.
- Список установленных чекпоинтов:
  ```bash
  GPU_HOST="{{GPU_HOST}}"
  curl -s "http://\${GPU_HOST}:{{COMFYUI_PORT}}/object_info/CheckpointLoaderSimple" | jq -r '.CheckpointLoaderSimple.input.required.ckpt_name[0][]'
  ```
- Процесс: загрузи `comfyui-gpu` → проверь VRAM и список чекпоинтов → отправь `POST /prompt` → дождись статуса в `/history/<prompt_id>` → скачай через `/view` → проверь ненулевой размер файла (`test -s <file>`).

