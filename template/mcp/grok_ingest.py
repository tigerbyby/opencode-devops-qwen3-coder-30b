"""Ingest project files into ChromaDB RAG knowledge base for grok-landing."""

import chromadb
from chromadb.utils import embedding_functions as chromadb_ef

DB_PATH = "{{PROJECTS_DIR}}/grok-landing/.chroma"
COLLECTION_NAME = "grok_knowledge"
OLLAMA_HOST = "http://{{GPU_HOST}}:{{OLLAMA_PORT}}"
EMBEDDING_MODEL = "{{MODEL_PRIMARY}}"

FILES = [
    "{{PROJECTS_DIR}}/grok-landing/PLAN.md",
    "{{PROJECTS_DIR}}/grok-landing/backend/app/main.py",
    "{{PROJECTS_DIR}}/grok-landing/backend/app/__init__.py",
    "{{PROJECTS_DIR}}/grok-landing/frontend/src/App.tsx",
    "{{PROJECTS_DIR}}/grok-landing/frontend/src/main.tsx",
    "{{PROJECTS_DIR}}/grok-landing/docker-compose.yml",
    "{{PROJECTS_DIR}}/grok-landing/k8s/backend.yaml",
    "{{PROJECTS_DIR}}/grok-landing/k8s/frontend.yaml",
]


def main() -> None:
    ef = chromadb_ef.OllamaEmbeddingFunction(url=OLLAMA_HOST, model_name=EMBEDDING_MODEL)
    client = chromadb.PersistentClient(path=DB_PATH)
    client.delete_collection(name=COLLECTION_NAME)
    col = client.get_or_create_collection(name=COLLECTION_NAME, embedding_function=ef)
    documents, metadatas, ids = [], [], []
    for f in FILES:
        with open(f, encoding="utf-8") as fh:
            text = fh.read()
        if not text.strip():
            continue
        documents.append(text)
        metadatas.append({"source": f})
        ids.append("doc_" + f.replace("/", "_").replace(".", "_"))

    if documents:
        col.add(documents=documents, metadatas=metadatas, ids=ids)
    print("INGESTED", len(documents))


if __name__ == "__main__":
    main()
