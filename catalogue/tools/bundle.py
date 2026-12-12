from __future__ import annotations

import hashlib
import json
from pathlib import Path

from toxicity import ARS_URL, MNHN_URL

REPO_ROOT = Path(__file__).resolve().parents[2]
DEFAULT_OUTPUT = REPO_ROOT / "app" / "assets" / "catalogue"
DEFAULT_CACHE = REPO_ROOT / "catalogue" / ".cache"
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


def read_index(bundle_dir: Path) -> dict:
    index = json.loads((bundle_dir / "catalogue.json").read_text(encoding="utf-8"))
    if index["schemaVersion"] != SCHEMA_VERSION:
        raise ValueError("Unsupported catalogue schema")
    return index


def read_sheets(bundle_dir: Path, *, index: dict | None = None) -> list[dict]:
    index = read_index(bundle_dir) if index is None else index
    return [json.loads((bundle_dir / entry["sheet"]).read_text(encoding="utf-8")) for entry in index["species"]]


def write_bundle(staging: Path, sheets: list[dict], generated_on: str, *, source_index: dict | None = None) -> dict:
    species_dir = staging / "species"
    species_dir.mkdir()
    digest = hashlib.sha256()
    original_entries = {entry["id"]: entry for entry in source_index["species"]} if source_index is not None else {}
    entries = []
    for sheet in sheets:
        sheet_text = json.dumps(sheet, ensure_ascii=False, indent=1) + "\n"
        (species_dir / f"{sheet['id']}.json").write_text(sheet_text, encoding="utf-8")
        digest.update(sheet_text.encode("utf-8"))
        entries.append(original_entries[sheet["id"]] if source_index is not None else index_entry(sheet))

    content_hash = digest.hexdigest()[:12]
    index = {
        "schemaVersion": SCHEMA_VERSION,
        "generatedOn": generated_on,
        "contentHash": content_hash,
        "license": LICENSE,
        "sources": SOURCES,
        "species": entries,
    } if source_index is None else {**source_index, "contentHash": content_hash, "species": entries}
    (staging / "catalogue.json").write_text(json.dumps(index, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    return index


def replace_bundle(staging: Path, output_dir: Path) -> None:
    previous = staging.parent / "previous"
    if output_dir.exists():
        unexpected = set(path.name for path in output_dir.iterdir()) - {"catalogue.json", "species", "photos"}
        if unexpected:
            raise ValueError(f"Refusing to replace non-catalogue files in {output_dir}")
        output_dir.rename(previous)
    try:
        staging.rename(output_dir)
    except OSError:
        if previous.exists():
            previous.rename(output_dir)
        raise
