from __future__ import annotations

import urllib.parse

from http_cache import FetchError, Fetcher, NotFoundError

API_ROOT = "https://api.gbif.org/v1/"
MONTH_FACETS = {"facet": "month", "facetLimit": "12", "limit": "0"}


def _get(fetcher: Fetcher, path: str, **params) -> dict | None:
    url = API_ROOT + path + "?" + urllib.parse.urlencode(params)
    try:
        data = fetcher.get_json(url)
    except NotFoundError:
        return None
    if not isinstance(data, dict) or not data:
        raise FetchError(f"Empty or invalid GBIF response: {url}")
    return data


def match_species(fetcher: Fetcher, name: str) -> dict | None:
    data = _get(fetcher, "species/match", name=name, strict="true")
    if not data or data.get("matchType") != "EXACT" or data.get("kingdom") != "Fungi":
        return None
    accepted_key = data.get("acceptedUsageKey")
    return {
        "usageKey": data["usageKey"],
        "taxonKey": accepted_key or data["usageKey"],
        "acceptedUsageKey": accepted_key,
        "scientificName": data.get("scientificName"),
        "canonicalName": data.get("canonicalName"),
        "status": data.get("status"),
        "family": data.get("family"),
        "genus": data.get("genus"),
        "rank": data.get("rank"),
    }


def accepted_name(fetcher: Fetcher, usage_key: int) -> dict | None:
    data = _get(fetcher, f"species/{usage_key}")
    if not data:
        return None
    return {"scientificName": data.get("scientificName"), "canonicalName": data.get("canonicalName")}


def _paged_records(fetcher: Fetcher, path: str, page_size: int) -> list[dict]:
    records: list[dict] = []
    offset = 0
    while True:
        params = {"limit": str(page_size)}
        if offset:
            params["offset"] = str(offset)
        data = _get(fetcher, path, **params)
        if (not isinstance(data, dict) or type(data.get("offset")) is not int or data["offset"] != offset
                or type(data.get("endOfRecords")) is not bool):
            raise FetchError(f"Invalid GBIF pagination metadata: {path} at offset {offset}")
        page = data.get("results")
        if not isinstance(page, list) or any(not isinstance(record, dict) for record in page):
            raise FetchError(f"Invalid GBIF results: {path} at offset {offset}")
        records.extend(page)
        if data["endOfRecords"]:
            return records
        if not page:
            raise FetchError(f"GBIF returned an empty nonfinal page: {path} at offset {offset}")
        offset += len(page)


def synonyms(fetcher: Fetcher, taxon_key: int) -> list[str]:
    names = [record.get("scientificName") for record in _paged_records(fetcher, f"species/{taxon_key}/synonyms", 200)]
    return sorted({name for name in names if name})


def vernacular_names(fetcher: Fetcher, taxon_key: int) -> list[dict]:
    return [
        {
            "language": record.get("language"),
            "name": record.get("vernacularName", "").strip(),
            "source": record.get("source") or "",
        }
        for record in _paged_records(fetcher, f"species/{taxon_key}/vernacularNames", 300)
        if record.get("vernacularName")
    ]


def month_counts(fetcher: Fetcher, taxon_key: int, continent: str | None) -> tuple[int, list[int]]:
    params = {"taxonKey": str(taxon_key), "basisOfRecord": "HUMAN_OBSERVATION", **MONTH_FACETS}
    if continent:
        params["continent"] = continent
    data = _get(fetcher, "occurrence/search", **params) or {}
    facets = data.get("facets") or data.get("facetResults") or []
    counts = [0] * 12
    for facet in facets:
        for entry in facet.get("counts", []):
            month = int(entry["name"])
            if 1 <= month <= 12:
                counts[month - 1] = entry["count"]
    return sum(counts), counts
