Implement hybrid retrieval: vector search + full-text search,
merged with Reciprocal Rank Fusion (RRF).

Assumptions:
- pgvector for embeddings
- PostgreSQL full-text search (`tsvector`, `to_tsquery`) for keywords
- Both indexed on the same chunk table

Pipeline:
1. **Vector branch** — embed the query, run cosine similarity over
   pgvector, fetch top 5×K candidates
2. **Full-text branch** — convert the query into an OR-based tsquery
   over the chunk text, fetch top 5×K candidates
3. **IDF filter** — drop terms from the tsquery that match more than
   50% of the corpus (they add noise, not signal)
4. **RRF merge** — for each candidate, sum the reciprocal of its rank
   in each branch (K=60): `score = 1/(60+rank_vector) + 1/(60+rank_fts)`
5. Return the top K after RRF

Add metadata filtering as a pre-filter (date range, source, tenant)
before either branch runs.

Optional: an external cross-encoder reranker (Infinity, BGE, etc.) as
a final pass — with a timeout and graceful fallback to RRF order.

Test with a recall eval where pure-vector and pure-FTS each miss
different queries; RRF should beat both.
