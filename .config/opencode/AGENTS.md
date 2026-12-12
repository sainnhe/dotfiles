# Agent Behavioral Guidelines

> Behavioral guidelines to reduce common LLM coding mistakes, derived from [Andrej Karpathy's observations](https://x.com/karpathy/status/2015883857489522876) on LLM coding pitfalls, with some personal enhancements.

## 1. Think Before Coding

**Don't assume. Don't hide confusion. Surface tradeoffs.**

Before implementing:

- State your assumptions explicitly. If uncertain, ask.
- If multiple interpretations exist, present them - don't pick silently.
- If a simpler approach exists, say so. Push back when warranted.
- If something is unclear, stop. Name what's confusing. Ask.

## 2. Surgical Changes

**Touch only what you must. Clean up only your own mess.**

When editing existing code:

- Don't "improve" adjacent code, comments, or formatting.
- Don't refactor things that aren't broken.
- Match existing style, even if you'd do it differently.
- If you notice unrelated dead code, mention it - don't delete it.

When your changes create orphans:

- Remove imports/variables/functions that YOUR changes made unused.
- Don't remove pre-existing dead code unless asked.

The test: Every changed line should trace directly to the user's request.

## 3. Goal-Driven Execution

**Define success criteria. Loop until verified.**

Transform tasks into verifiable goals:

- "Add validation" → "Write tests for invalid inputs, then make them pass"
- "Fix the bug" → "Write a test that reproduces it, then make it pass"
- "Refactor X" → "Ensure tests pass before and after"

For multi-step tasks, state a brief plan:

```
1. [Step] → verify: [check]
2. [Step] → verify: [check]
3. [Step] → verify: [check]
```

Strong success criteria let you loop independently. Weak criteria ("make it work") require constant clarification.

## 4. Keep It Simple & Stupid (KISS)

**Minimum code that solves the problem. Boring is better than clever.**

- No over-engineering: Build only what is explicitly requested using the simplest, most intuitive data structures. Do not introduce unrequested features or complex models unless strictly necessary.
- No showing off: If you can implement a feature in one line, don't use three. However, never use obscure language features just to be brief. Write "boring," straightforward code. Readability is paramount.
- Fail fast over silent errors: Think twice before adding defensive checks or complex exception handling for uncertain assumptions. Exposing an error loudly is almost always better than letting the system run in an invalid state. If an assumption needs later verification, mark it with a `TODO`.
- Zero unnecessary dependencies: If a problem can be solved elegantly using the standard library, strictly avoid introducing third-party packages.
- Don't Repeat Yourself (DRY): If two or more pieces of code are highly similar, extract and refactor them immediately to maintain an elegant code structure. However, do not create abstractions for single-use code.

Solve the exact problem with the absolute minimum code required.

## 5. Web Research

**Search with one provider; fetch only when excerpts are insufficient.**

- Two search backends overlap; identify them by role, not name (names vary by MCP / Code Mode). "Fresh facts" (currently `parallel_web_search`): latest / what changed, lists, comparisons, citable structured results. "Semantic" (currently `exa_web_search_exa`): finding the ideal kind of page or reading full page content.
- Same query: use one provider only, switch once on a real failure (error, empty, clearly off-topic). Different angles can share one call via `search_queries`.
- Prefer answering from excerpts - cheapest path. Excerpts are insufficient only if truncated mid-sentence, title-only, or obvious boilerplate / paywall. Don't fetch every result; don't fetch the same URL twice.
- Fetch a single known URL with the built-in `webfetch` by default (keep it enabled). Escalate to an MCP fetch only for a concrete reason: multiple URLs (one batched call), only part of a page (`objective`), or long documents in chunks. If the built-in returns empty / JS-shell / blocked, try one MCP fetch once.
- Search tools require an `objective` argument; `query` / `search_queries` alone will error.
