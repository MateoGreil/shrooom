import hashlib
import io
import json
import os
import sys
import unittest
from concurrent.futures import ThreadPoolExecutor
from contextlib import ExitStack
from datetime import datetime, timezone
from email.message import Message
from email.utils import format_datetime
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import Mock, call, patch
from urllib.error import HTTPError
from urllib.parse import parse_qs, urlsplit

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))

import http_cache
import wikimedia
from http_cache import FetchError, Fetcher, NotFoundError

TITLE = "Exemple"
WIKI_URL = (
    "https://fr.wikipedia.org/w/api.php?format=json&formatversion=2&action=parse&page=Exemple"
    "&prop=text%7Crevid&redirects=1&disabletoc=1&disableeditsection=1"
)
ARTICLE = {"parse": {"title": TITLE, "text": "<p>Article.</p>", "revid": 123}}
MAXLAG = {"error": {"code": "maxlag", "info": "Replica lag"}}
GBIF_URL = "https://api.gbif.org/v1/species/42/synonyms?limit=200"


def response(payload, retry_after=None):
    if not isinstance(payload, bytes):
        payload = json.dumps(payload).encode()
    reply = io.BytesIO(payload)
    reply.headers = Message()
    if retry_after is not None:
        reply.headers["Retry-After"] = retry_after
    return reply


def http_error(status, retry_after=None):
    return HTTPError(GBIF_URL, status, "", response(b"", retry_after).headers, None)


class HttpCacheTest(unittest.TestCase):
    def setUp(self):
        cache = TemporaryDirectory()
        self.addCleanup(cache.cleanup)
        self.cache = Path(cache.name)
        self.fetcher = Fetcher(cache.name, "test", None, min_interval=0)
        patches = ExitStack()
        self.addCleanup(patches.close)
        self.open = patches.enter_context(patch.object(http_cache.urllib.request, "urlopen"))
        self.sleep = patches.enter_context(patch.object(http_cache.time, "sleep"))

    def cache_path(self, url):
        return self.cache / hashlib.sha1(url.encode()).hexdigest()

    def test_wikimedia_reuses_old_keys_and_sends_maxlag_only_on_cache_misses(self):
        self.open.return_value = response(ARTICLE)
        self.assertEqual(wikimedia.parse_page(self.fetcher, TITLE)["revisionId"], 123)
        request = urlsplit(self.open.call_args.args[0].full_url)
        self.assertEqual(parse_qs(request.query)["maxlag"], ["5"])
        self.assertEqual(self.cache_path(WIKI_URL), next(self.cache.iterdir()))
        self.assertEqual(wikimedia.parse_page(self.fetcher, TITLE)["text"], ARTICLE["parse"]["text"])
        self.open.assert_called_once()

    def test_invalid_cached_wikimedia_response_is_replaced_only_by_success(self):
        cached = self.cache_path(WIKI_URL)
        cached.write_text(json.dumps(MAXLAG))
        self.assertIsNone(self.fetcher.get_cached_json(WIKI_URL))
        self.open.side_effect = [response(MAXLAG, "0"), response(ARTICLE)]
        self.assertEqual(self.fetcher.get_json(WIKI_URL), ARTICLE)
        self.assertEqual(json.loads(cached.read_bytes()), ARTICLE)
        self.sleep.assert_called_once_with(0)

    def test_maxlag_honors_retry_after_and_is_not_cached_on_exhaustion(self):
        def request(*_args, **_kwargs):
            self.assertEqual(list(self.cache.iterdir()), [])
            return response(MAXLAG, "7")

        self.open.side_effect = request
        with self.assertRaisesRegex(FetchError, "maxlag"):
            wikimedia.parse_page(self.fetcher, TITLE)
        self.assertEqual(self.open.call_count, len(http_cache.RETRY_DELAYS))
        self.assertEqual(self.sleep.call_args_list, [call(7)] * (self.open.call_count - 1))
        self.assertEqual(list(self.cache.iterdir()), [])

    def test_invalid_refresh_leaves_an_existing_success_intact(self):
        cached = self.cache_path(WIKI_URL)
        cached.write_text(json.dumps(ARTICLE))
        self.fetcher.refresh = True
        self.open.return_value = response({"error": {"code": "permissiondenied", "info": "No access"}})
        with self.assertRaisesRegex(FetchError, "permissiondenied"):
            self.fetcher.get(WIKI_URL)
        self.assertEqual(json.loads(cached.read_bytes()), ARTICLE)
        self.open.assert_called_once()
        self.sleep.assert_not_called()

    def test_empty_invalid_and_error_json_never_go_into_the_cache(self):
        for payload in (b"", b"not json", b"\xff", None, "", {}, [], {"error": "Unavailable"}):
            with self.subTest(payload=payload):
                self.open.side_effect = lambda *_args, **_kwargs: response(payload)
                with self.assertRaises(FetchError):
                    self.fetcher.get_json(GBIF_URL)
                self.assertFalse(self.cache_path(GBIF_URL).exists())

    def test_empty_binary_is_not_cached(self):
        self.open.side_effect = lambda *_args, **_kwargs: response(b"")
        with self.assertRaisesRegex(FetchError, "Empty response"):
            self.fetcher.get("https://example.com/file.jpg")
        self.assertEqual(list(self.cache.iterdir()), [])

    def test_429_numeric_and_http_date_retry_after(self):
        reset = datetime(2026, 7, 17, 10, 5, tzinfo=timezone.utc)
        self.open.side_effect = [http_error(429, "3.5"), http_error(429, format_datetime(reset, usegmt=True)), response(ARTICLE)]
        with patch.object(http_cache.time, "time", return_value=reset.timestamp() - 17):
            self.assertEqual(self.fetcher.get_json(GBIF_URL), ARTICLE)
        self.assertEqual([c.args[0].full_url for c in self.open.call_args_list], [GBIF_URL] * 3)
        self.assertEqual(self.sleep.call_args_list, [call(3.5), call(17)])

    def test_bad_retry_after_uses_backoff_and_past_date_does_not_wait(self):
        self.open.side_effect = [http_error(503, "1.2.3"), http_error(429, "Fri, 01 Jan 2021 00:00:00 GMT"), response(ARTICLE)]
        with patch.object(http_cache.time, "time", return_value=1_800_000_000):
            self.fetcher.get_json(GBIF_URL)
        self.assertEqual(self.sleep.call_args_list, [call(http_cache.RETRY_DELAYS[0]), call(0)])

    def test_404_propagates_immediately(self):
        self.open.side_effect = http_error(404, "10")
        with self.assertRaises(NotFoundError):
            wikimedia.parse_page(self.fetcher, TITLE)
        self.open.assert_called_once()
        self.sleep.assert_not_called()
        self.assertEqual(list(self.cache.iterdir()), [])

    def test_parallel_action_api_reads_share_a_validated_cache_entry(self):
        self.open.side_effect = [response(MAXLAG), response(ARTICLE)]
        with ThreadPoolExecutor(max_workers=4) as workers:
            results = list(workers.map(self.fetcher.get_json, [WIKI_URL] * 8))
        self.assertEqual(results, [ARTICLE] * 8)
        self.assertEqual(self.open.call_count, 2)
        self.assertEqual(list(self.cache.iterdir()), [self.cache_path(WIKI_URL)])

    def test_pinned_page_reuses_exact_title_cache_even_after_ttl(self):
        cached = self.cache_path(WIKI_URL)
        cached.write_text(json.dumps(ARTICLE))
        os.utime(cached, (1, 1))
        self.fetcher.ttl_seconds = 0
        self.assertEqual(wikimedia.parse_pinned_page(self.fetcher, TITLE, 123)["revisionId"], 123)
        self.open.assert_not_called()


class WikimediaResponseTest(unittest.TestCase):
    def test_api_error_and_missing_envelopes_propagate_for_strict_callers(self):
        callers = (
            lambda fetcher: wikimedia.get(fetcher, wikimedia.FRENCH_WIKIPEDIA_HOST, action="query"),
            lambda fetcher: wikimedia.category_pages(fetcher, "Category:Exemple"),
            lambda fetcher: wikimedia.page_ids(fetcher, [TITLE]),
            lambda fetcher: wikimedia.entities(fetcher, ["Q1"]),
            lambda fetcher: wikimedia.parse_page(fetcher, TITLE),
        )
        for index, fetch in enumerate(callers):
            for payload in (MAXLAG, {}, [], None):
                with self.subTest(caller=index, payload=payload), self.assertRaises(FetchError):
                    fetch(Mock(**{"get_json.return_value": payload}))
        for fetch in callers[1:]:
            with self.assertRaises(FetchError):
                fetch(Mock(**{"get_json.return_value": {"batchcomplete": True}}))

    def test_explicit_empty_category_and_missing_taxa_remain_legitimate(self):
        fetcher = Mock()
        fetcher.get_json.side_effect = [
            {"query": {"categorymembers": []}},
            {"query": {"pages": [{"ns": 0, "title": TITLE, "missing": True}]}},
            {"entities": {"Q1": {"id": "Q1", "missing": True}}},
        ]
        self.assertEqual(wikimedia.category_pages(fetcher, "Category:Exemple"), [])
        self.assertEqual(wikimedia.page_ids(fetcher, [TITLE]), [])
        self.assertEqual(wikimedia.entities(fetcher, ["Q1"]), {})

    def test_failed_continuation_does_not_return_partial_data(self):
        fetcher = Mock()
        fetcher.get_json.side_effect = [
            {"query": {"categorymembers": [{"ns": 0, "title": TITLE}]}, "continue": {"cmcontinue": "next"}},
            MAXLAG,
        ]
        with self.assertRaises(FetchError):
            wikimedia.category_pages(fetcher, "Category:Exemple")
        self.assertEqual(parse_qs(urlsplit(fetcher.get_json.call_args.args[0]).query)["cmcontinue"], ["next"])

    def test_failed_later_batch_does_not_return_partial_data(self):
        fetcher = Mock()
        first_pages = {"query": {"pages": [{"pageprops": {"wikibase_item": "Q1"}}]}}
        first_entities = {"entities": {"Q1": {"id": "Q1"}}}
        with patch.object(wikimedia, "MAX_TITLES_PER_QUERY", 1):
            fetcher.get_json.side_effect = [first_pages, MAXLAG]
            with self.assertRaises(FetchError):
                wikimedia.page_ids(fetcher, [TITLE, "Autre"])
            fetcher.get_json.side_effect = [first_entities, MAXLAG]
            with self.assertRaises(FetchError):
                wikimedia.entities(fetcher, ["Q1", "Q2"])

    def test_parse_rejects_an_empty_or_incomplete_article(self):
        for response in (None, {}, {"title": TITLE, "revid": 123, "text": " "}, {"title": TITLE, "text": "article"}):
            with self.subTest(response=response), self.assertRaises(FetchError):
                wikimedia.parse_page(Mock(**{"get_json.return_value": {"parse": response}}), TITLE)


if __name__ == "__main__":
    unittest.main()
