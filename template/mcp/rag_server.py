"""Local MCP server for project-scoped ChromaDB search and indexing."""

import os
import re
import chromadb
from chromadb.utils import embedding_functions as chromadb_ef
import ollama
from mcp.server.fastmcp import FastMCP

OLLAMA_HOST = "http://{{GPU_HOST}}:{{OLLAMA_PORT}}"
EMBEDDING_MODEL = "{{MODEL_PRIMARY}}"
COLLECTION_NAME = "knowledge"
CHUNK_SIZE = 1200
MAX_FILE_BYTES = 1_000_000
MAX_TOP_K = 20
ALLOWED_EXT = {
    ".md", ".py", ".tsx", ".ts", ".js", ".jsx", ".yaml", ".yml", ".json",
    ".txt", ".toml", ".sh", ".sql", ".html", ".css", ".go", ".rs",
}
SKIP_DIRS = {
    "node_modules", ".git", ".chroma", ".venv", "venv", "__pycache__",
    "build", "dist", ".next", "coverage", ".opencode", "secrets",
    "credentials", ".secrets", ".credentials", ".ssh", ".kube",
}
SKIP_NAMES = {
    ".env", "kubeconfig", "id_rsa", "id_ed25519", "credentials.json",
    "service.json", "my-personal.txt", ".dockerconfigjson",
}
PRIVATE_KEY_MARKER = re.compile(r"-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----")
SECRET_NAME_MARKER = re.compile(
    r"(?i)(?:^|[._-])(?:secrets?|credentials?|tokens?|passwords?)(?:[._-]|$)"
)
SECRET_VALUE_MARKER = re.compile(
    r"""(?ix)
    ["']?(?:api[_-]?key|access[_-]?token|client[_-]?secret|password|passwd|secret|token)["']?
    \s*[:=]\s*["']?
    (?!\$\{|<|changeme\b|example\b|placeholder\b|redacted\b)
    [A-Za-z0-9_./+=:-]{16,}
    """
)
K8S_SECRET_MARKER = re.compile(
    r"(?im)^\s*kind\s*:\s*Secret\s*$|\"kind\"\s*:\s*\"Secret\""
)

mcp = FastMCP(name="rag")


def get_collection(project_dir: str):
    ef = chromadb_ef.OllamaEmbeddingFunction(url=OLLAMA_HOST, model_name=EMBEDDING_MODEL)
    client = chromadb.PersistentClient(path=os.path.join(os.path.abspath(project_dir), ".chroma"))
    return client.get_or_create_collection(name=COLLECTION_NAME, embedding_function=ef)


def _chunk(text: str, size: int = CHUNK_SIZE) -> list[str]:
    text = (text or "").strip()
    if not text:
        return []
    return [text[i:i + size] for i in range(0, len(text), size)]


def _is_sensitive_path(path: str) -> bool:
    name = os.path.basename(path).lower()
    if name in SKIP_NAMES or name.startswith(".env") or SECRET_NAME_MARKER.search(name):
        return True
    if name.endswith((".pem", ".key", ".p12", ".pfx", ".p8")):
        return True
    return any(part.lower() in SKIP_DIRS for part in os.path.normpath(path).split(os.sep))


def _read_project_chunks(root: str) -> tuple[list[str], list[dict], list[str], int]:
    docs: list[str] = []
    metas: list[dict] = []
    ids: list[str] = []
    n_files = 0
    for dirpath, dirnames, filenames in os.walk(root, followlinks=False):
        dirnames[:] = sorted(d for d in dirnames if d not in SKIP_DIRS and not os.path.islink(os.path.join(dirpath, d)))
        for fn in sorted(filenames):
            fp = os.path.join(dirpath, fn)
            if os.path.islink(fp) or _is_sensitive_path(fp):
                continue
            if os.path.splitext(fn)[1].lower() not in ALLOWED_EXT:
                continue
            try:
                if os.path.getsize(fp) > MAX_FILE_BYTES:
                    continue
                with open(fp, encoding="utf-8") as f:
                    text = f.read()
            except (OSError, UnicodeError):
                continue
            if (
                PRIVATE_KEY_MARKER.search(text)
                or K8S_SECRET_MARKER.search(text)
                or SECRET_VALUE_MARKER.search(text)
            ):
                continue
            chunks = _chunk(text)
            if not chunks:
                continue
            n_files += 1
            rel = os.path.relpath(fp, root)
            for i, chunk in enumerate(chunks):
                docs.append(chunk)
                metas.append({"source": rel, "project": root})
                ids.append(f"{rel}#{i}")
    return docs, metas, ids, n_files


def search_knowledge(query: str, top_k: int = 3, project_dir: str = os.getcwd()) -> str:
    col = get_collection(project_dir)
    client = ollama.Client(host=OLLAMA_HOST)
    emb = client.embeddings(model=EMBEDDING_MODEL, prompt=query)
    limit = max(1, min(int(top_k), MAX_TOP_K))
    res = col.query(query_embeddings=[emb.embedding], n_results=limit)
    ids = res["ids"][0] or []
    docs = res["documents"][0] or []
    metas = res["metadatas"][0] or []
    dists = res["distances"][0] or []
    parts = []
    for i, doc_id in enumerate(ids):
        src = metas[i].get("source", "unknown") if metas and metas[i] else "unknown"
        text = (docs[i] or "")[:2000]
        parts.append(f"Source: {src}\nDistance: {dists[i]:.4f}\n{text}")
    return "\n\n---\n\n".join(parts) if parts else "No relevant knowledge found."


def ingest_project_logic(project_dir: str) -> str:
    root = os.path.abspath(project_dir)
    if not os.path.isdir(root):
        return f"Project directory not found: {root}"
    docs, metas, ids, n_files = _read_project_chunks(root)
    col = get_collection(root)
    previous = col.get(where={"project": root}, include=["metadatas"])
    old_ids = set(previous.get("ids", []))
    new_ids = set(ids)
    if ids:
        col.upsert(documents=docs, metadatas=metas, ids=ids)
    stale_ids = old_ids - new_ids
    if stale_ids:
        col.delete(ids=sorted(stale_ids))
    return f"Indexed {len(docs)} chunks from {n_files} files; removed {len(stale_ids)} stale chunks."


@mcp.tool()
def query_knowledge(query: str, top_k: int = 3, project_dir: str = os.getcwd()) -> str:
    """Search a project's ChromaDB knowledge base using a focused query."""
    return search_knowledge(query, top_k, project_dir)


@mcp.tool()
def ingest_project(project_dir: str) -> str:
    """Index project documentation and source files, updating changed and removed files."""
    return ingest_project_logic(project_dir)


if __name__ == "__main__":
    mcp.run()
