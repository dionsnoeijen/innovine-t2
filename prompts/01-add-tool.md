Add a new tool to this Possession-based app.

Goal: the agent should be able to <briefly describe the capability>.

Requirements:
- Implement it as a class extending `Toolkit` in the appropriate
  domain folder
- Provide a docstring on the tool method — the LLM reads it to learn
  what the tool does and what each argument means
- Validate input (types, ranges, required relationships)
- Check authorization against the current user before performing
  any mutation
- Return a short, human-readable string the agent can quote back to
  the user
- Register the tool in the agent's toolkit list

Follow the existing tool patterns in this codebase — naming, error
handling, return-string shape. If you cannot find equivalent tools
to model on, say so before writing.
