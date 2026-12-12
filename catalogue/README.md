# Species catalogue

The app bundles generated species sheets in `app/assets/catalogue/`. The sources provide the text and facts; there are no hand-written sheets. Review the generated diff before a release.

## Scope and sources

The sync discovers species from the French Wikipedia categories *Champignon comestible* and *Champignon toxique*, plus explicit additions in `species_include.txt`. A taxon needs a Wikidata scientific name (`P225`), an active species or subspecies rank (`P105`), and a French Wikipedia article. The list is not exhaustive and does not imply geographic presence in France.

| Sheet field | Source | Licence / credit |
|---|---|---|
| Intro, description, habitat, edibility text, lookalikes, notes and references | French Wikipedia only | CC BY-SA 4.0; exact revision on each sheet |
| Edibility value and precautions | French Wikipedia categories and explicit warnings in the French article, French MNHN list and ARS Normandy table of potentially deadly species, and independently referenced Wikidata `P789` statements | CC BY-SA 4.0 and CC0; MNHN and ARS facts only, with source links |
| Ecology | Not populated without a suitable source | — |
| Season | GBIF human observations by month, in Europe or worldwide when European coverage is too sparse | Aggregate counts only |
| Scientific name, synonyms, family | Wikidata and GBIF | CC0, CC BY 4.0 |
| French names | TAXREF (MNHN) first via GBIF, then other French-tagged GBIF or Wikidata metadata and the French Wikipedia title | CC BY 4.0, CC0, CC BY-SA 4.0 |
| Photos | Wikimedia Commons: Wikidata `P18` images first, then files directly in the species categories | Per photo, with the author, licence and Commons file URI on each sheet |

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
└── photos/            # cover and gallery photos, WebP, longest side at most 640 px by default
```

The index holds the fields needed for lists and search. `name`, `text`, and `formattedText` contain only the `fr` key. A missing French vernacular name is `null`; the app can display the scientific name. Aliases also include scientific synonyms. `text.fr` remains the original plaintext extraction and fallback. `formattedText.fr` contains sanitized HTML fragments keyed by `intro`, `description`, `habitat`, `edibility`, `lookalikes`, or `references`, omitting empty excerpts. Both come from the exact revision stored in `sources.frenchWikipedia`; the rich text is not used for edibility decisions.

The rich excerpts keep original headings and subsections in the selected roles, emphasis, quotes, citation markers, reference lists, tables, and meaningful captions. In-article anchors (including citation and backlink anchors) target the pinned revision; relative Wiki and protocol-relative links become HTTPS links. External HTTP(S) text links are retained. Media and image-only links, embedded or active content, page navigation, and source stylesheets are not bundled. Inline CSS is restricted to text formatting such as font weight, italics, and underlining. No HTML in the excerpts loads an external resource on render.

`ecology` is an empty list. Each sheet stores its ordered credits in `photos` and keeps the first in `photo` for compatibility. The index points to the same cover. A gallery contains directly categorised JPEG, PNG, and WebP files with an eligible licence, sufficient dimensions, and usable attribution; exact and near-duplicate files are skipped. The sync does not recurse into subcategories, which can contain look-alikes, illustrations, or other taxa.

The species `id` is derived from the scientific name. If a species is renamed, add its old id to the app's migration rather than relying on ids never to change.

## Running the sync

Requirements: Python 3.10 or later, Pillow for photos, and pypdf to read the ARS table.

```bash
python3 -m pip install -r catalogue/requirements.txt
python3 catalogue/tools/sync_catalogue.py
```

A gallery import keeps at most ten photos per species: Wikidata primary images first, then files from the species categories. Exact and near-duplicate images (recompressions, resizes, rotations, mirrors) are skipped before counting towards the cap. A full run over the 213 species takes a while; use `--photo-jobs` to download several galleries in parallel. HTTP responses are cached in `catalogue/.cache/` for seven days by default. The report in `catalogue/.cache/report.json` lists counts, warnings, conflicts, and files that could not be downloaded or decoded.

| Option | Effect |
|---|---|
| `--only "Amanita phalloides,Boletus edulis"` | Restrict the run by scientific name or French article title |
| `--limit 20` | Process the first 20 species |
| `--dry-run` | Fetch and report without writing the bundle |
| `--refresh` | Ignore the response cache |
| `--ttl-days 3650` | Reuse an older local cache snapshot |
| `--out DIR` | Write the bundle somewhere else |
| `--from-bundle DIR` | Reuse the existing sheets and refresh only their photos |
| `--photo-limit N` | Cap photos per species, up to 10 (default 10) |
| `--photo-size PX` | Maximum side length of the exported images in pixels |
| `--photo-jobs N` | Download up to 4 galleries in parallel (default 1) |

For a real sample of the capped gallery without replacing the app bundle:

```bash
python3 catalogue/tools/sync_catalogue.py \
  --from-bundle app/assets/catalogue \
  --only 'Boletus reticulatus' --out /tmp/shrooom-gallery-preview
```

`--only` and `--limit` require `--out` or `--dry-run`. `--dry-run` still downloads and encodes selected photos to measure their size.

### Adding rich text to an existing bundle

```bash
python3 catalogue/tools/sync_text_formatting.py
```

This replaces the existing `app/assets/catalogue` bundle only after the entire run succeeds. It updates `formattedText` and the index content hash, leaving plaintext, source revisions, species identities and order, edibility, photo metadata, and photo files intact. It neither downloads photos nor reselects species. It reuses a cached title response from `catalogue/.cache/http` only if its revision matches the sheet. Otherwise it requests the saved `oldid`, never the current article. A failed or mismatched revision aborts the write.

| Option | Effect |
|---|---|
| `--from-bundle DIR` | Read this existing bundle instead of `app/assets/catalogue` |
| `--out DIR` | Write elsewhere instead of replacing the input bundle |
| `--cache DIR` | Use HTTP responses from `DIR/http` |
| `--only 'Amanita phalloides,Boletus edulis'` | Select by sheet ID, scientific name, French name, or French article title; requires `--dry-run` or a separate output directory |
| `--dry-run` | Extract and report without writing a bundle |

For a preview with copied photos, not a replacement of the original:

```bash
python3 catalogue/tools/sync_text_formatting.py \
  --only 'Amanita phalloides' --out /tmp/shrooom-rich-text-preview
```

## Adding or removing species

List scientific names, one per line, in `species_include.txt` or `species_exclude.txt`. Included names may use a scientific synonym if that is the name French Wikipedia recognizes. Exclusions use the scientific name on the generated sheet and take precedence. Missing French articles and ineligible ranks are reported during selection.

## Tests

```bash
python3 -m unittest discover -s catalogue/tests
```

Tests run without a network. They cover plaintext and rich text extraction, HTML sanitization, pinned revision requests and cache reuse, non-destructive enrichment and previews, conservative edibility rules and provenance, season and licence filters, and the checked-in bundle contract.
