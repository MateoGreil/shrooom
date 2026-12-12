from __future__ import annotations

import hashlib
import io
import re
from collections.abc import Iterator
from dataclasses import dataclass, field
from pathlib import Path

from PIL import Image, ImageOps

import rules
import wikimedia
from http_cache import FetchError, Fetcher

MAX_PHOTOS_PER_SPECIES = 10
PHOTO_THUMB_WIDTH = 640
PHOTO_QUALITY = 75
SIGNATURE_SIZE = 9
MAX_GRADIENT_DIFFERENCE = 24
MAX_AVERAGE_COLOR_DIFFERENCE = 2
MAX_ASPECT_RATIO_DIFFERENCE = 0.08
MIN_PHOTO_SIDE = 256
MAX_PHOTO_RATIO = 4
PHOTO_MIME_TYPES = {"image/jpeg", "image/png", "image/webp"}


@dataclass
class GalleryResult:
    credits: list[dict] = field(default_factory=list)
    failures: list[str] = field(default_factory=list)
    duplicates: int = 0


@dataclass(frozen=True)
class VisualSignature:
    aspect_ratio: float
    gradients: int
    colors: bytes

    def resembles(self, other: VisualSignature) -> bool:
        ratio = self.aspect_ratio / other.aspect_ratio
        return (
            abs(ratio - 1) <= MAX_ASPECT_RATIO_DIFFERENCE
            and (self.gradients ^ other.gradients).bit_count() <= MAX_GRADIENT_DIFFERENCE
            and sum(abs(a - b) for a, b in zip(self.colors, other.colors))
            <= MAX_AVERAGE_COLOR_DIFFERENCE * len(self.colors)
        )

@dataclass(frozen=True)
class PreparedPhoto:
    payload: bytes
    signatures: tuple[VisualSignature, ...]


def visual_signatures(image: Image.Image) -> tuple[VisualSignature, ...]:
    reduced = image.convert("RGB").resize((SIGNATURE_SIZE, SIGNATURE_SIZE), Image.Resampling.LANCZOS)
    aspect_ratio = image.width / image.height
    clockwise = Image.Transpose.ROTATE_270
    variants = []
    for _ in range(4):
        variants.append(_visual_signature(reduced, aspect_ratio))
        variants.append(_visual_signature(ImageOps.mirror(reduced), aspect_ratio))
        reduced = reduced.transpose(clockwise)
        aspect_ratio = 1 / aspect_ratio
    return tuple(variants)


def _visual_signature(image: Image.Image, aspect_ratio: float) -> VisualSignature:
    brightness = image.convert("L").tobytes()
    width = image.width
    gradients = 0
    for y in range(width - 1):
        for x in range(width - 1):
            offset = y * width + x
            value = brightness[offset]
            gradients = (gradients << 1) | (value > brightness[offset + 1])
            gradients = (gradients << 1) | (value > brightness[offset + width])
    return VisualSignature(aspect_ratio, gradients, image.tobytes())


class GalleryDuplicates:
    def __init__(self) -> None:
        self._hashes: set[bytes] = set()
        self._signatures: list[VisualSignature] = []

    def add(self, photo: PreparedPhoto) -> bool:
        checksum = hashlib.sha256(photo.payload).digest()
        if checksum in self._hashes or (
            photo.signatures and any(photo.signatures[0].resembles(signature) for signature in self._signatures)
        ):
            return False
        self._hashes.add(checksum)
        self._signatures.extend(photo.signatures)
        return True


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


def prepare_photo(fetcher: Fetcher, info: dict, photo_size: int) -> PreparedPhoto:
    data = fetcher.get(info["thumbUrl"])
    with Image.open(io.BytesIO(data)) as original:
        image = ImageOps.exif_transpose(original).convert("RGB")
    image.thumbnail((photo_size, photo_size), Image.Resampling.LANCZOS)
    output = io.BytesIO()
    image.save(output, "WEBP", quality=PHOTO_QUALITY, method=4)
    return PreparedPhoto(output.getvalue(), visual_signatures(image))


def download_gallery(
    fetcher: Fetcher,
    sheet_id: str,
    scientific_name: str,
    entity: dict,
    staging: Path,
    photo_size: int,
    limit: int = MAX_PHOTOS_PER_SPECIES,
) -> GalleryResult:
    if not 1 <= limit <= MAX_PHOTOS_PER_SPECIES:
        raise ValueError(f"A gallery must contain at most {MAX_PHOTOS_PER_SPECIES} photos")
    result = GalleryResult()
    duplicates = GalleryDuplicates()
    for selector, info in eligible_photos(fetcher, scientific_name, entity):
        try:
            photo = prepare_photo(fetcher, info, photo_size)
        except (FetchError, OSError, Image.DecompressionBombError) as error:
            result.failures.append(f"{sheet_id}: {info['pageUrl']}: {error}")
            continue
        if not duplicates.add(photo):
            result.duplicates += 1
            continue
        suffix = f"-{info['pageId']}" if result.credits else ""
        file = f"photos/{sheet_id}{suffix}.webp"
        (staging / file).write_bytes(photo.payload)
        result.credits.append(photo_credit(info, selector, file))
        if len(result.credits) == limit:
            break
    return result
