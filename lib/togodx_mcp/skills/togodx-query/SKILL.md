---
name: togodx-query
description: Use when narrowing TogoDX/Human genes, proteins, compounds, diseases, variants or other entries by conditions (expression, localization, disease, interactions, ...) and returning the result table plus a web UI share link. The base workflow for almost every TogoDX request.
---

# Query TogoDX/Human

Turn a natural-language request into one TogoDX condition, run it, and give the
user both the result and a link that opens the same view in the web UI.

## 1. Pick attributes
- `search_attributes` with the request's key terms. `references/attributes.md`
  lists every attribute with its dataset, so you can often pick from there.
- When several attributes fit (e.g. disease in Mondo, MeSH or NANDO), ask the
  user which one they mean.

## 2. Ground node IDs
- `resolve_nodes` first. Check that `recommended` really is what the user meant.
- If it is off, `suggest_nodes` (term of 3+ characters), then `breakdown` to
  walk the hierarchy.
- Never invent node IDs. See `references/grounding.md` for pitfalls.

## 3. Build the condition
- **dataset**: what the user wants listed. Proteins → `uniprot`, genes →
  `ensembl_gene`, compounds → `chembl_compound`. Each attribute reports its own
  dataset; filters may mix attributes from other datasets.
- **filters** narrow the result: AND across filters, OR among one filter's nodes.
- **annotations** only add columns; they never narrow.
- Do not put an attribute in filters just because the user wants to *see* it.
  "List X with their Y" means Y is an annotation. This is the most common
  mistake.
- `build_preset` with native arrays. Keep `queries` empty unless the user gave IDs.

## 4. Check the count
- `preview_aggregate`. If the count is 0 or implausibly large, revisit the
  nodes or the dataset before going on.

## 5. Get the result
- `run_preset` with the build_preset output.
- Keep the default row limit even when the user says "list". Raise `limit`
  only when they need every row; `limit: 0` on large results overflows the
  tool output.

## 6. Share
- `build_share_link` and show the URL **exactly as returned**. Never shorten,
  decode or rewrite it; the web UI cannot load a link without its attributeSet.
- Offer `export_preset` when the user wants an uploadable file.
- Fetching results and pointing to the web UI are complementary: do both.

## When this is not enough
- The answer needs a result from one dataset as the input to another (disease →
  proteins → compounds): use the `togodx-chain` skill.
- The user brings their own ID list: use the `togodx-map-ids` skill.
