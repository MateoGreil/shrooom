import hashlib
import io
import json
import os
import sys
import unittest
from contextlib import redirect_stderr, redirect_stdout
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import Mock, patch
from urllib.parse import parse_qs, urlsplit

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))

import bundle
import sync_text_formatting as sync
import wikimedia
from http_cache import FetchError, Fetcher

TITLE = "Exemple"
TITLE_URL = (
    "https://fr.wikipedia.org/w/api.php?format=json&formatversion=2&action=parse&page=Exemple"
    "&prop=text%7Crevid&redirects=1&disabletoc=1&disableeditsection=1"
)
ARTICLE = '<p><b>Exemple</b><sup><a href="#cite_note-1">[1]</a></sup></p>'


def parse_result(revision, text=ARTICLE):
    return {"parse": {"title": TITLE, "text": text, "revid": revision}}


def source(revision):
    return {"title": TITLE, "url": f"https://fr.wikipedia.org/w/index.php?oldid={revision}"}


class PinnedRevisionTest(unittest.TestCase):
    def test_reuses_the_exact_cached_title_parse_even_after_ttl(self):
        with TemporaryDirectory() as temp:
            cache_path = Path(temp) / hashlib.sha1(TITLE_URL.encode()).hexdigest()
            cache_path.write_text(json.dumps(parse_result(123)), encoding="utf-8")
            os.utime(cache_path, (1, 1))
            fetcher = Fetcher(temp, "test", ttl_seconds=0)
            with patch.object(fetcher, "_download") as download:
                self.assertEqual(wikimedia.parse_pinned_page(fetcher, TITLE, 123), {
                    "title": TITLE, "revisionId": 123, "text": ARTICLE,
                })
                download.assert_not_called()

    def test_stale_or_missing_title_response_fetches_only_oldid(self):
        for cached in (parse_result(999), parse_result(123, text=None), None):
            with self.subTest(cached=cached):
                fetcher = Mock()
                fetcher.get_cached_json.return_value = cached
                fetcher.get_json.return_value = parse_result(123)
                self.assertEqual(wikimedia.parse_pinned_page(fetcher, TITLE, 123)["revisionId"], 123)
                fetcher.get_cached_json.assert_called_once_with(TITLE_URL)
                fetcher.get_json.assert_called_once()
                request = urlsplit(fetcher.get_json.call_args.args[0])
                self.assertEqual(request.hostname, "fr.wikipedia.org")
                self.assertEqual(parse_qs(request.query), {
                    "format": ["json"], "formatversion": ["2"], "action": ["parse"], "oldid": ["123"],
                    "prop": ["text|revid"], "disabletoc": ["1"], "disableeditsection": ["1"],
                })

    def test_refuses_a_wrong_revision_from_the_pinned_request(self):
        fetcher = Mock()
        fetcher.get_cached_json.return_value = None
        fetcher.get_json.return_value = parse_result(999)
        with self.assertRaisesRegex(FetchError, "revision 123"):
            wikimedia.parse_pinned_page(fetcher, TITLE, 123)


def species(species_id, revision):
    photo = {"file": f"photos/{species_id}.webp", "author": "A"}
    return {
        "id": species_id, "scientificName": species_id.title(), "name": {"fr": None}, "aliases": [],
        "edibility": {"value": "unknown"}, "ecology": [], "season": None,
        "text": {"fr": {"intro": "Keep this existing plain text."}},
        "sources": {"frenchWikipedia": source(revision)}, "photos": [photo], "photo": photo,
        "quality": {"warnings": ["test-warning"]},
    }


class EnrichBundleTest(unittest.TestCase):
    def setUp(self):
        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.input = self.root / "input"
        self.input.mkdir()
        (self.input / "photos").mkdir()
        self.original_sheets = [species("first", 123), species("second", 456)]
        for sheet in self.original_sheets:
            (self.input / sheet["photo"]["file"]).write_bytes(sheet["scientificName"].encode())
        self.original_index = bundle.write_bundle(self.input, self.original_sheets, "2026-05-20")

    def run_sync(self, *args):
        options = sync.parse_args(["--from-bundle", str(self.input), "--cache", str(self.root / "cache"), *args])
        with redirect_stdout(io.StringIO()), patch.object(wikimedia, "parse_pinned_page") as parse:
            parse.side_effect = lambda fetcher, title, rev: {"title": title, "revisionId": rev, "text": ARTICLE}
            result = sync.run(options)
            return result, [call.args[2] for call in parse.call_args_list]

    def snapshot(self):
        return {path.relative_to(self.input): path.read_bytes() for path in self.input.rglob("*") if path.is_file()}

    def test_in_place_enrichment_changes_only_formatted_text_and_index_hash(self):
        before = self.snapshot()
        result, revisions = self.run_sync()
        self.assertEqual(revisions, [123, 456])
        self.assertNotEqual(result["contentHash"], self.original_index["contentHash"])
        self.assertEqual({**result, "contentHash": self.original_index["contentHash"]}, self.original_index)
        for original, updated, revision in zip(self.original_sheets, bundle.read_sheets(self.input), revisions):
            rich = updated.pop("formattedText")
            self.assertEqual(updated, original)
            self.assertIn(f'oldid={revision}#cite_note-1', rich["fr"]["intro"])
            photo_path = Path(original["photo"]["file"])
            self.assertEqual((self.input / photo_path).read_bytes(), before[photo_path])

    def test_only_requires_an_output_other_than_the_input_or_dry_run(self):
        with redirect_stderr(io.StringIO()), self.assertRaises(SystemExit):
            sync.parse_args(["--from-bundle", str(self.input), "--out", str(self.input), "--only", "first"])
        before = self.snapshot()
        result, revisions = self.run_sync("--only", "First", "--dry-run")
        self.assertIsNone(result)
        self.assertEqual(revisions, [123])
        self.assertEqual(self.snapshot(), before)

    def test_preview_copies_selected_sheets_and_photos_without_touching_input(self):
        before = self.snapshot()
        preview = self.root / "preview"
        index, revisions = self.run_sync("--only", "First", "--out", str(preview))
        self.assertEqual(revisions, [123])
        self.assertEqual(index["species"], self.original_index["species"][:1])
        self.assertEqual({path.name for path in (preview / "photos").iterdir()}, {"first.webp"})
        self.assertEqual(self.snapshot(), before)

    def test_revision_failure_does_not_replace_any_of_the_input_bundle(self):
        before = self.snapshot()
        options = sync.parse_args(["--from-bundle", str(self.input)])
        good = {"title": TITLE, "revisionId": 123, "text": ARTICLE}
        with patch.object(wikimedia, "parse_pinned_page", side_effect=[good, FetchError("revision unavailable")]):
            with self.assertRaisesRegex(FetchError, "revision unavailable"):
                sync.run(options)
        self.assertEqual(self.snapshot(), before)


if __name__ == "__main__":
    unittest.main()
