---
name: rag-chroma
description: Индексация и точечный поиск по проектной базе ChromaDB.
---

# Работа с ChromaDB

1. RAG — навигация, не источник истины; сначала точный запрос `rag_query_knowledge` (top_k=3, конкретный вопрос, project_dir).
2. Индексацией управляет оркестратор (`rag_ingest_project`); кодер и тестер читают, не индексируют.
3. Не индексируй секреты, kubeconfig, `.env`, credential-файлы.
4. Коллекция — `knowledge`, embedding — `qwen3-coder` через Ollama.
