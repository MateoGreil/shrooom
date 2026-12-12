from __future__ import annotations

import argparse
import io
import json
import sys
import time
from collections import Counter
from dataclasses import dataclass, field
from datetime import datetime, timezone
from pathlib import Path

from PIL import Image

import bundle
import gbif
import rules
import wikihtml
import wikimedia
from http_cache import FetchError, Fetcher
from rules import DEADLY, EDIBLE, POISONOUS, Vote

REPO_ROOT = Path(__file__).resolve().parents[2]
DEFAULT_OUTPUT = REPO_ROOT / "app" / "assets" / "catalogue"
DEFAULT_CACHE = REPO_ROOT / "catalogue" / ".cache"
INCLUDE_FILE = REPO_ROOT / "catalogue" / "species_include.txt"
EXCLUDE_FILE = REPO_ROOT / "catalogue" / "species_exclude.txt"
USER_AGENT = "ShrooomCatalogueSync/0.1 (https://git.greil.fr/mat/shrooom)"

PHOTO_THUMB_WIDTH = 1200
PHOTO_QUALITY = 75
MIN_PHOTO_SIDE = 500
MAX_PHOTO_RATIO = 3

FRENCH_WIKIPEDIA = "fr.wikipedia"
ENGLISH_WIKIPEDIA = "en.wikipedia"
SCOPE_CATEGORIES = {
    "fr": {
        EDIBLE: ["Catégorie:Champignon comestible"],
        POISONOUS: ["Catégorie:Champignon toxique"],
        DEADLY: [],
    },
    "en": {
        EDIBLE: ["Category:Edible fungi"],
        POISONOUS: ["Category:Poisonous fungi"],
        DEADLY: ["Category:Deadly fungi"],
    },
}
WIKIDATA_EDIBILITY = {
    "Q654236": (EDIBLE, None),
    "Q19888517": (EDIBLE, "choice"),
    "Q62102033": (EDIBLE, "requiresCooking"),
    "Q359511": (POISONOUS, None),
    "Q19888591": (DEADLY, None),
    "Q19888537": (None, "caution"),
    "Q19888579": (None, "allergenic"),
}
MYCOMORPHBOX_EDIBILITY = {
    "choice": (EDIBLE, "choice"),
    "edible": (EDIBLE, None),
    "poisonous": (POISONOUS, None),
    "deadly": (DEADLY, None),
    "caution": (None, "caution"),
    "not recommended": (None, "caution"),
    "allergenic": (None, "allergenic"),
}
MYCOMORPHBOX_ECOLOGY = {
    "mycorrhizal": "mycorrhizal",
    "saprotrophic": "saprotrophic",
    "saprophytic": "saprotrophic",
    "parasitic": "parasitic",
}
ROLE_ORDER = ("description", "habitat", "edibility", "lookalikes")


@dataclass
class Candidate:
    qid: str
    entity: dict
    scientific_name: str
    fr_title: str
    en_title: str | None
    votes: list[tuple[str, str]]


@dataclass
class Report:
    selection: Counter = field(default_factory=Counter)
    sheets: Counter = field(default_factory=Counter)
    conflicts: list[dict] = field(default_factory=list)
    unmapped: Counter = field(default_factory=Counter)
    errors: list[str] = field(default_factory=list)


def read_names(path: Path) -> list[str]:
    if not path.exists():
        return []
    lines = path.read_text(encoding="utf-8").splitlines()
    return [line.strip() for line in lines if line.strip() and not line.startswith("#")]


def select_species(fetcher: Fetcher, include_names: list[str], exclude_names: set[str], stats: Counter) -> list[Candidate]:
    votes: dict[str, list[tuple[str, str]]] = {}
    for language, categories in SCOPE_CATEGORIES.items():
        host = wikimedia.WIKIPEDIA_HOSTS[language]
        source_prefix = FRENCH_WIKIPEDIA if language == "fr" else ENGLISH_WIKIPEDIA
        for verdict, names in categories.items():
            for category in names:
                pages = wikimedia.category_pages(fetcher, host, category)
                stats["categoryPages"] += len(pages)
                source = f"{source_prefix}:{category}"
                for qid in wikimedia.page_ids(fetcher, host, pages):
                    votes.setdefault(qid, []).append((source, verdict))

    candidates: dict[str, Candidate] = {}
    for qid, entity in wikimedia.entities(fetcher, list(votes)).items():
        scientific_name = wikimedia.scientific_name(entity)
        if not wikimedia.is_species(entity):
            stats["notASpecies"] += 1
        elif not scientific_name:
            stats["withoutScientificName"] += 1
        elif not wikimedia.sitelink(entity, "frwiki"):
            stats["withoutFrenchArticle"] += 1
        elif scientific_name.casefold() in exclude_names:
            stats["excluded"] += 1
        else:
            candidates[qid] = Candidate(qid, entity, scientific_name, wikimedia.sitelink(entity, "frwiki"),
                                        wikimedia.sitelink(entity, "enwiki"), votes[qid])

    for name in include_names:
        if all(candidate.scientific_name.casefold() != name.casefold() for candidate in candidates.values()):
            _include(fetcher, name, candidates, stats)

    stats["selected"] = len(candidates)
    return sorted(candidates.values(), key=lambda candidate: candidate.scientific_name.casefold())


def _include(fetcher: Fetcher, name: str, candidates: dict[str, Candidate], stats: Counter) -> None:
    for language in ("en", "fr"):
        qids = wikimedia.page_ids(fetcher, wikimedia.WIKIPEDIA_HOSTS[language], [name])
        if qids:
            break
    entity = wikimedia.entities(fetcher, qids[:1]).get(qids[0]) if qids else None
    scientific_name = wikimedia.scientific_name(entity) if entity else None
    if not entity or not wikimedia.is_species(entity) or not wikimedia.sitelink(entity, "frwiki") or not scientific_name:
        stats["unresolvedIncludes"] += 1
        print(f"include skipped (no French Wikipedia article for a species): {name}", file=sys.stderr)
        return
    candidates[qids[0]] = Candidate(qids[0], entity, scientific_name, wikimedia.sitelink(entity, "frwiki"),
                                    wikimedia.sitelink(entity, "enwiki"), [])


def build_sheet(fetcher: Fetcher, candidate: Candidate, report: Report, photo_size: int) -> tuple[dict, bytes | None]:
    warnings: list[str] = []
    taxon = _guarded(warnings, "gbifMatchFailed", None, lambda: gbif.match_species(fetcher, candidate.scientific_name))
    if taxon is None:
        warnings.append("notMatchedInGbif")

    french_page = wikimedia.parse_page(fetcher, "fr", candidate.fr_title)
    english_page = (
        wikimedia.parse_page(fetcher, "en", candidate.en_title, props=("text", "revid", "wikitext"))
        if candidate.en_title
        else None
    )
    if french_page is None:
        warnings.append("frenchArticleUnavailable")

    morph = wikimedia.mycomorphbox(english_page and english_page["wikitext"])
    edibility = rules.merge_edibility(edibility_votes(candidate, morph, report))
    if not edibility["votes"]:
        warnings.append("noEdibilitySource")
    if edibility["conflict"]:
        report.conflicts.append({"species": candidate.scientific_name, "votes": edibility["votes"]})

    text = {"fr": extract_text(french_page, "fr"), "en": extract_text(english_page, "en")}
    if not text["fr"].get("description") and not text["fr"].get("habitat"):
        warnings.append("noFrenchDescription")
    vernacular = _guarded(warnings, "gbifNamesFailed", [], lambda: _vernacular(fetcher, taxon))
    names, aliases = build_names(candidate, vernacular)
    synonyms = _guarded(warnings, "gbifSynonymsFailed", [], lambda: gbif.synonyms(fetcher, taxon["taxonKey"]) if taxon else [])
    accepted = _guarded(warnings, "gbifAcceptedNameFailed", None, lambda: _accepted_name(fetcher, taxon))
    aliases = add_synonyms(aliases, synonyms, accepted)
    season = _guarded(warnings, "gbifSeasonFailed", None, lambda: build_season(fetcher, taxon))
    photo, photo_bytes = _guarded(warnings, "photoLookupFailed", (None, None),
                                  lambda: build_photo(fetcher, candidate, warnings, photo_size))

    sheet = {
        "id": rules.slugify(candidate.scientific_name),
        "scientificName": candidate.scientific_name,
        "scientificNameAuthorship": authorship(taxon),
        "family": taxon["family"] if taxon else None,
        "name": names,
        "aliases": aliases,
        "edibility": edibility,
        "ecology": ecology(morph),
        "season": season,
        "text": text,
        "photo": photo,
        "taxon": {
            "wikidataId": candidate.qid,
            "gbifTaxonKey": taxon["taxonKey"] if taxon else None,
            "gbifStatus": taxon["status"] if taxon else None,
            "gbifAcceptedName": accepted["scientificName"] if accepted else None,
        },
        "sources": {
            "frenchWikipedia": wikipedia_source("fr", french_page),
            "englishWikipedia": wikipedia_source("en", english_page),
        },
        "quality": {"warnings": sorted(set(warnings))},
    }
    report.sheets[f"edibility:{edibility['value']}"] += 1
    report.sheets["withPhoto"] += 1 if photo else 0
    report.sheets["withFrenchDescription"] += 1 if text["fr"].get("description") else 0
    for warning in sorted(set(warnings)):
        report.sheets[f"warning:{warning}"] += 1
    return sheet, photo_bytes


def _guarded(warnings: list[str], failure: str, default, action):
    try:
        return action()
    except FetchError as error:
        warnings.append(failure)
        print(f"  {failure}: {error}", file=sys.stderr)
        return default


def _vernacular(fetcher: Fetcher, taxon: dict | None) -> list[dict]:
    return gbif.vernacular_names(fetcher, taxon["taxonKey"]) if taxon else []


def _accepted_name(fetcher: Fetcher, taxon: dict | None) -> dict | None:
    if not taxon or not taxon["acceptedUsageKey"]:
        return None
    return gbif.accepted_name(fetcher, taxon["acceptedUsageKey"])


def edibility_votes(candidate: Candidate, morph: dict, report: Report) -> list[Vote]:
    votes = [Vote(source, verdict, None, verdict) for source, verdict in candidate.votes]
    for qid in wikimedia.claim_ids(candidate.entity, wikimedia.EDIBILITY):
        verdict, flag = WIKIDATA_EDIBILITY.get(qid, (None, None))
        votes.append(Vote("wikidata:P789", verdict, flag, qid))
        if verdict is None and flag is None:
            report.unmapped[f"wikidata {qid}"] += 1
    for raw in morph.get("howedible", []):
        verdict, flag = MYCOMORPHBOX_EDIBILITY.get(raw, (None, None))
        votes.append(Vote("en.wikipedia:Mycomorphbox", verdict, flag, raw))
        if verdict is None and flag is None:
            report.unmapped[f"mycomorphbox {raw}"] += 1
    return votes


def extract_text(page: dict | None, language: str) -> dict[str, str]:
    if not page or not page["text"]:
        return {}
    texts = {"intro": wikihtml.lead_text(page["text"])}
    texts.update({role: wikihtml.section_text(page["text"], language, role) for role in ROLE_ORDER})
    return {role: text for role, text in texts.items() if text}


def build_names(candidate: Candidate, vernacular: list[dict]) -> tuple[dict[str, str | None], list[str]]:
    taxref: list[str] = []
    other_french: list[str] = []
    for record in vernacular:
        if record["language"] != "fra":
            continue
        pieces = rules.split_name_list(record["name"])
        if "TAXREF" in record["source"].upper():
            taxref.extend(pieces)
        else:
            other_french.extend(pieces)

    scientific = candidate.scientific_name.casefold()
    fr_title = candidate.fr_title if candidate.fr_title.casefold() != scientific else None
    label = wikimedia.label(candidate.entity, "fr")
    ordered = taxref + other_french + [fr_title]
    ordered += wikimedia.common_names(candidate.entity, "fr") + wikimedia.aliases(candidate.entity, "fr")
    ordered += [label] if label and label.casefold() != scientific else []

    french = next((rules.capitalize(name) for name in map(rules.clean_name, ordered) if name), None)
    english = next(
        (name for name in (rules.clean_name(record["name"]) for record in vernacular if record["language"] == "eng") if name),
        None,
    )
    aliases = rules.dedupe([name for name in map(rules.clean_name, ordered) if name and name.casefold() != (french or "").casefold()])
    return {"fr": french, "en": english}, aliases


def add_synonyms(aliases: list[str], synonyms: list[str], accepted: dict | None) -> list[str]:
    extra = list(synonyms)
    if accepted:
        extra.append(accepted["scientificName"])
    return rules.dedupe(aliases + [name for name in map(rules.clean_name, extra) if name])


def authorship(taxon: dict | None) -> str | None:
    if not taxon or not taxon.get("scientificName") or not taxon.get("canonicalName"):
        return None
    authors = taxon["scientificName"].strip()[len(taxon["canonicalName"].strip()) :].strip()
    return authors or None


def ecology(morph: dict) -> list[str]:
    values = [MYCOMORPHBOX_ECOLOGY[value] for value in morph.get("ecologicaltype", []) if value in MYCOMORPHBOX_ECOLOGY]
    return list(dict.fromkeys(values))


def build_season(fetcher: Fetcher, taxon: dict | None) -> dict | None:
    if not taxon:
        return None
    total, counts = gbif.month_counts(fetcher, taxon["taxonKey"], "EUROPE")
    region = "Europe"
    if total < rules.MIN_SEASON_OBSERVATIONS:
        total, counts = gbif.month_counts(fetcher, taxon["taxonKey"], None)
        region = "World"
    months = rules.season_months(counts)
    if not months:
        return None
    return {"months": months, "region": region, "observations": {"total": total, "byMonth": counts}}


def build_photo(fetcher: Fetcher, candidate: Candidate, warnings: list[str], photo_size: int) -> tuple[dict | None, bytes | None]:
    sheet_id = rules.slugify(candidate.scientific_name)
    for title in wikimedia.claim_texts(candidate.entity, wikimedia.IMAGE)[:1]:
        info = wikimedia.image_info(fetcher, _file_title(title), PHOTO_THUMB_WIDTH)
        if is_acceptable_photo(info):
            return photo_credit(info, "wikidata:P18", sheet_id), photo_bytes(fetcher, info, photo_size)
    for image in wikimedia.category_images(fetcher, candidate.scientific_name, PHOTO_THUMB_WIDTH):
        if is_acceptable_photo(image):
            return photo_credit(image, "commons:category", sheet_id), photo_bytes(fetcher, image, photo_size)
    warnings.append("noPhoto")
    return None, None


def _file_title(title: str) -> str:
    return title if title.lower().startswith("file:") else f"File:{title}"


def is_acceptable_photo(info: dict | None) -> bool:
    if not info or not rules.is_allowed_license(info["license"]):
        return False
    if info["mime"] != "image/jpeg" or min(info["width"], info["height"]) < MIN_PHOTO_SIDE:
        return False
    return max(info["width"], info["height"]) / min(info["width"], info["height"]) <= MAX_PHOTO_RATIO


def photo_credit(info: dict, selector: str, sheet_id: str) -> dict:
    return {
        "file": f"photos/{sheet_id}.webp",
        "author": info["author"] or "Unknown author",
        "license": info["license"],
        "licenseUrl": info["licenseUrl"] or None,
        "source": info["pageUrl"],
        "selectedBy": selector,
        "modified": True,
    }


def photo_bytes(fetcher: Fetcher, info: dict, photo_size: int) -> bytes:
    image = Image.open(io.BytesIO(fetcher.get(info["thumbUrl"])))
    image = image.convert("RGB")
    image.thumbnail((photo_size, photo_size), Image.Resampling.LANCZOS)
    output = io.BytesIO()
    image.save(output, "WEBP", quality=PHOTO_QUALITY, method=6)
    return output.getvalue()


def wikipedia_source(language: str, page: dict | None) -> dict | None:
    if not page:
        return None
    return {
        "title": page["title"],
        "url": f"https://{wikimedia.WIKIPEDIA_HOSTS[language]}/w/index.php?oldid={page['revisionId']}",
    }


def filter_candidates(candidates: list[Candidate], only: str | None, limit: int | None) -> list[Candidate]:
    if only:
        wanted = {name.strip().casefold() for name in only.split(",")}
        candidates = [
            candidate for candidate in candidates
            if candidate.scientific_name.casefold() in wanted or candidate.fr_title.casefold() in wanted
        ]
    return candidates[:limit] if limit else candidates


def print_report(report: Report, index: dict, photo_bytes_total: int, sheets_bytes_total: int, elapsed: float) -> None:
    print(f"\n{len(index['species'])} species sheets in {elapsed:.0f} s, content hash {index['contentHash']}")
    print("selection:", dict(sorted(report.selection.items())))
    print("sheets:", dict(sorted(report.sheets.items())))
    print(f"size: sheets {sheets_bytes_total / 1e6:.1f} MB, photos {photo_bytes_total / 1e6:.1f} MB")
    if report.unmapped:
        print("unmapped source values:", dict(report.unmapped))
    for conflict in report.conflicts:
        votes = ", ".join(f"{vote['value']} ({vote['source']})" for vote in conflict["votes"])
        print(f"CONFLICT {conflict['species']}: {votes}")
    for error in report.errors:
        print(f"ERROR {error}")


def run(args: argparse.Namespace) -> dict:
    started = time.monotonic()
    fetcher = Fetcher(str(args.cache / "http"), USER_AGENT, args.ttl_days * 86400, refresh=args.refresh)
    report = Report()
    exclude = {name.casefold() for name in read_names(args.exclude)}
    candidates = filter_candidates(select_species(fetcher, read_names(args.include), exclude, report.selection), args.only, args.limit)

    sheets: list[dict] = []
    photos: dict[str, bytes] = {}
    sheet_ids: set[str] = set()
    for position, candidate in enumerate(candidates, start=1):
        print(f"[{position}/{len(candidates)}] {candidate.scientific_name}", file=sys.stderr)
        try:
            sheet, photo_bytes = build_sheet(fetcher, candidate, report, args.photo_size)
        except FetchError as error:
            report.errors.append(f"{candidate.scientific_name}: {error}")
            print(f"  ERROR {candidate.scientific_name}: {error}", file=sys.stderr)
            continue
        if sheet["id"] in sheet_ids:
            report.errors.append(f"{candidate.scientific_name}: duplicate id {sheet['id']}")
            continue
        sheet_ids.add(sheet["id"])
        sheets.append(sheet)
        if photo_bytes:
            photos[sheet["id"]] = photo_bytes

    generated_on = datetime.now(timezone.utc).date().isoformat()
    if args.dry_run:
        index = {"species": [bundle.index_entry(sheet) for sheet in sheets], "contentHash": "dry-run"}
    else:
        index = bundle.write_bundle(args.out, sheets, photos, generated_on)
    photo_bytes_total = sum(len(data) for data in photos.values())
    sheets_bytes_total = sum(len(json.dumps(sheet, ensure_ascii=False)) for sheet in sheets)
    report_path = args.cache / "report.json"
    report_path.parent.mkdir(parents=True, exist_ok=True)
    report_path.write_text(json.dumps({
        "generatedOn": generated_on,
        "selection": dict(report.selection),
        "sheets": dict(report.sheets),
        "conflicts": report.conflicts,
        "unmapped": dict(report.unmapped),
        "errors": report.errors,
    }, ensure_ascii=False, indent=1), encoding="utf-8")
    print_report(report, index, photo_bytes_total, sheets_bytes_total, time.monotonic() - started)
    return index


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Build the Shrooom species catalogue from open sources.")
    parser.add_argument("--out", type=Path, default=DEFAULT_OUTPUT)
    parser.add_argument("--cache", type=Path, default=DEFAULT_CACHE)
    parser.add_argument("--include", type=Path, default=INCLUDE_FILE)
    parser.add_argument("--exclude", type=Path, default=EXCLUDE_FILE)
    parser.add_argument("--only", help="comma-separated scientific or French names")
    parser.add_argument("--limit", type=int)
    parser.add_argument("--refresh", action="store_true", help="ignore the HTTP cache")
    parser.add_argument("--dry-run", action="store_true", help="fetch and report without writing the bundle")
    parser.add_argument("--ttl-days", type=int, default=7)
    parser.add_argument("--photo-size", type=int, default=800)
    return parser.parse_args(argv)


if __name__ == "__main__":
    run(parse_args())
