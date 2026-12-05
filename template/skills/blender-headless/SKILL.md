---
name: blender-headless
description: 3D creation in Blender on CPU without Xorg/GPU.
---

- `@blender` — create/modify 3D, scenes, export, render (CPU). On explicit user request.
- Run: `blender -b --python /tmp/opencode/<script>.py`; export `.glb`/`.fbx`/`.blend`; render only on request (CPU/CYCLES).
- The file is ready only after the actual export + size check > 0; `BLOCKED`/`NEEDS_*` on problems.
- Does not integrate into the app; passes `@coder` for integration.
