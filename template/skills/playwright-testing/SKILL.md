---
name: playwright-testing
description: Quick browser smoke checks and E2E testing via Playwright MCP.
---

# Playwright: smoke-check and E2E

1. Before file search, load `rag-chroma`; work in the project root passed to the coder.
2. Find an existing test/e2e script; run one relevant one. Do not create infrastructure.
3. Smoke: the app is available → open it → check the UI → screenshot on error.
4. E2E: happy path + key transitions; on failure — screenshot/trace → `FAIL`.
5. Security: localhost/loopback or test stand; do not open production without permission; do not run real actions.
6. Artifacts: `/tmp/opencode/playwright`; return `PASS`/`FAIL`/`BLOCKED`.
