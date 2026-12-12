from __future__ import annotations

import re
import urllib.parse

from http_cache import Fetcher, NotFoundError
from rules import clean_author
from wikihtml import strip_tags

TAXON_NAME = "P225"
TAXON_RANK = "P105"
IMAGE = "P18"
EDIBILITY = "P789"
COMMON_NAME = "P1843"
INSTANCE_OF = "P31"
SPECIES_RANKS = {"Q7432", "Q68947"}
TAXON = "Q16521"

WIKIPEDIA_HOSTS = {"fr": "fr.wikipedia.org", "en": "en.wikipedia.org"}
WIKIDATA_HOST = "www.wikidata.org"
COMMONS_HOST = "commons.wikimedia.org"
COMMONS_URL = "https://commons.wikimedia.org/wiki/"
MAX_TITLES_PER_QUERY = 50

MYCOMORPHBOX = re.compile(r"\{\{\s*mycomorphbox\b", re.IGNORECASE)
MYCOMORPHBOX_FIELD = re.compile(r"\|\s*(\w+)\s*=\s*([^\n|]*)")


def chunks(items: list, size: int) -> list[list]:
    return [items[start : start + size] for start in range(0, len(items), size)]


def api_url(host: str, **params) -> str:
    params = {"format": "json", "formatversion": "2", **params}
    return f"https://{host}/w/api.php?" + urllib.parse.urlencode(params)


def get(fetcher: Fetcher, host: str, **params) -> dict:
    return fetcher.get_json(api_url(host, **params))


def list_all(fetcher: Fetcher, host: str, list_name: str, **params) -> list[dict]:
    results = []
    continuation = {}
    while True:
        data = get(fetcher, host, **params, **continuation)
        results.extend(data.get("query", {}).get(list_name, []))
        if "continue" not in data:
            return results
        continuation = data["continue"]


def category_pages(fetcher: Fetcher, host: str, category: str) -> list[str]:
    members = list_all(fetcher, host, "categorymembers", action="query", list="categorymembers",
                       cmtitle=category, cmlimit="500", cmtype="page")
    return [member["title"] for member in members if member.get("ns") == 0]


def page_ids(fetcher: Fetcher, host: str, titles: list[str]) -> list[str]:
    ids: list[str] = []
    for batch in chunks(titles, MAX_TITLES_PER_QUERY):
        data = get(fetcher, host, action="query", titles="|".join(batch), prop="pageprops",
                   ppprop="wikibase_item", redirects=1)
        for page in data.get("query", {}).get("pages", []):
            qid = page.get("pageprops", {}).get("wikibase_item")
            if qid and qid not in ids:
                ids.append(qid)
    return ids


def parse_page(fetcher: Fetcher, language: str, title: str, props: tuple[str, ...] = ("text", "revid")) -> dict | None:
    try:
        data = get(fetcher, WIKIPEDIA_HOSTS[language], action="parse", page=title,
                   prop="|".join(props), redirects=1, disabletoc=1, disableeditsection=1)
    except NotFoundError:
        return None
    if "error" in data:
        return None
    parsed = data["parse"]
    return {
        "title": parsed["title"],
        "revisionId": parsed["revid"],
        "text": parsed.get("text"),
        "wikitext": parsed.get("wikitext"),
    }


def entities(fetcher: Fetcher, qids: list[str]) -> dict[str, dict]:
    result: dict[str, dict] = {}
    for batch in chunks(qids, MAX_TITLES_PER_QUERY):
        data = get(fetcher, WIKIDATA_HOST, action="wbgetentities", ids="|".join(batch),
                   props="labels|aliases|claims|sitelinks", languages="fr|en")
        for qid, entity in data.get("entities", {}).items():
            if "missing" not in entity:
                result[qid] = entity
    return result


def claim_values(entity: dict, property_id: str) -> list:
    return [claim["mainsnak"].get("datavalue", {}).get("value")
            for claim in entity.get("claims", {}).get(property_id, [])]


def claim_ids(entity: dict, property_id: str) -> list[str]:
    return [value["id"] for value in claim_values(entity, property_id)
            if isinstance(value, dict) and "id" in value]


def claim_texts(entity: dict, property_id: str) -> list[str]:
    return [value for value in claim_values(entity, property_id) if isinstance(value, str)]


def common_names(entity: dict, language: str) -> list[str]:
    return [value["text"] for value in claim_values(entity, COMMON_NAME)
            if isinstance(value, dict) and value.get("language") == language]


def label(entity: dict, language: str) -> str | None:
    value = entity.get("labels", {}).get(language, {}).get("value")
    return value.strip() if value else None


def aliases(entity: dict, language: str) -> list[str]:
    return [alias["value"] for alias in entity.get("aliases", {}).get(language, [])]


def sitelink(entity: dict, site: str) -> str | None:
    return entity.get("sitelinks", {}).get(site, {}).get("title")


def scientific_name(entity: dict) -> str | None:
    names = claim_texts(entity, TAXON_NAME)
    if names:
        return names[0].strip()
    title = sitelink(entity, "enwiki")
    return title.split(" (")[0].strip() if title else None


def is_species(entity: dict) -> bool:
    ranks = set(claim_ids(entity, TAXON_RANK))
    if ranks:
        return bool(ranks & SPECIES_RANKS)
    return TAXON in claim_ids(entity, INSTANCE_OF)


def mycomorphbox(wikitext: str | None) -> dict[str, list[str]]:
    text = wikitext or ""
    match = MYCOMORPHBOX.search(text)
    if not match:
        return {}
    fields: dict[str, list[str]] = {}
    for key, value in MYCOMORPHBOX_FIELD.findall(_template_body(text, match.end())):
        value = value.strip()
        if value:
            fields.setdefault(key.lower().rstrip("2"), []).append(value.lower())
    return fields


def _template_body(text: str, start: int) -> str:
    depth = 2
    position = start
    while position < len(text) - 1:
        pair = text[position : position + 2]
        if pair == "{{":
            depth += 2
            position += 2
        elif pair == "}}":
            depth -= 2
            if depth == 0:
                return text[start:position]
            position += 2
        else:
            position += 1
    return text[start:]


def image_info(fetcher: Fetcher, title: str, thumb_width: int) -> dict | None:
    try:
        data = get(fetcher, COMMONS_HOST, action="query", titles=title, prop="imageinfo",
                   iiprop="url|size|mime|extmetadata", iiurlwidth=str(thumb_width))
    except NotFoundError:
        return None
    pages = data.get("query", {}).get("pages", [])
    if not pages or "imageinfo" not in pages[0]:
        return None
    return _image_summary(pages[0])


def category_images(fetcher: Fetcher, category_name: str, thumb_width: int, limit: int = 50) -> list[dict]:
    data = get(fetcher, COMMONS_HOST, action="query", titles=f"Category:{category_name}",
               redirects=1, prop="categoryinfo")
    pages = data.get("query", {}).get("pages", [])
    if not pages or pages[0].get("missing"):
        return []
    data = get(fetcher, COMMONS_HOST, action="query", generator="categorymembers",
               gcmtitle=pages[0]["title"], gcmtype="file", gcmlimit=str(limit),
               prop="imageinfo", iiprop="url|size|mime|extmetadata", iiurlwidth=str(thumb_width))
    return [_image_summary(page) for page in data.get("query", {}).get("pages", [])
            if "imageinfo" in page]


def _image_summary(page: dict) -> dict:
    info = page["imageinfo"][0]
    metadata = info.get("extmetadata", {})

    def metadata_text(key: str) -> str:
        return strip_tags(str(metadata.get(key, {}).get("value") or ""))

    return {
        "title": page["title"],
        "url": info["url"],
        "thumbUrl": info.get("thumburl") or info["url"],
        "width": info["width"],
        "height": info["height"],
        "mime": info.get("mime"),
        "license": metadata_text("LicenseShortName"),
        "licenseUrl": metadata_text("LicenseUrl"),
        "author": clean_author(metadata_text("Artist") or metadata_text("Credit")),
        "pageUrl": info.get("descriptionurl") or COMMONS_URL + page["title"].replace(" ", "_"),
    }
