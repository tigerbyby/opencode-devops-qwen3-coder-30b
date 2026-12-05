# OpenCode DevOps Harness for Qwen3-Coder 30B

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE) [![Ollama](https://img.shields.io/badge/Ollama-Qwen3--Coder%2030B-blue)](https://ollama.com) [![OpenCode](https://img.shields.io/badge/OpenCode-Multi--Agent-green)](https://opencode.ai) [![GitOps](https://img.shields.io/badge/GitOps-K3s%20%2B%20FluxCD-orange)](https://fluxcd.io)


Мультиагентная конфигурация для [OpenCode](https://opencode.ai) на базе локальных моделей **Qwen3-Coder 30B** (Ollama) для полного цикла разработки: код -> GitLab CI (Kaniko) -> Kubernetes (K3s + FluxCD) + GPU-генерация (ComfyUI / Blender).

## Агенты и модели
- **`@orchestrator`** (`qwen3-coder:30b-32k`) — планирование (`PLAN.md`), пошаговое делегирование и цикл `Push -> CI -> Fix`.
- **`@coder`** (`qwen3-coder:30b-32k`) — разработка, сборка и тесты строго в Docker-образе проекта, `git commit` / `push`.
- **`@tester`** (`qwen3-coder:30b-32k`) — read-only проверка GitLab API (`/pipelines`, `/trace`) и HTTP-доступности.
- **`@reviewer`** (`qwen3.8:27b-64k`) — кросс-модельный критик (read-only) для архитектурного ревью.
- **`@kubernetes`** (`qwen3-coder:30b-16k`) — GitOps-деплой и диагностика K3s / FluxCD.
- **`@expert`** (`qwen3-coder:30b-32k`) — поиск документации (SearXNG) и проверка версий пакетов (PyPI JSON API).
- **`@comfyui` / `@blender`** (`qwen3-coder:30b-16k`) — генерация 2D-изображений (с автовыгрузкой Ollama из VRAM) и 3D-моделей.

## Установка
1. Скачайте базовые модели на GPU-сервере: `ollama pull qwen3-coder:30b && ollama pull qwen3.8:27b-64k`
2. Запустите интерактивный установщик (создаст `.env`, бэкап и развернёт конфиги в `~/.config/opencode`):
   - **Linux / macOS:** `./install.sh` (повторно без вопросов: `./install.sh --non-interactive`)
   - **Windows:** `.\install.ps1` (повторно: `.\install.ps1 -NonInteractive`)
3. Создайте профили контекста в Ollama: `ollama create qwen3-coder:30b-32k -f ~/.config/opencode/ollama/Modelfile.32k` (аналогично для `16k`).
