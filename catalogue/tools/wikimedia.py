from __future__ import annotations

import urllib.parse
from collections.abc import Iterator

from http_cache import FetchError, Fetcher, NotFoundError
from rules import clean_author
from wikihtml import strip_tags

TAXON_NAME = "P225"
TAXON_RANK = "P105"
IMAGE = "P18"
COMMONS_CATEGORY = "P373"
EDIBILITY = "P789"
COMMON_NAME = "P1843"
SPECIES_RANKS = {"Q7432", "Q68947"}

FRENCH_WIKIPEDIA_HOST = "fr.wikipedia.org"
WIKIDATA_HOST = "www.wikidata.org"
COMMONS_HOST = "commons.wikimedia.org"
COMMONS_URL = "https://commons.wikimedia.org/wiki/"
MAX_TITLES_PER_QUERY = 50
COMMONS_IMAGE_BATCH = 50


def chunks(items: list, size: int) -> list[list]:
    return [items[start : start + size] for start in range(0, len(items), size)]


def api_url(host: str, **params) -> str:
    params = {"format": "json", "formatversion": "2", **params}
    return f"https://{host}/w/api.php?" + urllib.parse.urlencode(params)


def _get(fetcher: Fetcher, url: str) -> dict:
    data = fetcher.get_json(url)
    if not isinstance(data, dict) or not data:
        raise FetchError(f"Empty or invalid Wikimedia response: {url}")
    if "error" in data:
        raise FetchError(f"Wikimedia API error {data['error']!r}: {url}")
    return data


def get(fetcher: Fetcher, host: str, **params) -> dict:
    return _get(fetcher, api_url(host, **params))


def _query_records(data: dict, key: str) -> list[dict]:
    query = data.get("query")
    records = query.get(key) if isinstance(query, dict) else None
    if not isinstance(records, list) or any(not isinstance(record, dict) for record in records):
        raise FetchError(f"Wikimedia query did not return a valid {key} list")
    return records


def list_all(fetcher: Fetcher, host: str, list_name: str, **params) -> list[dict]:
    results = []
    continuation = {}
    seen = set()
    while True:
        data = get(fetcher, host, **params, **continuation)
        results.extend(_query_records(data, list_name))
        if "continue" not in data:
            return results
        continuation = data["continue"]
        if (not isinstance(continuation, dict) or not continuation or continuation.keys() & params.keys()
                or any(not isinstance(value, (str, int)) for value in continuation.values())):
            raise FetchError(f"Wikimedia {host}: invalid continuation for {list_name}")
        token = tuple(sorted(continuation.items()))
        if token in seen:
            raise FetchError(f"Wikimedia {host}: repeated continuation for {list_name}")
        seen.add(token)


def category_pages(fetcher: Fetcher, category: str) -> list[str]:
    members = list_all(fetcher, FRENCH_WIKIPEDIA_HOST, "categorymembers", action="query", list="categorymembers",
                       cmtitle=category, cmlimit="500", cmtype="page")
    return [member["title"] for member in members if member.get("ns") == 0]


def page_ids(fetcher: Fetcher, titles: list[str]) -> list[str]:
    ids: list[str] = []
    for batch in chunks(titles, MAX_TITLES_PER_QUERY):
        data = get(fetcher, FRENCH_WIKIPEDIA_HOST, action="query", titles="|".join(batch), prop="pageprops",
                   ppprop="wikibase_item", redirects=1)
        pages = _query_records(data, "pages")
        if not pages:
            raise FetchError("French Wikipedia returned no pages for a title query")
        for page in pages:
            properties = page.get("pageprops", {})
            if not isinstance(properties, dict):
                raise FetchError("French Wikipedia returned invalid page properties")
            qid = properties.get("wikibase_item")
            if qid and qid not in ids:
                ids.append(qid)
    return ids


def _parse_title_url(title: str) -> str:
    return api_url(FRENCH_WIKIPEDIA_HOST, action="parse", page=title,
                   prop="text|revid", redirects=1, disabletoc=1, disableeditsection=1)


def _parsed_page(data: dict | list | None) -> dict | None:
    parsed = data.get("parse") if isinstance(data, dict) and "error" not in data else None
    if not isinstance(parsed, dict):
        return None
    title, revision, text = parsed.get("title"), parsed.get("revid"), parsed.get("text")
    if (not isinstance(title, str) or not title.strip() or type(revision) is not int or revision <= 0
            or not isinstance(text, str) or not text.strip()):
        return None
    return {"title": title, "revisionId": revision, "text": text}


def parse_page(fetcher: Fetcher, title: str) -> dict:
    if page := _parsed_page(_get(fetcher, _parse_title_url(title))):
        return page
    raise FetchError(f"French Wikipedia did not return a valid article ({title})")


def _page_at_revision(data: dict | list | None, revision_id: int) -> dict | None:
    page = _parsed_page(data)
    return page if page is not None and page["revisionId"] == revision_id else None


def parse_pinned_page(fetcher: Fetcher, title: str, revision_id: int) -> dict:
    if cached := _page_at_revision(fetcher.get_cached_json(_parse_title_url(title)), revision_id):
        return cached
    data = get(fetcher, FRENCH_WIKIPEDIA_HOST, action="parse", oldid=revision_id,
               prop="text|revid", disabletoc=1, disableeditsection=1)
    if page := _page_at_revision(data, revision_id):
        return page
    raise FetchError(f"French Wikipedia did not return revision {revision_id} ({title})")


def entities(fetcher: Fetcher, qids: list[str]) -> dict[str, dict]:
    result: dict[str, dict] = {}
    for batch in chunks(qids, MAX_TITLES_PER_QUERY):
        data = get(fetcher, WIKIDATA_HOST, action="wbgetentities", ids="|".join(batch),
                   props="labels|aliases|claims|sitelinks", languages="fr", sitefilter="frwiki")
        records = data.get("entities")
        if not isinstance(records, dict) or not records:
            raise FetchError("Wikidata did not return entities for an ID query")
        for qid, entity in records.items():
            if not isinstance(entity, dict) or not entity:
                raise FetchError(f"Wikidata returned an invalid entity ({qid})")
            if "missing" not in entity:
                result[qid] = entity
    return result


def active_statements(entity: dict, property_id: str) -> list[dict]:
    return [claim for claim in entity.get("claims", {}).get(property_id, []) if claim.get("rank") != "deprecated"]


def statement_value(statement: dict):
    return statement["mainsnak"].get("datavalue", {}).get("value")


def claim_values(entity: dict, property_id: str) -> list:
    statements = active_statements(entity, property_id)
    preferred = [statement for statement in statements if statement.get("rank") == "preferred"]
    return [statement_value(statement) for statement in preferred or statements]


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
    names = [name.strip() for name in claim_texts(entity, TAXON_NAME) if name.strip()]
    return names[0] if names else None


def is_species(entity: dict) -> bool:
    ranks = set(claim_ids(entity, TAXON_RANK))
    return bool(ranks) and ranks <= SPECIES_RANKS


def reference_hashes(statement: dict) -> tuple[str, ...]:
    return tuple(dict.fromkeys(
        ref["hash"] for ref in statement.get("references", [])
        if ref.get("hash") and _has_independent_source(ref.get("snaks", {}))
    ))


def _has_independent_source(snaks: dict) -> bool:
    if snaks.get("P248") and not snaks.get("P143"):
        return True
    for snak in snaks.get("P854", []):
        url = snak.get("datavalue", {}).get("value")
        host = urllib.parse.urlsplit(url).hostname if isinstance(url, str) else None
        if host and host != "wikipedia.org" and not host.endswith(".wikipedia.org"):
            return True
    return False


def _commons_query(fetcher: Fetcher, **params) -> dict:
    return get(fetcher, COMMONS_HOST, action="query", **params)


def _image_query(fetcher: Fetcher, thumb_width: int, **params) -> dict:
    return _commons_query(
        fetcher, prop="imageinfo", iiprop="url|size|mime|sha1|extmetadata",
        iiextmetadatafilter="LicenseShortName|LicenseUrl|Attribution|Artist|Credit",
        iiurlwidth=str(thumb_width), iilimit=1, **params,
    )


def image_info(fetcher: Fetcher, title: str, thumb_width: int) -> dict | None:
    try:
        data = _image_query(fetcher, thumb_width, titles=title, redirects=1)
    except NotFoundError:
        return None
    return next(_images(data), None)


def category_images(fetcher: Fetcher, category_name: str, thumb_width: int) -> Iterator[dict]:
    title = category_name if category_name.startswith("Category:") else f"Category:{category_name}"
    data = _commons_query(fetcher, titles=title, redirects=1, prop="categoryinfo")
    pages = data.get("query", {}).get("pages", [])
    if not pages or pages[0].get("missing"):
        return
    continuation = {}
    while True:
        data = _image_query(
            fetcher, thumb_width, generator="categorymembers", gcmtitle=pages[0]["title"],
            gcmtype="file", gcmlimit=COMMONS_IMAGE_BATCH, **continuation,
        )
        yield from _images(data)
        if "continue" not in data:
            return
        continuation = data["continue"]


def _images(result: dict) -> Iterator[dict]:
    pages = result.get("query", {}).get("pages", [])
    for page in sorted(pages, key=lambda page: page.get("index", 0)):
        if page.get("imageinfo"):
            yield _image_summary(page)


def _image_summary(page: dict) -> dict:
    info = page["imageinfo"][0]
    metadata = info.get("extmetadata", {})

    def metadata_text(key: str) -> str:
        return strip_tags(str(metadata.get(key, {}).get("value") or ""))

    return {
        "title": page["title"],
        "pageId": page["pageid"],
        "sha1": info.get("sha1"),
        "url": info["url"],
        "thumbUrl": info.get("thumburl") or info["url"],
        "width": info["width"],
        "height": info["height"],
        "mime": info.get("mime"),
        "license": metadata_text("LicenseShortName"),
        "licenseUrl": metadata_text("LicenseUrl"),
        "author": clean_author(metadata_text("Attribution") or metadata_text("Artist") or metadata_text("Credit")),
        "pageUrl": info.get("descriptionurl") or COMMONS_URL + page["title"].replace(" ", "_"),
    }
