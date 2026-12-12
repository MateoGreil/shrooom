# Species catalogue

The species sheets shipped inside the app, in `app/assets/catalogue/`. Nothing here is written by hand: a sync script builds every sheet from open sources, and the result is reviewed as a normal diff before a release.

## Sources

| Sheet field | Source | Licence |
|---|---|---|
| Description, habitat, edibility text, lookalikes | Wikipedia sections, French first, English as fallback | CC BY-SA 4.0 |
| Edibility value (edible / poisonous / deadly) | English Wikipedia infobox (`Mycomorphbox`), cross-checked with Wikidata (`P789`) and with the Wikipedia categories used to select species | CC BY-SA 4.0, CC0 |
| Ecology (mycorrhizal, saprotrophic, parasitic) | English Wikipedia infobox | CC BY-SA 4.0 |
| Season | GBIF observations by month, in Europe (worldwide when Europe has too few records) | CC0 |
| Scientific name, synonyms, family | Wikidata, GBIF | CC0, CC BY 4.0 |
| French and English names | Taxref (MNHN) and Catalogue of Life through GBIF, then Wikidata and the French Wikipedia title | CC BY 4.0, CC0 |
| Photo | Wikimedia Commons: the Wikidata main image, otherwise the first suitable file in the species category | Per photo, listed on each sheet |

Species come from the Wikipedia categories *Champignon comestible*, *Champignon toxique* (French), *Edible fungi*, *Poisonous fungi* and *Deadly fungi* (English). A species is kept only if it is a taxon at species or subspecies rank and has a French Wikipedia article.

## Edibility rules

The edibility value is what the structured sources agree on, or the most severe verdict when they do not: deadly, then poisonous, then edible. Text is never used to decide it.

- One source saying deadly is enough: deadly always wins.
- Deadly and poisonous together is not a disagreement.
- A source saying edible and another saying poisonous, with no deadly, give `disputed`. It usually means edible once cooked and toxic when raw, or edible for some people only. The sheet lists every vote so the app can explain the disagreement.
- With no structured source, the value is `unknown`. It is never guessed.
- `flags` carries nuances that do not change the value: `requiresCooking`, `caution`, `allergenic`, `choice`.

The catalogue is not a mycologist's opinion. The app must show the source of each sheet, the licence notice stored in `catalogue.json`, and a general warning.

## Output

```
app/assets/catalogue/
├── catalogue.json     # index: licence notice, sources, one short entry per species
├── species/<id>.json  # one sheet per species
└── photos/<id>.webp   # one photo per species, longest side 800 px
```

The index holds what lists and search need: names, aliases, edibility, ecology, season months. A sheet holds the text in French and in English: an `intro` taken from the lead of the article, plus a `description`, `habitat`, `edibility` and `lookalikes` text when the article has the matching sections. It also gives the address of the exact Wikipedia revision each text was taken from, the photo credit, and quality warnings.

The species `id` is derived from the scientific name. If a species is renamed, add its old id to the app's migration rather than relying on ids never to change.

## Running the sync

Requirements: Python 3.10 or later, and Pillow (`pip install pillow`).

```bash
python3 catalogue/tools/sync_catalogue.py
```

The first run takes about 20 minutes for 370 species and caches every response in `catalogue/.cache/` for 7 days, so a run made from a warm cache takes about half a minute. The summary printed at the end lists the selection counts, the warnings, and every species whose sources disagree.

| Option | Effect |
|---|---|
| `--only "Amanita phalloides,Boletus edulis"` | Restrict the run to these scientific or French names |
| `--limit 20` | Process the first 20 species |
| `--dry-run` | Fetch and report without writing the bundle |
| `--refresh` | Ignore the response cache |
| `--out DIR` | Write the bundle somewhere else |

## Adding or removing species

List scientific names, one per line, in `species_include.txt` or `species_exclude.txt`. An included species must have a French Wikipedia article; species that only have an English one are skipped and reported in the summary.

## Tests

```bash
python3 -m unittest discover -s catalogue/tests
```

They cover the rules that matter for safety and for the text: the edibility merge, the season, the licence filter, the section extraction and the infobox parsing. They need no network.

## Using another source

The sheet format is the contract with the app, not any of the sources above. A new source only has to produce the same sheet dictionary and index entries; the bundle writer stays unchanged. The `sources` block on each sheet tells the app where its content came from.
