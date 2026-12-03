---
name: togodx-map-ids
description: Use when the user brings their own list of gene, protein or other IDs and wants TogoDX/Human attributes for them, wants to narrow them by conditions, or wants to see how they distribute over an attribute's categories.
---

# Work with the user's own IDs

## 1. Identify the ID type
| looks like | dataset |
|---|---|
| `7124`, `672` (digits only, genes) | `ncbigene` |
| `HGNC:11892` or digits from HGNC | `hgnc` (strip the `HGNC:` prefix) |
| `ENSG00000232810` | `ensembl_gene` |
| `ENST...` | `ensembl_transcript` |
| `P38398`, `A0A8I5KQL9` | `uniprot` |
| `CHEMBL941` | `chembl_compound` |

Gene symbols (e.g. `BRCA1`) are not IDs. Ask the user for IDs, or say the
symbols cannot be mapped reliably.

## 2. Convert to the dataset you need
- `convert_ids` with `report: "pair"` so you can tell which inputs mapped.
- Common routes: `ncbigene,ensembl_gene`, `hgnc,uniprot`, `ncbigene,uniprot`,
  `ensembl_gene,uniprot`, `uniprot,ensembl_gene`.
- Gene-to-protein routes return many UniProt entries per gene (isoforms and
  unreviewed entries). Say so when the counts differ a lot.
- Skip this step when the IDs are already in the dataset you need.

## 3. Use them for what the user asked
- **Annotate my IDs, or see how they distribute over an attribute**:
  `run_preset` with a bare condition `{dataset, filters: [], annotations:
  [{attribute}], queries: IDs}`. Each row carries the attribute's labels; count
  them yourself for a distribution.
- **Narrow my IDs**: add filters to that condition (filters AND queries). Run
  and share as in the `togodx-query` skill.
- Share links and presets need at least one filter. With IDs only, return the
  table and say that a link needs a narrowing condition.

## 4. Report what did not map
List the input IDs that had no pair in step 2, and how many there were. Never
silently drop them.
