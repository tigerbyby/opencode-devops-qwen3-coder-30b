---
name: smoke-check
description: Run a one-time task check in memory without creating files on disk.
---

# Smoke-Check Protocol

1. Work only in the provided project and check one criterion.
2. Use the check already declared by the project first; a one-time code via `-c` — if safe and allowed.
3. Do not install packages, do not change files/DB; without permission — `BLOCKED`.
4. Return: `PASS` (exit 0), `FAIL` (needed strings), `BLOCKED`.
