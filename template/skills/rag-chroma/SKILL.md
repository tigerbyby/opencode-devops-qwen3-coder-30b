---
name: rag-chroma
description: Indexing and point search over the project ChromaDB base.
---

# Working with ChromaDB

1. RAG is navigation, not an absolute source of truth; first make an exact `rag_query_knowledge` request (top_k=3, specific question, project_dir).
2. Indexing is managed by the orchestrator (`rag_ingest_project`); coders and testers read, do not index.
3. Do not index secrets, kubeconfig, `.env`, credential files.
4. The collection is `knowledge`, the embedding is `qwen3-coder` via Ollama.
