# 2026

### From chat to action

---

## Beyond the chatbot

A chatbot answers. A tool **does**.

- The shift in 2026: AI no longer lives in a chat panel — it lives
  inside your application, calling your functions
- Same LLM, different surface: the user clicks a button, the
  agent operates the UI, or both at the same time
- Smaller, sharper question: *what should the agent be allowed to do?*

<span class="lead">Today: how to put AI inside your tools instead of next to them — without losing control of what it can do.</span>

Notes:
Open the door. The greenfield + legacy demos from T1 covered "how
do I build software with AI helping me". T2 covers "how do I build
software where AI itself is a feature". Different perspective.

---

## Tool calling — the basics

The LLM doesn't run code. It returns a structured response that says
*"please call this function with these arguments"*.

You give the model:
- A list of **tools** — name + description + JSON schema for arguments
- The user message
- A loop that catches `tool_use` responses and runs them

```json
{
  "name": "get_weather",
  "description": "Get the current weather in a given location",
  "input_schema": {
    "type": "object",
    "properties": {
      "location": {"type": "string", "description": "City name"}
    },
    "required": ["location"]
  }
}
```

That's the whole mechanism. Everything else — MCP, Possession,
agents, hierarchical orchestration — is built on top of this.

Notes:
Land the primitive first. Once the audience sees that "tool calling"
is fundamentally "model returns JSON saying which function to call",
all the framework slides later make sense. Don't jump to abstractions
before they've seen the raw mechanism.

---

## Live — Claude picks a tool

Open the Anthropic Workbench (`console.anthropic.com`). Define two
tools by hand:

- `get_weather(location)`
- `send_email(to, subject, body)`

Ask:
*"What's the weather in Groningen, then email it to a colleague?"*

Claude replies with **`tool_use`** blocks — one per intended function,
arguments filled in.

We don't actually execute anything. The point: the model has decided
**what** to call, with **what** arguments, in **what** order — using
nothing but the descriptions and the user's text.

<span class="lead">The rest of T2 is: how to build this responsibly, at scale, inside your apps.</span>

Notes:
Live demo, 5-7 min. Workbench is the cleanest way to show it without
writing any code. Define both tools in the UI, send the message, point
at the JSON response. Optionally: change one tool's description and
show the difference in which tools Claude picks — drives home that
descriptions are the contract.

---

## Anatomy of a tool

Every action the agent takes is a named tool with:

- **A name** — `create_quote`, `find_customer`, `flag_interaction`
- **Parameters** — typed, with descriptions the LLM reads
- **Validation** — the tool checks input before it acts
- **Authorization** — the tool checks who/what is allowed
- **Audit trail** — every call is logged by name

<span class="lead">If the agent wants to do something, you wrote the tool for it. That's the deal.</span>

Notes:
This is the philosophy. Trade-off: more tools to write. Payoff: every
action is auditable, authorized, validated. Business logic stays in
code, not in an LLM's head.

---

## A tool, end-to-end

```python
class QuoteTool(Toolkit):
    def create_quote(
        self,
        customer_id: str,
        items: list[dict],
        discount_pct: float = 0.0,
    ) -> str:
        """Create a new draft quote for a customer.

        Args:
            customer_id: The customer ID.
            items: List of {product_id, quantity} dicts.
            discount_pct: Discount on the total (0.0 - 0.5).
        """
        if not self.user.can("quote:create"):
            return "Not authorized."
        if discount_pct > 0.5:
            return "Discount above 50% requires manager approval."
        quote = self.quotes.create(
            customer_id=customer_id,
            items=items,
            discount_pct=discount_pct,
            status="draft",
        )
        return f"Quote {quote.number} created with total €{quote.total}."
```

<span class="lead">The agent sees the docstring + signature. The tool body is your code, your rules.</span>

Notes:
Walk through the example: doc-string is the contract, auth check first,
business rules next, return a string the LLM can use. The agent never
touches the DB directly. Every action passes through this gate.

---

## Explicit control

The philosophy: the agent can **only** do what you give it tools to do.

- No raw database access
- No arbitrary code execution
- No open-ended SQL or shell
- Every action is named, authorized, audited

<span class="lead">More tools to write. Tighter control. Reviewable behaviour. Predictable cost.</span>

Notes:
This mirrors T1's "strategic ambiguity" slide but flips it. In prompts
you stay vague to let the model think. In capabilities you stay strict
to keep the model accountable. Different optimisation, same operator
mindset: you decide the shape.

---

## Managing tool bloat

Strict tools mean: more tools. Patterns to keep it clean:

- **Group related actions** in one tool with an `action` parameter:
  `manage_deal(deal_id, action: "update_stage" | "add_note" | "close")`
- **Build a taxonomy** — read-tools, write-tools, search-tools, draft-tools
- **Generate from schema** — for entities with CRUD parity, generate the
  five basic tools once
- **Group by user role** — sales tools, support tools, admin tools, served
  separately

<span class="lead">Don't ship 50 flat tools. Ship five well-shaped tools and let parameters do the work.</span>

Notes:
Real risk in a serious app: ten tools become a hundred. The grouping
pattern from the Possession README is good practice — one `manage_X`
tool with an action enum is far easier for the LLM to use correctly
than 15 micro-tools.

---

## MCP — the open protocol

Model Context Protocol: Anthropic's spec for how a tool layer talks
to an LLM client. Same idea as Possession's protocol, standardised.

- **Server** exposes tools (functions with schemas, descriptions)
- **Client** (Claude Code, Claude Desktop, an IDE, others) discovers
  and calls them
- **Transport** — stdio for local, HTTP+SSE for remote
- **Three concepts** — tools (actions), resources (read), prompts
  (templates)

Many capabilities are already on MCP — file system, GitHub, Postgres,
Slack, Stripe — install once, every MCP-compatible client can use them.

<span class="lead">If you want "expose this to whatever LLM client the team picks next year": MCP. If you want "AI inside *this* specific app, owned by us": roll your own layer (Possession-style). Both can co-exist.</span>

Notes:
MCP is fundamentally tool-calling — same shape (name, schema, invoke,
return). What changes is the *protocol*: standardised discovery and
invocation across clients. The same MCP server can be loaded by
Claude Code, Claude Desktop, ChatGPT, IDEs. Strategic question for
the team: lock-in to one LLM client, or portability across them?

---

## Hierarchical tool-calling

One agent calling other agents. Each subagent has its own context
window, its own tools, its own role.

```
                ┌────────────────────┐
                │   Orchestrator     │
                │   (broad context)  │
                └─────────┬──────────┘
                          │
            ┌─────────────┼─────────────┐
            ▼             ▼             ▼
       ┌─────────┐   ┌─────────┐   ┌─────────┐
       │ Explore │   │  Plan   │   │  Edit   │
       │  (grep, │   │  (deep  │   │ (focused│
       │   read) │   │  think) │   │  write) │
       └─────────┘   └─────────┘   └─────────┘
```

Used in Claude Code, in Agno, in most serious agent frameworks.

**Why bother:**
- **Context-window protection** — broad search/read in a subagent
  doesn't pollute the main thread
- **Specialisation** — each subagent has only the tools relevant
  to its job, not all 30
- **Parallelism** — launch three subagents in parallel for independent
  investigations, merge the results
- **Cost** — small fast model for the search subagent, big model for
  the synthesiser

<span class="lead">For non-trivial agents, flat is wrong. Hierarchical mirrors how teams actually work — orchestrator + specialists.</span>

Notes:
Claude Code uses this pattern explicitly — its Task tool spawns
subagents with their own toolset and isolated context. Orchestrator
gets a summary back. Same shape works for any agent app: route by
intent to the right subagent. Concrete example: a customer-support
agent routes to billing-specialist / tech-specialist / escalation-
specialist, each with different tools.

---

## Now scaled: a framework view

```
                    ┌──────────────────────────┐
   User ─────────►  │  Your Web App (existing) │
                    │   ┌──────────────────┐   │
                    │   │ AI Agent Surface │   │ ← WebSocket
                    │   └────────┬─────────┘   │
                    └────────────┼─────────────┘
                                 │
                    ┌────────────▼─────────────┐
                    │   Agent Runner           │
                    │   (Claude Agent SDK /    │
                    │    Agno)                 │
                    └────────────┬─────────────┘
                                 │ tool calls
                    ┌────────────▼─────────────┐
                    │   Your tools (Python)    │
                    │   - named                │
                    │   - validated            │
                    │   - authorized           │
                    │   - auditable            │
                    └────────────┬─────────────┘
                                 │
                            Database / APIs
```

<span class="lead">Every layer we've discussed — tool definition, control, MCP, hierarchical — slotted into one architecture for shipping AI inside a real app.</span>

Notes:
This is the architecture diagram that used to open the section. Now
it lands because the audience has seen the primitive (workbench),
the engineering (control + bloat), the standards (MCP), and the
orchestration (hierarchical). The diagram becomes "here's how it all
fits in a real product" instead of "trust us, you'll see".

---

## Possession

Python library, open source. The glue between your existing web app
and an AI agent that can drive it.

- WebSocket protocol (server ↔ client UI ↔ agent)
- Agent runners — Agno + Claude Agent SDK
- Your tools, your views, your layout — Possession just orchestrates

<span class="lead">Note for this team: the library is Python. The *pattern* is portable — building the equivalent in .NET is a matter of porting the protocol layer, not the concept.</span>

Notes:
Be upfront about the Python-vs-.NET tension. The audience will ask
"can we use this in our stack?". Honest answer: yes for the pattern,
no for the literal library. Show how it works, give them what they
need to port it.

---

## Tour: real apps, same shape

Three customer apps from our library — different domains, same
skeleton:

- **Pharmacy assistant** — agent helps look up interactions, flag
  stock issues, draft patient instructions
- **Mortgage advisor** — agent collects client data via a guided
  form, pulls product matches, drafts the advice document
- **Recruiter** — agent reads CVs, matches them against open roles,
  schedules first calls

Same shape every time: existing web app, AI bolted on, explicit tools.

<span class="lead">The pattern scales across domains because the boundary between "what the agent does" and "what the app does" is sharp.</span>

Notes:
Visual tour. Show one or two live if time permits. `apotheek`,
`hypotheek`, `recruiter` in `~/projects/polysynergy/`. Avoid showing
customer-identifying data on screen. Goal: convey "this is real,
not a toy".

---

## Live demo — add a tool

We'll add one tool to a running app, end-to-end.

```
1. Pick a missing capability
2. Write the tool (doc-string first — the contract)
3. Register it
4. Talk to the agent, watch it discover and use the tool
5. Audit the call log
```

<span class="lead">→ switch to editor</span>

Notes:
Pick the simplest app from `~/projects/polysynergy/` for the demo. Add
a tool like "notify customer of quote update" or "list quotes from past
week". Show the full loop: write tool, restart agent, talk to it, see
it call the tool, see the result in the UI. ~15-20 min.

---

# RAG

### Beyond vectorising some text

<span class="lead">Retrieval-Augmented Generation: the right thing for the right job, done badly almost everywhere.</span>

Notes:
Section break. The next ~8 slides are the meat of T2. RAG is over-sold
as "vectorise some text and ask the LLM". The reality has a lot more
moving parts. Goal of this section: an honest mental model of what
makes RAG work, and what makes it fail.

---

## What is an embedding?

Text → a point in high-dimensional space.

```
"a red dog"      →  [0.12, -0.43, 0.88, ..., 0.04]   (1536 numbers)
"a crimson hound"→  [0.15, -0.41, 0.87, ..., 0.05]   (very close)
"a tax invoice"  →  [-0.55, 0.92, -0.12, ..., 0.61]  (far away)
```

Same idea = close in space. Different idea = far apart.

<span class="lead">An embedding model is a *function* that turns meaning into geometry. Once you have geometry, you can compare.</span>

Notes:
The mental flip: stop thinking about text as strings. Think about it as
points. The whole RAG game is "given a query point, find the closest
chunks in this space".

---

## How close is close? The angle.

Cosine similarity — the **angle** between two vectors.

```
        ↑
        │       ● query
        │      ╱
        │     ╱
        │    ╱  θ ← small angle = high similarity
        │   ╱╲
        │  ╱  ╲
        │ ╱    ● candidate chunk
        │╱
        └──────────────→

   similarity = cos(θ) = (A · B) / (|A| × |B|)
                          ── dot product ─
                          ─ vector lengths ─
```

- `cos(0°) = 1.0` — perfectly aligned
- `cos(90°) = 0.0` — unrelated
- `cos(180°) = -1.0` — opposite meaning

<span class="lead">"Vector search" is not magic. It's measuring the angle between two arrows in a very high-dimensional space.</span>

Notes:
Land the geometry. Cosine specifically — not euclidean distance —
because vectors from most embedding models are unit-normalised or near
it, and you care about *direction* (meaning), not *magnitude*. Two
sentences saying "the same thing" in different lengths should still
align. That's why cosine.

---

## What's in a vector?

A 1536-dimensional embedding from a modern model captures:

- **Semantics** — "dog" near "hound", "cat" near "feline"
- **Syntax** — questions near questions, lists near lists
- **Topic** — finance text clusters apart from medical text
- **Style** — formal language clusters apart from chat
- **Some bias** — whatever the model learned during training

You don't choose what gets encoded. The model does.

<span class="lead">Implication: two chunks can score high together for reasons that have nothing to do with what the user wants. Vector search alone is not enough.</span>

Notes:
Important honest moment. Cosine similarity is a measurement, not a
truth. Two product descriptions can score high because they share
"corporate brochure" tone, not because they're about the same product.
This is the bridge to metadata + hybrid search later.

---

## Metadata matters

Every chunk carries metadata. The vector alone is half the story.

| Field | Why it matters |
|---|---|
| `source` | Where did this come from? |
| `created_at` | Is this current, or three years stale? |
| `author` / `owner` | Who's responsible for this? Trust signal. |
| `section` / `heading` | Where in the document does this sit? |
| `doc_type` | Manual / FAQ / email / code comment — different priors. |
| `tags` / `permissions` | Can this user even see this? |

<span class="lead">Filter on metadata *before* vector search. Re-rank on metadata *after*. Without it you're shooting blind.</span>

Notes:
Real-world example: a company manual from 2018 and the updated 2025
version. The vector similarity will pick the 2018 one if it's wordier.
Metadata filter "year >= 2024" fixes it. Same for permission filtering —
crucial for any multi-tenant app.

---

## Chunking strategies

The vector model embeds a *chunk*, not a *document*. How you split
your documents shapes everything downstream.

| Strategy | What it does | When it works |
|---|---|---|
| **Fixed-size** | Every N tokens, with overlap | Fast to ship, terrible for structured text |
| **Sentence** | Split on sentence boundaries | Good for prose, breaks code/tables |
| **Recursive** | Split by paragraph, then sentence, then word | Sensible default |
| **Section-aware** | Split on document structure (headings) | Best when documents have structure |
| **Semantic** | Split where the topic shifts (embedding-based) | Slowest, sometimes best |

<span class="lead">The choice depends on what's in your corpus. Try two or three; measure recall.</span>

Notes:
Don't pick the first one you see in a tutorial. Fixed-size chunking is
the default in many demos and it's almost always wrong for real
documents. Run a small eval with the same query against multiple
chunking strategies — the difference is often huge.

---

## The chunking traps

- **Code blocks split mid-function** — meaning lost
- **Tables flattened to text** — rows lose their column context
- **Headings orphaned** — chunk says "Step 3" with no idea what step
- **Lists chopped at item boundaries** — context broken
- **Long sentences in legal text** — exceed chunk size, get truncated
- **Quote/citation blocks** — agent thinks the quote is the source's view
- **Image captions without the image** — partial signal

<span class="lead">Look at your raw chunks before trusting your retrieval. Most failure modes are visible if you read 20 random chunks.</span>

Notes:
Engineering advice: dump your first 100 chunks to a markdown file and
literally read them. You'll spot the broken ones in minutes. This is
the single most under-done step in RAG projects.

---

## Case: a legal workbench

A legal-case workbench I built for this client. Multi-party documents,
Dutch legal text, lots of OCR noise.

**The stack:**
- **Vector store:** PostgreSQL + pgvector (HNSW index, cosine)
- **Embeddings:** Mistral Embed (1024d) / OpenAI (1536d), pluggable
- **Agent framework:** Agno
- **Chunking:** *agentic* — an LLM decides the breakpoints

<span class="lead">Not a tutorial RAG. Every layer carries a deliberate choice for the domain.</span>

Notes:
Quick intro. Don't get sucked into legal details. Goal: set the
domain ("courtroom documents from multiple parties, OCR-derived,
unstructured Dutch") and the stack. Next two slides land the *why*.

---

## What we did differently (1/2)

**Metadata baked into the embedding.** Each chunk gets a prefix:

```
[Document: Beroepschrift mr. Rameau | Party: Plaintiff |
 Type: main_text | Parent: §3.2 Aansprakelijkheid]
<actual chunk content>
```

That prefix is embedded *together* with the chunk content. So
"plaintiff's argument about liability" matches even before you
filter on metadata. Filtering is a *second* line of defence, not
the first.

**Agentic chunking.** Instead of fixed-size or sentence splits, the
full document goes to an LLM that returns breakpoint positions +
per-chunk metadata. Fallback to evenly-spaced splits if it fails.

<span class="lead">For domain-specific text, the LLM understands document structure better than a regex ever will. The cost — one LLM call per document — pays back forever.</span>

Notes:
The metadata trick is the highest-leverage choice. Most projects do
"vector search, then filter by metadata". This project filters by
embedding the metadata. Result: similar legal arguments by the same
party cluster together in vector space directly. Sub-tip: for OCR'd
Dutch text, custom abbreviation handling ("mr.", "dhr.", "art.")
prevents mid-sentence splits.

---

## What we did differently (2/2)

**Hybrid retrieval with RRF + IDF filter:**

```
   Query
     ├──► Vector search (cosine, pgvector)
     ├──► Full-text search (BM25-like, pgsql tsquery)
     └──► IDF-filter: drop terms that match >50% of corpus

   Reciprocal Rank Fusion (K=60):
     score = 1/(60 + rank_vector) + 1/(60 + rank_fts)
```

- Vector search catches semantic meaning ("plaintiff argues" ≈ "claimant contends")
- Full-text catches exact names, case numbers, statute references
- IDF-filter stops words like "court", "parties" from dominating
- RRF merges rankings without trusting either score's scale

**Party-aware grouping.** Per query, max N chunks per party — prevents
one verbose party from drowning out the others.

**Optional reranker.** Cross-encoder (ms-marco-MiniLM) via a separate
Infinity service. 10s timeout, falls back to RRF order on failure.

<span class="lead">Each layer fixes a specific failure mode we measured. None of them is "the right way" by itself.</span>

Notes:
Walk slowly through this one — it's the most concrete slide of the
deck. RRF in particular is the unsung hero of hybrid search; it
doesn't care about score scales, only ranks. Mention the eval set
(13 questions, semantic match, categorised) as how we knew each
change improved things.

---

## Hybrid retrieval

Vector search ≠ the only tool.

```
   Query
     │
     ├──► Vector search (semantic match)
     │
     ├──► BM25 / keyword (exact terms, names, IDs)
     │
     └──► Metadata filter (date, source, permissions)
                │
                ▼
        Merge + re-rank
                │
                ▼
        Top K to the LLM
```

<span class="lead">Use each layer for what it's good at. Vectors for meaning. Keywords for names. Metadata for "who/when/where allowed".</span>

Notes:
"Search a person by name" is a classic vector-search failure.
"De Boer" the surname vs. "the farmer" the noun — vector embeddings
can confuse them; BM25 doesn't. Hybrid retrieval is the production
reality for serious RAG.

---

## The other way: grep + read

Not all retrieval is RAG. Claude Code, for example, doesn't index your
codebase at all.

```
   Query → "find where status transitions are defined"
              │
              ▼
   Tools: Grep, Glob, Read
              │
              ▼
   Read 5-20 files, in full, on the spot
              │
              ▼
   Answer based on what was just read
```

**Trade-offs vs. RAG:**

| | RAG | grep + read |
|---|---|---|
| Speed per query | Fast (ms) | Slow (seconds) |
| Index freshness | Stale until reindexed | Always live |
| Recall | Top-K, ranked | Everything that matched |
| Cost per query | Cheap | More LLM tokens |
| Best for | Large corpora, repeat queries | Small/medium codebases, one-off tasks |

<span class="lead">Both are valid. Pick by the shape of your problem — corpus size, freshness need, query repetition.</span>

Notes:
This is the slide Dion specifically wanted. Claude Code's "thorough but
slow" approach beats RAG when freshness matters (live code) or when
the corpus is small enough to read directly. RAG wins when the same
corpus is queried thousands of times by many users. Architecture
decision, not a religious one.

---

## Evals — measure what you're doing

You can't tune what you can't measure.

- **A golden set** — 30-100 query → expected-chunks pairs
- **Recall@K** — does the right chunk show up in the top K?
- **Compare changes** — change chunk-size, run the set, see if recall went up
- **Run on every change** — chunking, embedding model, re-ranker

<span class="lead">A small eval set turns RAG from voodoo into engineering. Build it once, use it forever.</span>

Notes:
The single most important production practice in RAG. Without an eval
set, every change is a guess and every "it feels better" is wishful
thinking. Spend an afternoon building one — it pays back across the
project's lifetime.

---

## Cost discipline

LLM + embeddings + vector store + reranker = lots of API calls.

- **Cache embeddings** — same text never gets re-embedded
- **Cache retrieval** — same query within N min returns same result
- **Use the small model for filtering** — Haiku for "is this relevant"
  before sending to Opus for the answer
- **Truncate context** — top K=5 with high quality beats K=20 with noise
- **Batch where you can** — embedding-call per chunk = expensive

<span class="lead">A naïve RAG implementation can be 10× more expensive than it needs to be. The savings are mechanical.</span>

Notes:
Concrete tip: most projects don't cache embeddings. Same FAQ document
re-indexed weekly = same chunks re-embedded weekly = burned money.
Cache by content-hash, invalidate when the source changes.

---

## Observability

If you can't see it, you can't fix it.

- **Log every tool call** — name, args, result, duration
- **Log every retrieval** — query, retrieved chunks, similarity scores
- **Log every LLM call** — prompt + response + token counts + cost
- **Trace end-to-end** — one user message → all downstream calls

<span class="lead">A good trace turns a "the agent did something weird" report into a five-minute fix.</span>

Notes:
This is non-negotiable for production. Recommend Langfuse / Phoenix /
self-built. The format doesn't matter as much as the discipline:
every call gets a trace-ID, every component logs to it.

---

## Safety + reversibility

Tools that mutate must be:

- **Authorized** — per user, per role, per context
- **Validated** — input checked before action
- **Reversible** — every destructive action has an undo, or asks first
- **Rate-limited** — agent can't blow through your write budget
- **Reviewed** — for high-impact actions, ask the human first

<span class="lead">"The agent deleted production data" is one bad tool away. Design for the worst-case prompt.</span>

Notes:
Concrete pattern: any tool that does something the user can't trivially
undo should default to "draft + confirm" instead of "execute". Quote
created in `draft` status — user clicks send. Email queued — user clicks
send. The friction is the safety.

---

## AI accelerates — discipline keeps grip

Same trap as in T1, different surface.

- An agent can call 50 tools in one session — without discipline, that's
  50 silent side-effects
- A bad RAG can index thousands of stale documents — without an eval, you
  won't notice the quality dropping
- Cost compounds — every tool call is a new LLM call

<span class="lead">More automation, more leverage. More leverage demands more discipline. The pattern repeats.</span>

Notes:
Mirror of T1's SOLID-grip slide. Same principle: AI accelerates the work,
which means it also accelerates the consequences of bad design.

---

# How I work

### Same setup as T1

<span class="lead">The same polysynergy stack hosts both T1 and T2. The agent runtime, the tool framework, the brain — all on one box.</span>

Notes:
Brief callback to the dev-setup slide from T1. If they attended T1 they
recognise this — keep short. New attendees get a 30-second tour:
polysynergy thuis-server, Tailscale, Docker, Traefik, tmux per project,
~/brain for shared notes.

---

## Take home

**On Monday:**

- One small AI tool, bolted onto an existing screen — start there
- One eval set for any retrieval you build — even just five queries
- One trace ID on every agent call — observability before you need it
- Read the Possession source — port the concept into your stack

<br>

Reach me at `dion@polysynergy.com` if you want to spar.

<span class="lead">Floor is yours.</span>

Notes:
Same closing pattern as T1 — three to four small actions, mail address,
floor open. Don't make it five — they won't do five.
