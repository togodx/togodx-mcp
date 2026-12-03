---
name: togodx-chain
description: Use when a TogoDX/Human answer needs the result of one dataset as the input to another, such as compounds that target proteins related to a disease, or genes of proteins found in some structure. Chains conditions step by step through TogoID.
---

# Chain TogoDX conditions across datasets

## Why one condition is not enough
TogoDX bridges datasets on its own fixed route. A disease filter on
`chembl_compound` may connect through drug indication, not through the
compounds' targets, so "compounds targeting proteins of disease X" cannot be
written as one condition. Chain the steps explicitly.

## Steps
1. **First condition**: build it as in the `togodx-query` skill, then
   `preview_aggregate` with `id_limit: 0` to get every matching ID.
2. **Convert**: `convert_ids` with a TogoID route from that dataset to the next
   one (see the table). Converted lists can be large.
3. **Next condition**: on the next dataset, pass the converted IDs as `queries`
   and add at least one narrowing filter (filters AND queries). Presets and
   share links need a filter, and it keeps the result focused.
4. **Run and share** as in `togodx-query`.
5. **Report the chain**: say how many steps were chained, which route was used,
   and that the share link holds only the final step (with the converted IDs
   as queries).

## Verified routes
| from → to | route |
|---|---|
| proteins → compounds that act on them | `uniprot,chembl_target,chembl_compound` |
| genes → proteins | `ncbigene,uniprot` or `ensembl_gene,uniprot` |
| proteins → genes | `uniprot,ensembl_gene` |

Only add a route here after checking it with `convert_ids`. A missing direct
route (e.g. `uniprot,chembl_compound`) returns "no route"; go through an
intermediate dataset instead.

## Example
"Approved drugs that target proteins related to gastrointestinal stromal tumor":
1. dataset `uniprot`, filter `disease_diseases_mondo` = `c__0011719` →
   `preview_aggregate` with `id_limit: 0` → 11 proteins.
2. `convert_ids` route `uniprot,chembl_target,chembl_compound` → about 1,900 compounds.
3. dataset `chembl_compound`, queries = those IDs, filter
   `compound_drug_development_phase_chembl` = `4.0` (approved) → 45 compounds,
   including imatinib (CHEMBL941).
