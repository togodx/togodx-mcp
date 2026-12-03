# Grounding terms to node IDs

## Choosing a disease attribute
- `disease_diseases_mondo` (dataset `mondo`): the broadest disease ontology.
  Default choice when the user names a disease.
- `disease_diseases_mesh` (dataset `mesh`): MeSH disease headings. Use when the
  user or a source works in MeSH terms.
- `disease_diseases_nando` (dataset `nando`): Japanese rare and intractable
  diseases.
- `protein_disease_related_proteins_uniprot` is a protein attribute with its
  own, coarser disease categories; many specific diseases are not in it.

## Pitfalls
- **Abbreviations**: suggest also matches synonyms, so "GIST" returns an
  unrelated disease. Resolve the full name ("gastrointestinal stromal tumor").
- **Non-human terms**: Mondo carries veterinary terms such as "canine
  gastrointestinal stromal tumor, KIT-related, dog" or "..., non-human animal".
  resolve_nodes ranks them last, but check the label of what you pick.
- **Too-specific nodes**: a parent node includes its descendants. Pick the
  level the user asked for, not the first leaf that matches.
- **suggest needs 3+ characters**; shorter terms only match through breakdown.
- **Label vs node ID**: filters take node IDs (e.g. `c__0011719`), not labels.
  Some attributes use the label itself as the node ID (e.g. tissue `Lung`);
  copy whatever the API returned.
