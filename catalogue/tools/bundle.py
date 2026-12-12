from __future__ import annotations

import hashlib
import json
import shutil
from pathlib import Path

from toxicity import ARS_URL, MNHN_URL

SCHEMA_VERSION = 1
LICENSE = {
    "name": "CC BY-SA 4.0",
    "url": "https://creativecommons.org/licenses/by-sa/4.0/",
    "notice": {
        "fr": "Les textes des fiches sont adaptés de Wikipédia en français et redistribués sous la même licence. "
              "Les noms proviennent de TAXREF (MNHN), de GBIF, de Wikidata et de Wikipédia en français. "
              "Le Muséum national d’Histoire naturelle et l’ARS Normandie documentent les risques mortels de certaines espèces. "
              "Les photos gardent leur propre licence, indiquée sur chaque fiche.",
    },
}
SOURCES = [
    {"id": "fr.wikipedia", "name": "Wikipédia en français", "license": "CC BY-SA 4.0", "url": "https://fr.wikipedia.org"},
    {"id": "wikidata", "name": "Wikidata", "license": "CC0", "url": "https://www.wikidata.org"},
    {"id": "mnhn", "name": "Muséum national d’Histoire naturelle", "license": "Référence documentaire", "url": MNHN_URL},
    {"id": "ars-normandie", "name": "Agence régionale de santé Normandie", "license": "Référence documentaire", "url": ARS_URL},
    {"id": "commons.wikimedia.org", "name": "Wikimedia Commons", "license": "Indiquée pour chaque photo", "url": "https://commons.wikimedia.org"},
    {"id": "gbif", "name": "GBIF (TAXREF, Catalogue of Life)", "license": "CC BY 4.0", "url": "https://www.gbif.org"},
]


def index_entry(sheet: dict) -> dict:
    return {
        "id": sheet["id"],
        "scientificName": sheet["scientificName"],
        "name": sheet["name"],
        "aliases": sheet["aliases"],
        "edibility": sheet["edibility"]["value"],
        "ecology": sheet["ecology"],
        "season": sheet["season"]["months"] if sheet["season"] else [],
        "photo": sheet["photo"]["file"] if sheet["photo"] else None,
        "sheet": f"species/{sheet['id']}.json",
    }


def write_bundle(output_dir: Path, sheets: list[dict], photos: dict[str, bytes], generated_on: str) -> dict:
    species_dir = output_dir / "species"
    photos_dir = output_dir / "photos"
    for directory in (species_dir, photos_dir):
        if directory.exists():
            shutil.rmtree(directory)
        directory.mkdir(parents=True)

    digest = hashlib.sha256()
    entries = []
    for sheet in sheets:
        sheet_text = json.dumps(sheet, ensure_ascii=False, indent=1) + "\n"
        (species_dir / f"{sheet['id']}.json").write_text(sheet_text, encoding="utf-8")
        digest.update(sheet_text.encode("utf-8"))
        if sheet["id"] in photos:
            (photos_dir / f"{sheet['id']}.webp").write_bytes(photos[sheet["id"]])
        entries.append(index_entry(sheet))

    index = {
        "schemaVersion": SCHEMA_VERSION,
        "generatedOn": generated_on,
        "contentHash": digest.hexdigest()[:12],
        "license": LICENSE,
        "sources": SOURCES,
        "species": entries,
    }
    (output_dir / "catalogue.json").write_text(json.dumps(index, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    return index
