Bootstrap a minimal RAG pipeline for a corpus of documents.

Stack:
- PostgreSQL + pgvector (HNSW index, cosine distance)
- An embedding model — pick one with explicit dimensionality
- Python (FastAPI), async

Build:
1. **Ingestion endpoint** — accepts a document (text or path), stores
   the raw content, chunks it, embeds the chunks, stores chunks with
   metadata in pgvector
2. **Query endpoint** — accepts a natural-language query, embeds it,
   runs cosine similarity against pgvector, returns top-K chunks +
   metadata + similarity scores
3. **Metadata model** — at minimum: source, chunk_index, created_at,
   document_id. Keep it extensible.

Constraints:
- Chunking strategy: recursive (split by paragraph → sentence → word)
  with overlap; chunk size configurable
- Each chunk is embedded *with* a short metadata prefix so source
  context lives inside the vector — not only in a filter
- Include a small eval: 5 hand-written queries + expected document IDs,
  reporting recall@K

Tests for the chunker, the embedder (mock the API), and the query
endpoint. Red → green per piece.
