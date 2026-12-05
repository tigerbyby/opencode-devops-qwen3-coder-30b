"""Local MCP server: RAG over ChromaDB knowledge base (grok-landing)."""

import chromadb
from chromadb.utils import embedding_functions as chromadb_ef
import ollama
from mcp.server.fastmcp import FastMCP

DB_PATH = "{{PROJECTS_DIR}}/grok-landing/.chroma"
COLLECTION_NAME = "grok_knowledge"
OLLAMA_HOST = "http://{{GPU_HOST}}:{{OLLAMA_PORT}}"
EMBEDDING_MODEL = "{{MODEL_PRIMARY}}"


mcp = FastMCP(name="grok-rag")


def get_collection():
    ef = chromadb_ef.OllamaEmbeddingFunction(url=OLLAMA_HOST, model_name=EMBEDDING_MODEL)
    client = chromadb.PersistentClient(path=DB_PATH)
    return client.get_or_create_collection(name=COLLECTION_NAME, embedding_function=ef)


def search_knowledge(query: str, top_k: int = 5) -> str:
    col = get_collection()
    c = ollama.Client(host=OLLAMA_HOST)
    emb = c.embeddings(model=EMBEDDING_MODEL, prompt=query)
    res = col.query(query_embeddings=[emb.embedding], n_results=top_k)
    ids = res["ids"][0] or []
    docs = res["documents"][0] or []
    metas = res["metadatas"][0] or []
    dists = res["distances"][0] or []
    parts = []
    for i, doc_id in enumerate(ids):
        src = "unknown"
        if metas and metas[i]:
            src = metas[i].get("source") or "unknown"
        text = (docs[i] or "")[:2000]
        parts.append(f"Source: {src}\nDistance: {dists[i]:.4f}\n{text}")
    return "\n\n---\n\n".join(parts) if parts else "No relevant knowledge found."


@mcp.tool()
def query_knowledge(query: str, top_k: int = 5) -> str:
    """Semantic search over the local RAG knowledge base (ChromaDB + Ollama embeddings). Use this tool when you need context from project documentation, plans or code before acting."""
    return search_knowledge(query, top_k)


if __name__ == "__main__":
    mcp.run()
