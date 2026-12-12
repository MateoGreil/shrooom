from __future__ import annotations

import io
import re
from collections.abc import Iterator
from dataclasses import dataclass, field
from pathlib import Path

from PIL import Image, ImageOps

import rules
import wikimedia
from http_cache import FetchError, Fetcher

PHOTO_THUMB_WIDTH = 640
PHOTO_QUALITY = 75
MIN_PHOTO_SIDE = 256
MAX_PHOTO_RATIO = 4
PHOTO_MIME_TYPES = {"image/jpeg", "image/png", "image/webp"}


@dataclass
class GalleryResult:
    credits: list[dict] = field(default_factory=list)
    failures: list[str] = field(default_factory=list)


def _file_title(value: str) -> str:
    return value if value.lower().startswith("file:") else f"File:{value}"


def _primary_files(entity: dict) -> list[str]:
    statements = wikimedia.active_statements(entity, wikimedia.IMAGE)
    ordered = sorted(statements, key=lambda item: item.get("rank") != "preferred")
    return list(dict.fromkeys(
        _file_title(image) for item in ordered
        if isinstance(image := wikimedia.statement_value(item), str)
    ))


def _categories(scientific_name: str, entity: dict) -> list[str]:
    values = [*wikimedia.claim_texts(entity, wikimedia.COMMONS_CATEGORY), scientific_name]
    return list(dict.fromkeys(f"Category:{value.removeprefix('Category:').replace('_', ' ')}" for value in values))


def is_acceptable_photo(info: dict | None) -> bool:
    if not info or not rules.is_allowed_license(info["license"]):
        return False
    if re.match(r"cc[ -]by", info["license"], re.IGNORECASE):
        author = info["author"].casefold()
        if not author or author.startswith("contributeur anonyme") or author in {"own work", "moi-même", "travail personnel"}:
            return False
    short_side = min(info["width"], info["height"])
    if info["mime"] not in PHOTO_MIME_TYPES or short_side < MIN_PHOTO_SIDE:
        return False
    return max(info["width"], info["height"]) / short_side <= MAX_PHOTO_RATIO


def candidates(fetcher: Fetcher, scientific_name: str, entity: dict) -> Iterator[tuple[str, dict]]:
    for title in _primary_files(entity):
        info = wikimedia.image_info(fetcher, title, PHOTO_THUMB_WIDTH)
        if info:
            yield "wikidata:P18", info
    for category in _categories(scientific_name, entity):
        for info in wikimedia.category_images(fetcher, category, PHOTO_THUMB_WIDTH):
            yield "commons:category", info


def eligible_photos(fetcher: Fetcher, scientific_name: str, entity: dict) -> Iterator[tuple[str, dict]]:
    file_ids: set[int] = set()
    hashes: set[str] = set()
    for selector, info in candidates(fetcher, scientific_name, entity):
        if not is_acceptable_photo(info):
            continue
        file_id = info["pageId"]
        checksum = info.get("sha1")
        if file_id in file_ids or (checksum and checksum in hashes):
            continue
        file_ids.add(file_id)
        if checksum:
            hashes.add(checksum)
        yield selector, info


def photo_credit(info: dict, selector: str, file: str) -> dict:
    return {
        "file": file,
        "author": info["author"] or "Auteur inconnu",
        "license": "Domaine public" if info["license"].lower() == "public domain" else info["license"],
        "licenseUrl": re.sub(r"/deed\.[\w-]+$", "/deed.fr", info["licenseUrl"]) if info["licenseUrl"] else None,
        "source": info["pageUrl"],
        "selectedBy": selector,
        "modified": True,
    }


def photo_bytes(fetcher: Fetcher, info: dict, photo_size: int) -> bytes:
    data = fetcher.get(info["thumbUrl"])
    with Image.open(io.BytesIO(data)) as original:
        image = ImageOps.exif_transpose(original).convert("RGB")
    image.thumbnail((photo_size, photo_size), Image.Resampling.LANCZOS)
    output = io.BytesIO()
    image.save(output, "WEBP", quality=PHOTO_QUALITY, method=4)
    return output.getvalue()


def download_gallery(
    fetcher: Fetcher,
    sheet_id: str,
    scientific_name: str,
    entity: dict,
    staging: Path,
    photo_size: int,
    limit: int | None,
) -> GalleryResult:
    result = GalleryResult()
    for selector, info in eligible_photos(fetcher, scientific_name, entity):
        try:
            payload = photo_bytes(fetcher, info, photo_size)
        except (FetchError, OSError, Image.DecompressionBombError) as error:
            result.failures.append(f"{sheet_id}: {info['pageUrl']}: {error}")
            continue
        suffix = f"-{info['pageId']}" if result.credits else ""
        file = f"photos/{sheet_id}{suffix}.webp"
        (staging / file).write_bytes(payload)
        result.credits.append(photo_credit(info, selector, file))
        if limit is not None and len(result.credits) == limit:
            break
    return result
