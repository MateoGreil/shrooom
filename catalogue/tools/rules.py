from __future__ import annotations

import re
import unicodedata
from dataclasses import dataclass

EDIBLE = "edible"
POISONOUS = "poisonous"
DEADLY = "deadly"
DISPUTED = "disputed"
UNKNOWN = "unknown"
SEVERITY = {UNKNOWN: 0, EDIBLE: 1, POISONOUS: 2, DEADLY: 3}

LICENSE_PATTERN = re.compile(r"^(cc[ -]by(?:[ -]sa)?( \d\.\d)?|cc0( \d\.\d)?|public domain)( [a-z]+)?$", re.IGNORECASE)
AUTHOR_RULES = [
    (re.compile(r"^no machine-readable (?:author|source) provided\. (.+?) assumed \(based on copyright claims\)", re.IGNORECASE), r"\1"),
    (re.compile(r"^[^:]{3,80} : (.+?) derivative work: (.+)$"), r"\1; modified by \2"),
    (re.compile(r"^this image was created by user (.+?) at mushroom observer.*$", re.IGNORECASE | re.DOTALL), r"\1 (Mushroom Observer)"),
    (re.compile(r"^the original uploader was (.+?) at (.+? wikipedia)\s*\.?(?:\s*\( original text: [^)]*\))?", re.IGNORECASE), r"\1 (\2)"),
    (re.compile(r"^photo by (.+?)\.(?:\s.*)?$", re.IGNORECASE), r"\1"),
]
AUTHOR_TALK_LINK = re.compile(r"\s*\(\s*talk\s*\)", re.IGNORECASE)
AUTHOR_TRAILING_LICENSE = re.compile(r"\s*(?:cc[ -]?by.*|public domain.*|copyright.*)$", re.IGNORECASE)
MAX_AUTHOR_LENGTH = 150
MIN_SEASON_OBSERVATIONS = 30
SEASON_SHARE_OF_PEAK = 0.1


@dataclass(frozen=True)
class Vote:
    source: str
    verdict: str | None
    flag: str | None
    raw: str


def merge_edibility(votes: list[Vote]) -> dict:
    verdicts = sorted({vote.verdict for vote in votes if vote.verdict}, key=SEVERITY.get)
    harmful = POISONOUS in verdicts or DEADLY in verdicts
    if DEADLY in verdicts:
        value = DEADLY
    elif EDIBLE in verdicts and harmful:
        value = DISPUTED
    else:
        value = verdicts[-1] if verdicts else UNKNOWN
    return {
        "value": value,
        "conflict": EDIBLE in verdicts and harmful,
        "flags": sorted({vote.flag for vote in votes if vote.flag}),
        "votes": [{"source": vote.source, "value": vote.verdict or vote.raw} for vote in votes],
    }


def season_months(counts: list[int]) -> list[int]:
    total = sum(counts)
    if total < MIN_SEASON_OBSERVATIONS:
        return []
    peak = max(counts)
    return [month for month, count in enumerate(counts, start=1) if count >= peak * SEASON_SHARE_OF_PEAK]


def is_allowed_license(short_name: str | None) -> bool:
    return bool(short_name and LICENSE_PATTERN.match(short_name.strip()))


def slugify(name: str) -> str:
    normalized = unicodedata.normalize("NFKD", name)
    ascii_only = "".join(char for char in normalized if not unicodedata.combining(char)).lower()
    return "-".join(part for part in re.split(r"[^a-z0-9]+", ascii_only) if part)


def clean_name(value: str | None) -> str | None:
    if not value:
        return None
    name = re.sub(r"\s+", " ", value).strip(" ,;")
    return name or None


def capitalize(name: str) -> str:
    return name[:1].upper() + name[1:]


def clean_author(value: str) -> str:
    author = clean_name(value) or ""
    for pattern, replacement in AUTHOR_RULES:
        if pattern.search(author):
            author = pattern.sub(replacement, author, count=1)
            break
    author = AUTHOR_TRAILING_LICENSE.sub("", AUTHOR_TALK_LINK.sub("", author))
    author = re.sub(r"\{\{\{\d+\}\}\}", "Unnamed contributor", author)
    author = re.sub(r"\s+([.;,])", r"\1", re.sub(r"\s{2,}", " ", author)).strip(" .;,")
    if len(author) > MAX_AUTHOR_LENGTH:
        author = author[:MAX_AUTHOR_LENGTH].rstrip(" .;,") + "…"
    return author


def split_name_list(value: str) -> list[str]:
    return [part for part in (clean_name(piece) for piece in value.split(",")) if part]


def dedupe(values: list[str]) -> list[str]:
    seen: set[str] = set()
    unique = []
    for value in values:
        key = value.casefold()
        if key not in seen:
            seen.add(key)
            unique.append(value)
    return unique
