from __future__ import annotations

import hashlib
import json
import math
import os
import re
import time
import urllib.error
import urllib.parse
import urllib.request
from collections.abc import Callable
from contextlib import nullcontext
from datetime import timezone
from email.utils import parsedate_to_datetime
from http.client import IncompleteRead
from threading import Lock, get_ident
from typing import TypeVar


class FetchError(Exception):
    def __init__(self, message: str, retry_after: float | None = None) -> None:
        super().__init__(message)
        self.retry_after = retry_after


class NotFoundError(FetchError):
    pass


class ClientError(FetchError):
    pass


USER_AGENT = "ShrooomCatalogueSync/0.1 (https://git.greil.fr/mat/shrooom)"
RETRY_DELAYS = (2, 4, 8)
REQUEST_TIMEOUT = 60
MAXLAG = 5
Payload = TypeVar("Payload")
Decoder = Callable[[bytes, str, float | None], Payload]


def _is_action_api(url: str) -> bool:
    return urllib.parse.urlsplit(url).path.endswith("/w/api.php")


def _request_url(url: str) -> str:
    if not _is_action_api(url):
        return url
    parts = urllib.parse.urlsplit(url)
    if "maxlag" in urllib.parse.parse_qs(parts.query, keep_blank_values=True):
        return url
    query = "&".join(filter(None, (parts.query, f"maxlag={MAXLAG}")))
    return parts._replace(query=query).geturl()


def _retry_after(value: str | None) -> float | None:
    if not value:
        return None
    value = value.strip()
    if re.fullmatch(r"[0-9]+(?:\.[0-9]+)?", value):
        seconds = float(value)
        return seconds if math.isfinite(seconds) else None
    try:
        date = parsedate_to_datetime(value)
        if date.tzinfo is None:
            date = date.replace(tzinfo=timezone.utc)
        return max(0, date.timestamp() - time.time())
    except (TypeError, ValueError, OverflowError, OSError):
        return None


def _read_bytes(data: bytes, url: str, retry_after: float | None) -> bytes:
    if not data:
        raise FetchError(f"Empty response: {url}", retry_after)
    return data


def _read_json(data: bytes, url: str, retry_after: float | None) -> dict | list:
    try:
        payload = json.loads(data)
    except (ValueError, RecursionError) as error:
        raise FetchError(f"Invalid JSON response: {url}", retry_after) from error
    action_api = _is_action_api(url)
    if not payload or not isinstance(payload, dict if action_api else (dict, list)):
        raise FetchError(f"Empty or unexpected JSON response: {url}", retry_after)
    if isinstance(payload, dict) and "error" in payload:
        error = payload["error"]
        message = f"API error {error!r}: {url}"
        if action_api and isinstance(error, dict) and error.get("code") in ("maxlag", "ratelimited"):
            if retry_after is None and error["code"] == "maxlag":
                retry_after = MAXLAG
            raise FetchError(message, retry_after)
        raise ClientError(message)
    return payload


def _validated_api_bytes(data: bytes, url: str, retry_after: float | None) -> bytes:
    _read_json(data, url, retry_after)
    return data


class Fetcher:
    def __init__(
        self,
        cache_dir: str,
        user_agent: str,
        ttl_seconds: int | None,
        min_interval: float = 0.2,
        refresh: bool = False,
    ) -> None:
        self.cache_dir = cache_dir
        self.user_agent = user_agent
        self.ttl_seconds = ttl_seconds
        self.min_interval = min_interval
        self.refresh = refresh
        self._next_request: dict[str, float] = {}
        self._schedule_lock = Lock()
        self._action_api_lock = Lock()

    def get(self, url: str) -> bytes:
        return self._fetch(url, _validated_api_bytes if _is_action_api(url) else _read_bytes)

    def get_json(self, url: str) -> dict | list:
        return self._fetch(url, _read_json)

    def get_cached_json(self, url: str) -> dict | list | None:
        return self._read_cache(url, _read_json, fresh_only=False)

    def _fetch(self, url: str, decode: Decoder[Payload]) -> Payload:
        with self._action_api_lock if _is_action_api(url) else nullcontext():
            if not self.refresh and (cached := self._read_cache(url, decode, fresh_only=True)) is not None:
                return cached
            data, payload = self._download(url, decode)
            self._write_cache(url, data)
            return payload

    def _read_cache(self, url: str, decode: Decoder[Payload], *, fresh_only: bool) -> Payload | None:
        path = self._cache_path(url)
        try:
            if fresh_only and self.ttl_seconds is not None and time.time() - os.path.getmtime(path) >= self.ttl_seconds:
                return None
            with open(path, "rb") as cache_file:
                return decode(cache_file.read(), url, None)
        except (FileNotFoundError, FetchError):
            return None

    def _write_cache(self, url: str, data: bytes) -> None:
        path = self._cache_path(url)
        os.makedirs(self.cache_dir, exist_ok=True)
        temporary_path = f"{path}.{os.getpid()}.{get_ident()}.tmp"
        try:
            with open(temporary_path, "wb") as cache_file:
                cache_file.write(data)
            os.replace(temporary_path, path)
        finally:
            try:
                os.remove(temporary_path)
            except FileNotFoundError:
                pass

    def _cache_path(self, url: str) -> str:
        digest = hashlib.sha1(url.encode("utf-8")).hexdigest()
        return os.path.join(self.cache_dir, digest)

    def _download(self, url: str, decode: Decoder[Payload]) -> tuple[bytes, Payload]:
        last_error: Exception | None = None
        for attempt, delay in enumerate(RETRY_DELAYS, start=1):
            self._throttle(url)
            try:
                data, retry_after = self._request(url)
                return data, decode(data, url, retry_after)
            except (NotFoundError, ClientError):
                raise
            except (FetchError, urllib.error.URLError, TimeoutError, ConnectionError, IncompleteRead) as error:
                last_error = error
                if attempt < len(RETRY_DELAYS):
                    retry_after = error.retry_after if isinstance(error, FetchError) else None
                    time.sleep(delay if retry_after is None else retry_after)
        raise FetchError(f"Failed after {len(RETRY_DELAYS)} attempts: {last_error} ({url})") from last_error

    def _request(self, url: str) -> tuple[bytes, float | None]:
        headers = {
            "User-Agent": self.user_agent,
            "Accept": "application/json, text/html, image/*;q=0.8, */*;q=0.1",
        }
        request = urllib.request.Request(_request_url(url), headers=headers)
        try:
            with urllib.request.urlopen(request, timeout=REQUEST_TIMEOUT) as response:
                retry_after = response.headers.get("Retry-After") if response.headers else None
                return response.read(), _retry_after(retry_after)
        except urllib.error.HTTPError as error:
            with error:
                if error.code == 404:
                    raise NotFoundError(url) from error
                if error.code == 429 or error.code >= 500:
                    retry_after = error.headers.get("Retry-After") if error.headers else None
                    raise FetchError(f"HTTP {error.code}: {url}", _retry_after(retry_after)) from error
                raise ClientError(f"HTTP {error.code}: {url}") from error

    def _throttle(self, url: str) -> None:
        host = urllib.parse.urlparse(url).netloc
        with self._schedule_lock:
            now = time.monotonic()
            start = max(now, self._next_request.get(host, now))
            self._next_request[host] = start + self.min_interval
        if start > now:
            time.sleep(start - now)
