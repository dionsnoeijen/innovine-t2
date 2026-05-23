# Tool Calling, RAG & AI Applications — T2 for Innovine

Slides from the second half-day training delivered at Innovine, Groningen.

**Live: <https://dionsnoeijen.github.io/innovine-t2/>**

Reveal.js single-file deck. No build step, everything via CDN. Press
`?` once it's open to see the keyboard shortcuts (`→`, `←`, `Esc`
for overview, `S` for speaker view).

## What's in here

- `index.html` — Reveal.js scaffold
- `slides.md` — slide content in Markdown
- `prompts/` — reusable prompts from the demos

## Prompts

The reusable prompts shown during the demos:

| # | File | What it produces |
|---|---|---|
| 1 | [`01-add-tool.md`](prompts/01-add-tool.md) | Add a tool to an existing app, end-to-end |
| 2 | [`02-build-rag-pipeline.md`](prompts/02-build-rag-pipeline.md) | A minimal RAG pipeline from scratch (pgvector + embedding + query) |
| 3 | [`03-agentic-chunking.md`](prompts/03-agentic-chunking.md) | LLM-driven chunking for structured documents |
| 4 | [`04-hybrid-search.md`](prompts/04-hybrid-search.md) | Hybrid vector + full-text search with RRF merge |
| 5 | [`05-eval-set.md`](prompts/05-eval-set.md) | Build a retrieval eval set so you can measure changes |

Drop them on your own corpus — that's the whole point.

## Running locally

```bash
python3 -m http.server 8000
# → http://localhost:8000
```

(Reveal.js fetches `slides.md` over HTTP — `file://` doesn't work
because of CORS.)

## Questions

`dion@polysynergy.com` — always welcome to spar.
