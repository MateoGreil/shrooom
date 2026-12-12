from __future__ import annotations

import hashlib
import json
import os
import time
import urllib.error
import urllib.parse
import urllib.request
from contextlib import nullcontext
from threading import Lock, get_ident


class FetchError(Exception):
    pass


class NotFoundError(FetchError):
    pass


class ClientError(FetchError):
    pass


USER_AGENT = "ShrooomCatalogueSync/0.1 (https://git.greil.fr/mat/shrooom)"
RETRY_DELAYS = (2, 4, 8)
REQUEST_TIMEOUT = 60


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
        path = self._cache_path(url)
        action_api = urllib.parse.urlsplit(url).path.endswith("/w/api.php")
        with self._action_api_lock if action_api else nullcontext():
            if not self.refresh and self._is_fresh(path):
                with open(path, "rb") as cache_file:
                    return cache_file.read()
            data = self._download(url)
            os.makedirs(self.cache_dir, exist_ok=True)
            temporary_path = f"{path}.{os.getpid()}.{get_ident()}.tmp"
            with open(temporary_path, "wb") as cache_file:
                cache_file.write(data)
            os.replace(temporary_path, path)
            return data

    def get_json(self, url: str) -> dict | list:
        return json.loads(self.get(url))

    def get_cached_json(self, url: str) -> dict | list | None:
        try:
            with open(self._cache_path(url), "rb") as cache_file:
                return json.load(cache_file)
        except (FileNotFoundError, ValueError):
            return None

    def _cache_path(self, url: str) -> str:
        digest = hashlib.sha1(url.encode("utf-8")).hexdigest()
        return os.path.join(self.cache_dir, digest)

    def _is_fresh(self, path: str) -> bool:
        return os.path.exists(path) and (
            self.ttl_seconds is None or time.time() - os.path.getmtime(path) < self.ttl_seconds
        )

    def _download(self, url: str) -> bytes:
        last_error: Exception | None = None
        for delay in RETRY_DELAYS:
            self._throttle(url)
            try:
                return self._request(url)
            except (NotFoundError, ClientError):
                raise
            except (FetchError, urllib.error.URLError, TimeoutError, ConnectionError) as error:
                last_error = error
                time.sleep(delay)
        raise FetchError(f"failed after {len(RETRY_DELAYS)} attempts: {url}") from last_error

    def _request(self, url: str) -> bytes:
        headers = {
            "User-Agent": self.user_agent,
            "Accept": "application/json, text/html, image/*;q=0.8, */*;q=0.1",
        }
        request = urllib.request.Request(url, headers=headers)
        try:
            with urllib.request.urlopen(request, timeout=REQUEST_TIMEOUT) as response:
                return response.read()
        except urllib.error.HTTPError as error:
            if error.code == 404:
                raise NotFoundError(url) from error
            if error.code == 429 or error.code >= 500:
                raise FetchError(f"HTTP {error.code}: {url}") from error
            raise ClientError(f"HTTP {error.code}: {url}") from error

    def _throttle(self, url: str) -> None:
        host = urllib.parse.urlparse(url).netloc
        with self._schedule_lock:
            now = time.monotonic()
            start = max(now, self._next_request.get(host, now))
            self._next_request[host] = start + self.min_interval
        if start > now:
            time.sleep(start - now)
