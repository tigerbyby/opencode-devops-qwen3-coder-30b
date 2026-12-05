---
name: blender-headless
description: 3D в Blender на CPU без Xorg/GPU.
---

- `@blender` — создание/изменение 3D, сцены, экспорт, рендер CPU. По прямому запросу пользователя.
- Запуск: `blender -b --python /tmp/opencode/<script>.py`; экспорт `.glb`/`.fbx`/`.blend`; рендер только по запросу (CPU/CYCLES).
- Файл готов только после фактического экспорта + проверки размера > 0; `BLOCKED`/`NEEDS_*` при проблемах.
- Не интегрирует в приложение; передаёт `@coder` для интеграции.
