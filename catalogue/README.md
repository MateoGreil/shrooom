# Species catalogue

The app bundles generated species sheets in `app/assets/catalogue/`. The sources provide the text and facts; there are no hand-written sheets. Review the generated diff before a release.

## Scope and sources

The sync discovers species from the French Wikipedia categories *Champignon comestible* and *Champignon toxique*, plus explicit additions in `species_include.txt`. A taxon needs a Wikidata scientific name (`P225`), an active species or subspecies rank (`P105`), and a French Wikipedia article. The list is not exhaustive and does not imply geographic presence in France.

| Sheet field | Source | Licence / credit |
|---|---|---|
| Intro, description, habitat, edibility text, lookalikes | French Wikipedia only | CC BY-SA 4.0; exact revision on each sheet |
| Edibility value and precautions | French Wikipedia categories and explicit warnings in the French article, French MNHN list and ARS Normandy table of potentially deadly species, and independently referenced Wikidata `P789` statements | CC BY-SA 4.0 and CC0; MNHN and ARS facts only, with source links |
| Ecology | Not populated without a suitable source | — |
| Season | GBIF human observations by month, in Europe or worldwide when European coverage is too sparse | Aggregate counts only |
| Scientific name, synonyms, family | Wikidata and GBIF | CC0, CC BY 4.0 |
| French names | TAXREF (MNHN) first via GBIF, then other French-tagged GBIF or Wikidata metadata and the French Wikipedia title | CC BY 4.0, CC0, CC BY-SA 4.0 |
| Photo | Wikimedia Commons: the Wikidata main image, otherwise the first suitable file in the species category | Per photo, with the author, licence and Commons file URI on each sheet |

## Edibility rules

- A positive category membership is not enough for `edible`. It must be backed by an independently referenced, unqualified Wikidata `P789` edible statement, with a French article available and no conflicting precaution. Unreferenced, deprecated, and Wikipedia-import-only statements do not verify the category.
- A conditional edible statement or a clear consumption precaution in the French article cannot produce `edible`, even if another statement is unqualified. For example, cooked-only morels are `unknown` unless there is separate evidence of toxicity.
- An independently supported `deadly` warning takes precedence. The French MNHN list, for instance, confirms this for *Gyromitra esculenta*. A positive category never weakens `poisonous` or `deadly` evidence. If a confirmed edible verdict and a poisonous verdict disagree and there is no lethal warning, the value is `disputed`.
- With no decisive evidence the value is `unknown`. Neither `unknown` nor `edible` is a consumption recommendation. The catalogue is not a substitute for an expert identification or advice.

`edibility` records the value, flags, conflicts, and votes. Wikidata votes carry the statement ID, rank, and independent reference hashes so a reviewer can locate the exact references without importing their text. French article, MNHN, and ARS votes link to their evidence. Flags are `requiresCooking`, `caution`, `allergenic`, and `choice`.

## Output

```
app/assets/catalogue/
├── catalogue.json     # index: licence notice, sources, one short entry per species
├── species/<id>.json  # one sheet per species
└── photos/<id>.webp   # licensed photos, longest side at most 800 px
```

The index holds the fields needed for lists and search. `name` and `text` contain only the `fr` key. A missing French vernacular name is `null`; the app can display the scientific name. Aliases also include scientific synonyms. `text.fr` contains only roles found in the article, and the exact article revision is stored as `sources.frenchWikipedia`. `ecology` is an empty list. Photo attribution, season coverage, and quality warnings are kept separately.

The species `id` is derived from the scientific name. If a species is renamed, add its old id to the app's migration rather than relying on ids never to change.

## Running the sync

Requirements: Python 3.10 or later, Pillow for photos, and pypdf to read the ARS table.

```bash
python3 -m pip install -r catalogue/requirements.txt
python3 catalogue/tools/sync_catalogue.py
```

An initial run can take several minutes. HTTP responses are cached in `catalogue/.cache/` for seven days by default. The report in `catalogue/.cache/report.json` lists the selection counts, warnings, conflicts, and errors.

| Option | Effect |
|---|---|
| `--only "Amanita phalloides,Boletus edulis"` | Restrict the run by scientific name or French article title |
| `--limit 20` | Process the first 20 species |
| `--dry-run` | Fetch and report without writing the bundle |
| `--refresh` | Ignore the response cache |
| `--ttl-days 3650` | Reuse an older local cache snapshot |
| `--out DIR` | Write the bundle somewhere else |

Use `--dry-run` or `--out` with `--only` or `--limit` to inspect a sample without replacing the bundled assets.

## Adding or removing species

List scientific names, one per line, in `species_include.txt` or `species_exclude.txt`. Included names may use a scientific synonym if that is the name French Wikipedia recognizes. Exclusions use the scientific name on the generated sheet and take precedence. Missing French articles and ineligible ranks are reported during selection.

## Tests

```bash
python3 -m unittest discover -s catalogue/tests
```

Tests run without a network. They cover the French source requests and text extraction, conservative edibility rules and provenance, season and licence filters, and the checked-in bundle contract.
