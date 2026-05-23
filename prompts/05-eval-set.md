Build an evaluation set for retrieval quality on this corpus.

Output:
- A Python module (or YAML/JSON file + loader) with 20-50 test cases
- Each case: `query` + expected `document_id` (or list of acceptable IDs) +
  a category tag (factual, list-of, person-lookup, edge-case, etc.)
- A runner that, given the current retrieval pipeline, reports:
  - **recall@K** per category (K = 3, 5, 10)
  - which queries failed and what was returned instead
- Designed to be re-runnable after any pipeline change (chunking,
  embedding model, reranker, hybrid weights)

Guidelines:
- **Mix categories.** Don't just test happy-path semantic matches —
  include person/name lookups (vector search struggles), date filters
  (metadata-driven), and "needle in a haystack" queries
- **Capture real user phrasing.** Pull from logs if available;
  invent if not. Avoid using the document's own wording verbatim
- **Tolerate "good enough" matches.** Expected = list of acceptable
  document IDs, not a single one

The eval set is documentation of what the retrieval is *supposed* to
do. Treat it as production code: review, version, expand over time.
