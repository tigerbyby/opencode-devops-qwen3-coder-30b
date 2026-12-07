# OpenCode DevOps Harness for Qwen3-Coder 30B

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE) [![Ollama](https://img.shields.io/badge/Ollama-Qwen3--Coder%2030B-blue)](https://ollama.com) [![OpenCode](https://img.shields.io/badge/OpenCode-Multi--Agent-green)](https://opencode.ai) [![GitOps](https://img.shields.io/badge/GitOps-K3s%20%2B%20FluxCD-orange)](https://fluxcd.io)


Multi-agent configuration for [OpenCode](https://opencode.ai) based on local models **Qwen3-Coder 30B** (Ollama) for the full development cycle: code -> GitLab CI (Kaniko) -> Kubernetes (K3s + FluxCD) + GPU generation (ComfyUI / Blender).

## Agents and Models
- **`@orchestrator`** (`qwen3-coder:30b-32k`) — planning (`PLAN.md`), step-by-step delegation and the `Push -> CI -> Fix` cycle.
- **`@coder`** (`qwen3-coder:30b-32k`) — development, build and tests strictly in the project's Docker image, `git commit` / `push`.
- **`@tester`** (`qwen3-coder:30b-32k`) — read-only check of the GitLab API (`/pipelines`, `/trace`) and HTTP availability.
- **`@reviewer`** (`qwen3.8:27b-64k`) — cross-model critic (read-only) for architectural review.
- **`@kubernetes`** (`qwen3-coder:30b-16k`) — GitOps deployment and K3s / FluxCD diagnostics.
- **`@expert`** (`qwen3-coder:30b-32k`) — documentation search (SearXNG) and package version checks (PyPI JSON API).
- **`@comfyui` / `@blender`** (`qwen3-coder:30b-16k`) — generation of 2D images (with auto-upload of VRAM to Ollama) and 3D models.

## Installation
1. Download base models on the GPU server: `ollama pull qwen3-coder:30b && ollama pull qwen3.8:27b-64k`
2. Run the interactive installer (creates `.env`, makes a backup and deploys configs to `~/.config/opencode`):
   - **Linux / macOS:** `./install.sh` (repeat without questions: `./install.sh --non-interactive`)
   - **Windows:** `.\install.ps1` (repeat: `.\install.ps1 -NonInteractive`)
3. Create context profiles in Ollama: `ollama create qwen3-coder:30b-32k -f ~/.config/opencode/ollama/Modelfile.32k` (similarly for `16k`).
