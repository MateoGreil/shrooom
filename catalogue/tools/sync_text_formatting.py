from __future__ import annotations

import argparse
import re
import shutil
from pathlib import Path
from tempfile import TemporaryDirectory
from urllib.parse import parse_qs, urlsplit

import bundle
import wikiformat
import wikimedia
from http_cache import USER_AGENT, FetchError, Fetcher


def _pinned_revision(url: str) -> int:
    link = urlsplit(url)
    revisions = parse_qs(link.query).get("oldid", [])
    if (link.scheme == "https" and link.netloc == wikimedia.FRENCH_WIKIPEDIA_HOST and link.path == "/w/index.php"
            and len(revisions) == 1 and re.fullmatch(r"[1-9][0-9]*", revisions[0])):
        return int(revisions[0])
    raise ValueError(f"Not a pinned French Wikipedia revision: {url}")


def _format_sheet(fetcher: Fetcher, sheet: dict) -> dict:
    source = sheet["sources"]["frenchWikipedia"]
    rich = {}
    if source is not None:
        revision_id = _pinned_revision(source["url"])
        page = wikimedia.parse_pinned_page(fetcher, source["title"], revision_id)
        revision_url = f"https://{wikimedia.FRENCH_WIKIPEDIA_HOST}/w/index.php?oldid={revision_id}"
        rich = wikiformat.extract(page["text"], page["title"], revision_url)
    return {**sheet, "formattedText": {"fr": rich}}


def _matches(sheet: dict, wanted: set[str]) -> bool:
    source = sheet["sources"]["frenchWikipedia"] or {}
    names = (sheet["id"], sheet["scientificName"], sheet["name"]["fr"], source.get("title"))
    return any(name and name.casefold() in wanted for name in names)


def _copy_photos(source: Path, staging: Path, sheets: list[dict], preview: bool) -> None:
    if not preview and (source / "photos").is_dir():
        shutil.copytree(source / "photos", staging / "photos")
        return
    (staging / "photos").mkdir()
    for sheet in sheets:
        credits = sheet.get("photos", [sheet["photo"]] if sheet["photo"] else [])
        for credit in credits:
            photo = Path(credit["file"])
            if photo.parent != Path("photos"):
                raise ValueError(f"Unexpected catalogue photo path: {photo}")
            shutil.copy2(source / photo, staging / photo)


def run(args: argparse.Namespace) -> dict | None:
    index = bundle.read_index(args.from_bundle)
    sheets = bundle.read_sheets(args.from_bundle, index=index)
    if args.only:
        wanted = {name.strip().casefold() for name in args.only.split(",")}
        sheets = [sheet for sheet in sheets if _matches(sheet, wanted)]
    if not sheets:
        raise ValueError("No species selected")

    fetcher = Fetcher(str(args.cache / "http"), USER_AGENT, None)
    formatted = [_format_sheet(fetcher, sheet) for sheet in sheets]
    nonempty = sum(bool(sheet["formattedText"]["fr"]) for sheet in formatted)
    print(f"Formatted French Wikipedia excerpts for {nonempty}/{len(sheets)} sheets.")
    if args.dry_run:
        return None

    args.out.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(prefix=".catalogue-format-", dir=args.out.parent) as temp:
        staging = Path(temp) / "bundle"
        staging.mkdir()
        _copy_photos(args.from_bundle, staging, sheets, bool(args.only))
        result = bundle.write_bundle(staging, formatted, index["generatedOn"], source_index=index)
        bundle.replace_bundle(staging, args.out)
    print(f"Wrote {args.out} (content hash {result['contentHash']}).")
    return result


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Enrich only formattedText from an existing catalogue's pinned French Wikipedia revisions.")
    parser.add_argument("--from-bundle", type=Path, default=bundle.DEFAULT_OUTPUT, help="input bundle (default: app/assets/catalogue)")
    parser.add_argument("--out", type=Path, help="output bundle (default: replace the input bundle)")
    parser.add_argument("--cache", type=Path, default=bundle.DEFAULT_CACHE, help="HTTP cache parent directory (default: catalogue/.cache)")
    parser.add_argument("--only", help="comma-separated sheet IDs, scientific names, French names, or article titles")
    parser.add_argument("--dry-run", action="store_true", help="fetch and extract without writing the bundle")
    args = parser.parse_args(argv)
    args.from_bundle = args.from_bundle.resolve()
    args.out = (args.out or args.from_bundle).resolve()
    if args.only is not None and not any(name.strip() for name in args.only.split(",")):
        parser.error("--only requires at least one species")
    if not args.dry_run:
        if args.only and args.out in {args.from_bundle, bundle.DEFAULT_OUTPUT.resolve()}:
            parser.error("--only requires --dry-run or a separate --out directory")
        if args.out in args.from_bundle.parents or args.from_bundle in args.out.parents:
            parser.error("the input and output bundles cannot contain one another")
    return args


if __name__ == "__main__":
    try:
        run(parse_args())
    except (FetchError, OSError, ValueError) as error:
        raise SystemExit(f"No bundle replaced: {error}") from error
