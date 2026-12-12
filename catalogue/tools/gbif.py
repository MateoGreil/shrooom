from __future__ import annotations

import urllib.parse

from http_cache import Fetcher, NotFoundError

API_ROOT = "https://api.gbif.org/v1/"
MONTH_FACETS = {"facet": "month", "facetLimit": "12", "limit": "0"}


def _get(fetcher: Fetcher, path: str, **params) -> dict | None:
    url = API_ROOT + path + "?" + urllib.parse.urlencode(params)
    try:
        return fetcher.get_json(url)
    except NotFoundError:
        return None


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


def synonyms(fetcher: Fetcher, taxon_key: int) -> list[str]:
    data = _get(fetcher, f"species/{taxon_key}/synonyms", limit="200")
    names = [record.get("scientificName") for record in (data or {}).get("results", [])]
    return sorted({name for name in names if name})


def vernacular_names(fetcher: Fetcher, taxon_key: int) -> list[dict]:
    data = _get(fetcher, f"species/{taxon_key}/vernacularNames", limit="300")
    return [
        {
            "language": record.get("language"),
            "name": record.get("vernacularName", "").strip(),
            "source": record.get("source") or "",
        }
        for record in (data or {}).get("results", [])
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
