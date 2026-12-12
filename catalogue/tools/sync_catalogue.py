from __future__ import annotations

import argparse
import json
import re
import sys
import time
from collections import Counter
from collections.abc import Iterator
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass, field
from datetime import datetime, timezone
from pathlib import Path
from tempfile import TemporaryDirectory

import bundle
import gallery
import gbif
import rules
import toxicity
import wikiformat
import wikihtml
import wikimedia
from bundle import DEFAULT_CACHE, DEFAULT_OUTPUT, REPO_ROOT
from http_cache import USER_AGENT, FetchError, Fetcher
from rules import DEADLY, EDIBLE, POISONOUS, Vote

INCLUDE_FILE = REPO_ROOT / "catalogue" / "species_include.txt"
EXCLUDE_FILE = REPO_ROOT / "catalogue" / "species_exclude.txt"
MAX_PHOTO_JOBS = 4

FRENCH_WIKIPEDIA = "fr.wikipedia"
SCOPE_CATEGORIES = {
    "Catégorie:Champignon comestible": EDIBLE,
    "Catégorie:Champignon toxique": POISONOUS,
}
WIKIDATA_EDIBILITY = {
    "Q654236": (EDIBLE, None),
    "Q19888517": (EDIBLE, "choice"),
    "Q62102033": (EDIBLE, "requiresCooking"),
    "Q359511": (POISONOUS, None),
    "Q19888591": (DEADLY, None),
    "Q19888537": (None, "caution"),
    "Q19888579": (None, "allergenic"),
    "Q4317894": (None, "caution"),
    "Q1169875": (None, "caution"),
    "Q1686195": (None, None),
}
ROLE_ORDER = ("description", "habitat", "edibility", "lookalikes")
ARS_WITHOUT_FRENCH_ARTICLE = {"lepiota felina", "lepiota grangei", "lepiota pseudohelveola"}


@dataclass
class Candidate:
    qid: str
    entity: dict
    scientific_name: str
    fr_title: str
    category_votes: list[tuple[str, str]]
    mnhn_lethal: bool = False
    ars_lethal: bool = False


@dataclass
class Report:
    selection: Counter = field(default_factory=Counter)
    sheets: Counter = field(default_factory=Counter)
    conflicts: list[dict] = field(default_factory=list)
    unmapped: Counter = field(default_factory=Counter)
    errors: list[str] = field(default_factory=list)
    photo_errors: list[str] = field(default_factory=list)


def read_names(path: Path) -> list[str]:
    if not path.exists():
        return []
    lines = path.read_text(encoding="utf-8").splitlines()
    return [line.strip() for line in lines if line.strip() and not line.startswith("#")]


def select_species(
    fetcher: Fetcher, include_names: list[str], exclude_names: set[str], stats: Counter,
) -> tuple[list[Candidate], set[str]]:
    votes: dict[str, list[tuple[str, str]]] = {}
    for category, verdict in SCOPE_CATEGORIES.items():
        pages = wikimedia.category_pages(fetcher, category)
        if not pages:
            raise FetchError(f"Empty safety category: {category}")
        stats["categoryPages"] += len(pages)
        for qid in wikimedia.page_ids(fetcher, pages):
            votes.setdefault(qid, []).append((f"{FRENCH_WIKIPEDIA}:{category}", verdict))

    included = wikimedia.page_ids(fetcher, include_names)
    stats["unresolvedIncludes"] = len(include_names) - len(included)
    if stats["unresolvedIncludes"]:
        print(f"Some names in {INCLUDE_FILE.name} have no distinct French Wikipedia article.", file=sys.stderr)
    mnhn_names = toxicity.mnhn_lethal_names(fetcher)
    mnhn_ids = set(wikimedia.page_ids(fetcher, mnhn_names))
    if len(mnhn_ids) != len(mnhn_names):
        raise FetchError(f"Incomplete French Wikipedia mapping for the MNHN lethal taxa: {len(mnhn_ids)}/{len(mnhn_names)}")
    ars_names = toxicity.ars_lethal_names(fetcher)
    ars_ids: set[str] = set()
    for name in sorted(ars_names):
        matches = wikimedia.page_ids(fetcher, [name])
        if not matches and name not in ARS_WITHOUT_FRENCH_ARTICLE:
            raise FetchError(f"No distinct French article for ARS lethal taxon: {name}")
        if not matches:
            stats["arsWithoutFrenchArticle"] += 1
        ars_ids.update(matches)
    stats["mnhnTaxa"] = len(mnhn_ids)
    stats["arsTaxa"] = len(ars_names)
    lethal_in_scope = mnhn_ids | ars_ids

    candidates = []
    scope_qids = list(dict.fromkeys([*votes, *included, *sorted(lethal_in_scope)]))
    for qid, entity in wikimedia.entities(fetcher, scope_qids).items():
        scientific_name = wikimedia.scientific_name(entity)
        fr_title = wikimedia.sitelink(entity, "frwiki")
        if not wikimedia.is_species(entity):
            stats["notASpecies"] += 1
        elif not scientific_name:
            stats["withoutScientificName"] += 1
        elif not fr_title:
            stats["withoutFrenchArticle"] += 1
        elif scientific_name.casefold() in exclude_names:
            stats["excluded"] += 1
        else:
            candidates.append(Candidate(qid, entity, scientific_name, fr_title, votes.get(qid, []),
                                        mnhn_lethal=qid in mnhn_ids, ars_lethal=qid in ars_ids))

    if missing := lethal_in_scope - {candidate.qid for candidate in candidates}:
        raise FetchError(f"Recognised lethal taxa filtered from the catalogue: {sorted(missing)}")
    stats["selected"] = len(candidates)
    ordered = sorted(candidates, key=lambda candidate: candidate.scientific_name.casefold())
    return ordered, ars_names


def build_sheet(fetcher: Fetcher, candidate: Candidate, report: Report, ars_names: set[str]) -> tuple[dict, list[str]]:
    warnings: list[str] = []
    taxon = _guarded(warnings, "gbifMatchFailed", None, lambda: gbif.match_species(fetcher, candidate.scientific_name))
    if taxon is None:
        warnings.append("notMatchedInGbif")

    french_page = wikimedia.parse_page(fetcher, candidate.fr_title)
    if french_page is None:
        raise FetchError(f"Article français indisponible : {candidate.fr_title}")

    vernacular = _guarded(warnings, "gbifNamesFailed", [], lambda: _vernacular(fetcher, taxon))
    synonyms = _guarded(warnings, "gbifSynonymsFailed", [], lambda: gbif.synonyms(fetcher, taxon["taxonKey"]) if taxon else [])
    accepted = _guarded(warnings, "gbifAcceptedNameFailed", None, lambda: _accepted_name(fetcher, taxon))
    ars_lethal = candidate.ars_lethal or any(
        name.casefold() in ars_names for name in [candidate.scientific_name, *synonyms]
    )
    edibility = rules.merge_edibility(edibility_votes(candidate, french_page, report, ars_lethal))
    if not edibility["votes"]:
        warnings.append("noEdibilitySource")
    if edibility["conflict"]:
        report.conflicts.append({"species": candidate.scientific_name, "votes": edibility["votes"]})

    text = {"fr": extract_text(french_page)}
    if not text["fr"].get("description") and not text["fr"].get("habitat"):
        warnings.append("noFrenchDescription")
    scientific_names = {candidate.scientific_name.casefold()}
    scientific_names |= {name.casefold() for name in synonyms}
    if accepted:
        scientific_names.add(accepted["scientificName"].casefold())
        if accepted.get("canonicalName"):
            scientific_names.add(accepted["canonicalName"].casefold())
    names, aliases, candidates = build_names(
        candidate, vernacular, scientific_names, taxon["genus"] if taxon else None,
    )
    aliases = add_synonyms(aliases, synonyms, accepted)
    season = _guarded(warnings, "gbifSeasonFailed", None, lambda: build_season(fetcher, taxon))

    sheet = {
        "id": rules.slugify(candidate.scientific_name),
        "scientificName": candidate.scientific_name,
        "scientificNameAuthorship": authorship(taxon),
        "family": taxon["family"] if taxon else None,
        "name": names,
        "aliases": aliases,
        "edibility": edibility,
        "ecology": [],
        "season": season,
        "text": text,
        "formattedText": {"fr": extract_formatted_text(french_page)},
        "taxon": {
            "wikidataId": candidate.qid,
            "gbifTaxonKey": taxon["taxonKey"] if taxon else None,
            "gbifStatus": taxon["status"] if taxon else None,
            "gbifAcceptedName": accepted["scientificName"] if accepted else None,
        },
        "sources": {
            "frenchWikipedia": wikipedia_source(french_page),
        },
        "quality": {"warnings": sorted(set(warnings))},
    }
    report.sheets[f"edibility:{edibility['value']}"] += 1
    report.sheets["withFrenchDescription"] += 1 if text["fr"].get("description") else 0
    return sheet, candidates


def _guarded(warnings: list[str], failure: str, default, action):
    try:
        return action()
    except FetchError as error:
        warnings.append(failure)
        print(f"  {failure}: {error}", file=sys.stderr)
        return default


def _vernacular(fetcher: Fetcher, taxon: dict | None) -> list[dict]:
    return gbif.vernacular_names(fetcher, taxon["usageKey"]) if taxon else []


def _accepted_name(fetcher: Fetcher, taxon: dict | None) -> dict | None:
    if not taxon or not taxon["acceptedUsageKey"]:
        return None
    return gbif.accepted_name(fetcher, taxon["acceptedUsageKey"])


def edibility_votes(
    candidate: Candidate, french_page: dict | None, report: Report, ars_lethal: bool,
) -> list[Vote]:
    votes = [Vote(source, verdict, None, verdict, affirmative=False) for source, verdict in candidate.category_votes]
    if candidate.mnhn_lethal:
        votes.append(Vote("mnhn", DEADLY, None, DEADLY, references=(toxicity.MNHN_URL,)))
    if ars_lethal:
        votes.append(Vote("ars-normandie", DEADLY, None, DEADLY, references=(toxicity.ARS_URL,)))

    article = french_page and french_page["text"]
    if article:
        passages = [wikihtml.lead_text(article) or "", *wikihtml.role_sections(article, "edibility")]
        verdict, flags = toxicity.article_indications(passages, candidate.scientific_name, candidate.fr_title)
        source = f"{FRENCH_WIKIPEDIA}:article"
        references = (wikipedia_source(french_page)["url"],)
        if verdict:
            votes.append(Vote(source, verdict, None, verdict, references=references))
        votes.extend(Vote(source, None, flag, flag, references=references) for flag in sorted(flags))

    has_french_edible_category = any(verdict == EDIBLE for _, verdict in candidate.category_votes)
    votes.extend(wikidata_edibility(candidate.entity, bool(article) and has_french_edible_category, report))
    return votes


def wikidata_edibility(entity: dict, can_confirm_edible: bool, report: Report) -> list[Vote]:
    if not wikimedia.is_species(entity):
        return []
    votes = []
    statements = wikimedia.active_statements(entity, wikimedia.EDIBILITY)
    has_preferred = any(statement.get("rank") == "preferred" for statement in statements)
    for statement in statements:
        value = wikimedia.statement_value(statement)
        rank = statement.get("rank")
        if not isinstance(value, dict) or not value.get("id") or rank not in {"preferred", "normal"}:
            continue
        qid = value["id"]
        verdict, flag = WIKIDATA_EDIBILITY.get(qid, (None, None))
        if qid not in WIKIDATA_EDIBILITY:
            report.unmapped[f"wikidata {qid}"] += 1
            continue
        references = wikimedia.reference_hashes(statement)
        if not references:
            if verdict in {POISONOUS, DEADLY}:
                report.sheets["unverifiedP789Warnings"] += 1
                votes.append(Vote("wikidata:P789", verdict, "caution", qid, False,
                                  statement=statement.get("id"), rank=rank))
            elif flag in rules.EDIBILITY_PRECAUTIONS:
                report.sheets["unverifiedP789Warnings"] += 1
                votes.append(Vote("wikidata:P789", None, flag, qid, False,
                                  statement=statement.get("id"), rank=rank))
            else:
                report.sheets["ignoredP789WithoutIndependentReference"] += 1
            continue
        qualified = bool(statement.get("qualifiers"))
        if qualified and verdict == EDIBLE and flag not in rules.EDIBILITY_PRECAUTIONS:
            flag = "caution"
        affirmative = can_confirm_edible and not qualified and (rank == "preferred" or not has_preferred)
        votes.append(Vote("wikidata:P789", verdict, flag, qid, affirmative, references, statement.get("id"), rank))
    return votes


def extract_text(page: dict | None) -> dict[str, str]:
    if not page or not page["text"]:
        return {}
    texts = {"intro": wikihtml.lead_text(page["text"])}
    texts.update({role: wikihtml.section_text(page["text"], role) for role in ROLE_ORDER})
    return {role: text for role, text in texts.items() if text}


def extract_formatted_text(page: dict | None) -> dict[str, str]:
    if not page or not page["text"]:
        return {}
    return wikiformat.extract(page["text"], page["title"], wikipedia_source(page)["url"])


SCIENTIFIC_NAME_FORM = re.compile(r"\b(?:var|subsp|f|fo)\.|\u00d7", re.IGNORECASE)
TRAILING_ARTICLE = re.compile(r"\s*\((?:le|la|les|l)\s?\)\s*$", re.IGNORECASE)


def _common_candidates(ordered: list[str], scientific_names: set[str], genus: str | None) -> list[str]:
    genus_prefix = f"{genus.casefold()} " if genus else None
    candidates = []
    for value in ordered:
        name = TRAILING_ARTICLE.sub("", value).strip()
        if not name or SCIENTIFIC_NAME_FORM.search(name) or name.casefold() in scientific_names:
            continue
        if genus_prefix and name.casefold().startswith(genus_prefix):
            continue
        candidates.append(rules.capitalize(rules.clean_name(name)))
    return rules.dedupe(candidates)


def build_names(
    candidate: Candidate,
    vernacular: list[dict],
    scientific_names: set[str],
    genus: str | None = None,
) -> tuple[dict[str, str | None], list[str], list[str]]:
    taxref: list[str] = []
    other_french: list[str] = []
    for record in vernacular:
        if record["language"] not in {"fr", "fra"}:
            continue
        pieces = rules.split_name_list(record["name"])
        if "TAXREF" in record["source"].upper():
            taxref.extend(pieces)
        else:
            other_french.extend(pieces)

    label = wikimedia.label(candidate.entity, "fr")
    ordered = taxref + other_french + [candidate.fr_title]
    ordered += wikimedia.common_names(candidate.entity, "fr") + wikimedia.aliases(candidate.entity, "fr")
    ordered += [label] if label else []

    candidates = _common_candidates(ordered, scientific_names, genus)
    french = candidates[0] if candidates else None
    aliases = [name for name in candidates if name.casefold() != (french or "").casefold()]
    return {"fr": french}, aliases, candidates


def resolve_shared_names(sheets: list[dict], candidates_by_id: dict[str, list[str]]) -> None:
    chosen = {sheet["id"]: sheet["name"]["fr"] for sheet in sheets if sheet["name"]["fr"]}
    used = [name.casefold() for name in chosen.values()]
    for sheet in sheets:
        current = sheet["name"]["fr"]
        if not current or used.count(current.casefold()) < 2:
            continue
        alternatives = [
            name
            for name in candidates_by_id.get(sheet["id"], [])
            if name.casefold() != current.casefold() and name.casefold() not in used
        ]
        multiword = [name for name in alternatives if len(name.split()) > 1] or alternatives
        if not multiword:
            continue
        replacement = multiword[0]
        sheet["name"]["fr"] = replacement
        used.remove(current.casefold())
        used.append(replacement.casefold())
        sheet["aliases"] = rules.dedupe(
            [
                name
                for name in [current, *sheet["aliases"]]
                if name.casefold() != replacement.casefold()
            ]
        )
        print(
            f"  {sheet['scientificName']}: « {current} » partagé, remplacé par « {replacement} »",
            file=sys.stderr,
        )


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


def wikipedia_source(page: dict | None) -> dict | None:
    if not page:
        return None
    return {
        "title": page["title"],
        "url": f"https://{wikimedia.FRENCH_WIKIPEDIA_HOST}/w/index.php?oldid={page['revisionId']}",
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


def targets(fetcher: Fetcher, args: argparse.Namespace, report: Report) -> Iterator[tuple[dict, dict, list[str]]]:
    if args.from_bundle:
        sheets = bundle.read_sheets(args.from_bundle)
        if args.only:
            wanted = {name.strip().casefold() for name in args.only.split(",")}
            sheets = [sheet for sheet in sheets if wanted.intersection({
                sheet["scientificName"].casefold(),
                (sheet["name"]["fr"] or "").casefold(),
            })]
        if args.limit:
            sheets = sheets[: args.limit]
        report.selection["selected"] = len(sheets)
        entities = wikidata_entities(fetcher, sheets, report)
        for sheet in sheets:
            qid = sheet["taxon"]["wikidataId"]
            if qid not in entities:
                report.errors.append(f"Missing Wikidata item {qid} for {sheet['id']}")
            else:
                yield sheet, entities[qid], []
        return
    exclude = {name.casefold() for name in read_names(args.exclude)}
    selected, ars_names = select_species(fetcher, read_names(args.include), exclude, report.selection)
    for candidate in filter_candidates(selected, args.only, args.limit):
        try:
            sheet, candidates = build_sheet(fetcher, candidate, report, ars_names)
        except FetchError as error:
            report.errors.append(f"{candidate.scientific_name}: {error}")
        else:
            yield sheet, candidate.entity, candidates


def wikidata_entities(fetcher: Fetcher, sheets: list[dict], report: Report) -> dict[str, dict]:
    entities = wikimedia.entities(fetcher, [sheet["taxon"]["wikidataId"] for sheet in sheets])
    if len(entities) != len(sheets):
        raise FetchError("Incomplete Wikidata response for the bundled species")
    return entities


def attach_gallery(sheet: dict, result: gallery.GalleryResult, report: Report) -> None:
    credits = result.credits
    sheet["photos"] = credits
    sheet["photo"] = credits[0] if credits else None
    warnings = set(sheet["quality"]["warnings"]) - {"noPhoto", "photoLookupFailed", "photoDownloadFailed"}
    if not credits:
        warnings.add("noPhoto")
    if result.failures:
        warnings.add("photoDownloadFailed")
    sheet["quality"]["warnings"] = sorted(warnings)
    report.sheets["photos"] += len(credits)
    report.sheets["duplicatePhotosSkipped"] += result.duplicates
    report.sheets["withPhoto"] += bool(credits)
    report.sheets["withGallery"] += len(credits) > 1
    report.photo_errors.extend(result.failures)
    for warning in warnings:
        report.sheets[f"warning:{warning}"] += 1


def write_report(report: Report, args: argparse.Namespace, generated_on: str) -> None:
    report_path = args.cache / "report.json"
    report_path.parent.mkdir(parents=True, exist_ok=True)
    report_path.write_text(json.dumps({
        "generatedOn": generated_on,
        "selection": dict(report.selection),
        "sheets": dict(report.sheets),
        "conflicts": report.conflicts,
        "unmapped": dict(report.unmapped),
        "errors": report.errors,
        "photoErrors": report.photo_errors,
    }, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")


def load_excluded_titles(path: Path) -> frozenset[str]:
    if not path.exists():
        return frozenset()
    lines = path.read_text(encoding="utf-8").splitlines()
    return frozenset(line.strip().casefold() for line in lines if line.strip() and not line.startswith("#"))


def collect_galleries(fetcher: Fetcher, args: argparse.Namespace, report: Report, staging: Path) -> list[dict]:
    selected: dict[str, tuple[dict, dict]] = {}
    candidates_by_id: dict[str, list[str]] = {}
    for sheet, entity, candidates in targets(fetcher, args, report):
        sheet_id = sheet["id"]
        if sheet_id in selected:
            report.errors.append(f"{sheet['scientificName']}: duplicate id {sheet_id}")
        else:
            selected[sheet_id] = (sheet, entity)
            candidates_by_id[sheet_id] = candidates
    resolve_shared_names([sheet for sheet, _ in selected.values()], candidates_by_id)
    taxa = gallery.CatalogTaxa.build(
        [sheet["scientificName"] for sheet, _ in selected.values()],
        load_excluded_titles(REPO_ROOT / "catalogue" / "photo_exclude.txt"),
    )

    def load(target: tuple[dict, dict]) -> tuple[dict, gallery.GalleryResult | FetchError]:
        sheet, entity = target
        try:
            return sheet, gallery.download_gallery(
                fetcher, sheet["id"], sheet["scientificName"], entity,
                staging, args.photo_size, args.photo_limit, taxa,
            )
        except FetchError as error:
            return sheet, error

    sheets = []
    with ThreadPoolExecutor(max_workers=args.photo_jobs) as workers:
        for position, (sheet, result) in enumerate(workers.map(load, selected.values()), start=1):
            name = sheet["scientificName"]
            if isinstance(result, FetchError):
                report.errors.append(f"{name}: {result}")
                continue
            attach_gallery(sheet, result, report)
            sheets.append(sheet)
            print(f"[{position}/{len(selected)}] {name}: {len(result.credits)} photos", file=sys.stderr)
    return sheets


SEVERITY = {"edible": 0, "unknown": 1, "disputed": 2, "poisonous": 3, "deadly": 4}


def check_safety_regression(previous: Path | None, sheets: list[dict], allowed: set[str]) -> list[str]:
    if previous is None or not (previous / "catalogue.json").is_file():
        return []
    old = {
        entry["id"]: entry["edibility"]
        for entry in json.loads((previous / "catalogue.json").read_text(encoding="utf-8"))["species"]
    }
    new = {sheet["id"]: sheet["edibility"]["value"] for sheet in sheets}
    regressions = []
    for species, old_value in old.items():
        if species in allowed:
            continue
        new_value = new.get(species)
        if new_value is None:
            regressions.append(f"{species}: disparu du catalogue (était {old_value})")
        elif SEVERITY[new_value] < SEVERITY[old_value]:
            regressions.append(f"{species}: {old_value} -> {new_value}")
    return regressions


def run(args: argparse.Namespace) -> dict:
    started = time.monotonic()
    fetcher = Fetcher(str(args.cache / "http"), USER_AGENT, args.ttl_days * 86400, refresh=args.refresh)
    report = Report()
    if not args.dry_run:
        args.out.parent.mkdir(parents=True, exist_ok=True)
        unexpected = bundle.unexpected_files(args.out)
        if unexpected:
            raise SystemExit(f"Refusing to replace non-catalogue files in {args.out}: {sorted(unexpected)}")
    with TemporaryDirectory(prefix=".catalogue-", dir=None if args.dry_run else args.out.parent) as temp:
        staging = Path(temp) / "bundle"
        (staging / "photos").mkdir(parents=True)
        sheets = collect_galleries(fetcher, args, report, staging)

        generated_on = datetime.now(timezone.utc).date().isoformat()
        previous = None if args.only or args.limit else DEFAULT_OUTPUT
        regressions = check_safety_regression(previous, sheets, args.allow_safety_regression)
        for regression in regressions:
            report.errors.append(f"safety regression: {regression}")
            print(f"  SAFETY REGRESSION {regression}", file=sys.stderr)
        write_report(report, args, generated_on)
        photo_bytes_total = sum(path.stat().st_size for path in (staging / "photos").iterdir())
        sheets_bytes_total = sum(len(json.dumps(sheet, ensure_ascii=False)) for sheet in sheets)
        if args.dry_run or report.errors or not sheets:
            index = {"species": [bundle.index_entry(sheet) for sheet in sheets], "contentHash": "not written"}
        else:
            index = bundle.write_bundle(staging, sheets, generated_on)
            bundle.replace_bundle(staging, args.out)
        print_report(report, index, photo_bytes_total, sheets_bytes_total, time.monotonic() - started)
        if report.photo_errors:
            print(f"{len(report.photo_errors)} files could not be downloaded or decoded: {args.cache / 'report.json'}")
        if report.errors or not sheets:
            raise SystemExit("No bundle replaced; check the sync report.")
        return index


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Build the Shrooom species catalogue from open sources.")
    parser.add_argument("--out", type=Path)
    parser.add_argument("--from-bundle", type=Path, help="refresh only photos using the species in an existing bundle")
    parser.add_argument("--cache", type=Path, default=DEFAULT_CACHE)
    parser.add_argument("--include", type=Path, default=INCLUDE_FILE)
    parser.add_argument("--exclude", type=Path, default=EXCLUDE_FILE)
    parser.add_argument("--only", help="comma-separated scientific or French names")
    parser.add_argument("--limit", type=int)
    parser.add_argument("--refresh", action="store_true", help="ignore the HTTP cache")
    parser.add_argument("--dry-run", action="store_true", help="fetch and report without writing the bundle")
    parser.add_argument("--ttl-days", type=int, default=7)
    parser.add_argument("--photo-size", type=positive_integer, default=512)
    parser.add_argument("--photo-limit", type=positive_integer, default=gallery.MAX_PHOTOS_PER_SPECIES,
                        help="maximum photos per species, up to 10 (default 10)")
    parser.add_argument("--photo-jobs", type=positive_integer, default=1,
                        help="parallel gallery downloads, up to 4 (default 1)")
    parser.add_argument("--allow-safety-regression", default="",
                        help="comma-separated species ids allowed to regress or disappear")
    args = parser.parse_args(argv)
    if args.photo_limit > gallery.MAX_PHOTOS_PER_SPECIES:
        parser.error(f"--photo-limit cannot exceed {gallery.MAX_PHOTOS_PER_SPECIES}")
    if args.photo_jobs > MAX_PHOTO_JOBS:
        parser.error(f"--photo-jobs cannot exceed {MAX_PHOTO_JOBS}")
    args.allow_safety_regression = {name.strip().casefold() for name in args.allow_safety_regression.split(",") if name.strip()}
    if (args.only or args.limit) and not args.dry_run:
        if not args.out or args.out.resolve() == DEFAULT_OUTPUT.resolve():
            parser.error("sample selection requires a separate --out or --dry-run")
    args.out = args.out or DEFAULT_OUTPUT
    return args


def positive_integer(value: str) -> int:
    number = int(value)
    if number < 1:
        raise argparse.ArgumentTypeError("expected a positive integer")
    return number


if __name__ == "__main__":
    run(parse_args())
