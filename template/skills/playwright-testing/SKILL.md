---
name: playwright-testing
description: Быстрые browser smoke-проверки и E2E-тестирование через Playwright MCP.
---

# Playwright: smoke-check и E2E

1. До поиска по файлам загрузи `rag-chroma`; работай в корне проекта, переданном кодером.
2. Найди существующий test/e2e script; запусти один релевантный. Не создавай инфраструктуру.
3. Smoke: приложение доступно → открыть → проверить UI → screenshot при ошибке.
4. E2E: happy path + ключевые переходы; при падении — screenshot/trace → `FAIL`.
5. Безопасность: localhost/loopback или тестовый стенд; не открывать production без разрешения; не отправлять реальные действия.
6. Артефакты: `/tmp/opencode/playwright`; возврат `PASS`/`FAIL`/`BLOCKED`.
