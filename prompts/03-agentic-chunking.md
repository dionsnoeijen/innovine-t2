Implement agentic chunking for documents with internal structure
(reports, contracts, legal text, multi-section knowledge bases).

Approach:
1. Pre-process the raw text — fix line breaks that split sentences,
   normalize known abbreviations for the language of the corpus
   (English: "Mr.", "Mrs.", "etc."; Dutch: "mr.", "dhr.", "art."),
   preserve page or section markers
2. Send the *full* document to an LLM with a structured prompt:
   "Return JSON array of breakpoints (character offsets) and, per
   chunk, metadata: {section, document_type, author, parent_section}.
   Aim for chunks under N characters but never split mid-sentence."
3. Snap LLM-returned breakpoints to the nearest sentence boundary
   within a small tolerance
4. **Fallback:** if the LLM call fails or returns invalid JSON, split
   on evenly-spaced positions snapped to paragraph boundaries

Output: a list of chunks, each with text + metadata, ready for
embedding.

Pair this with a test corpus of 3-5 representative documents and a
recall eval to compare against fixed-size or sentence chunking.
