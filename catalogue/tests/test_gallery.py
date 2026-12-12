import sys
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import Mock, patch
from urllib.parse import parse_qs, urlsplit

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))

import gallery
import wikimedia
from http_cache import FetchError


def page(file_id: int) -> dict:
    url = f"https://upload.wikimedia.org/{file_id}.jpg"
    return {
        "pageid": file_id,
        "title": f"File:{file_id}.jpg",
        "imageinfo": [{
            "url": url, "width": 800, "height": 600, "mime": "image/jpeg", "sha1": str(file_id),
            "extmetadata": {"Artist": {"value": "Photographe"}, "LicenseShortName": {"value": "CC BY 4.0"}},
        }],
    }


class CommonsGalleryTest(unittest.TestCase):
    def test_category_images_consumes_all_pages(self):
        fetcher = Mock()
        fetcher.get_json.side_effect = [
            {"query": {"pages": [{"title": "Category:Amanita phalloides"}]}},
            {"query": {"pages": [page(1), page(2)]}, "continue": {"gcmcontinue": "file|B", "continue": "gcmcontinue||"}},
            {"query": {"pages": [page(3)]}},
        ]
        images = list(wikimedia.category_images(fetcher, "Amanita phalloides", 640))
        self.assertEqual([image["pageId"] for image in images], [1, 2, 3])
        query = parse_qs(urlsplit(fetcher.get_json.call_args.args[0]).query)
        self.assertEqual(query["gcmcontinue"], ["file|B"])
        self.assertEqual(query["gcmtype"], ["file"])

    def test_commons_api_error_is_not_an_empty_gallery(self):
        fetcher = Mock()
        fetcher.get_json.return_value = {"error": {"code": "maxlag", "info": "Temporary failure"}}
        with self.assertRaises(FetchError):
            list(wikimedia.category_images(fetcher, "Amanita phalloides", 640))

    def test_download_preserves_priority_credits_and_skips_duplicates(self):
        first, second, third = [wikimedia._image_summary(page(number)) for number in (1, 2, 3)]
        records = [
            ("wikidata:P18", first),
            ("commons:category", first),
            ("commons:category", {**first, "pageId": 8}),
            ("commons:category", {**second, "license": "CC BY-NC 4.0"}),
            ("commons:category", second),
            ("commons:category", third),
        ]
        with TemporaryDirectory() as tmp:
            staging = Path(tmp)
            (staging / "photos").mkdir()
            with (patch.object(gallery, "candidates", return_value=iter(records)),
                  patch.object(gallery, "photo_bytes", return_value=b"image")):
                result = gallery.download_gallery(Mock(), "amanita-phalloides", "Amanita phalloides", {}, staging, 640, None)
            self.assertEqual([credit["file"] for credit in result.credits], [
                "photos/amanita-phalloides.webp", "photos/amanita-phalloides-2.webp", "photos/amanita-phalloides-3.webp",
            ])
            self.assertEqual(result.credits[0]["selectedBy"], "wikidata:P18")
            self.assertEqual(result.credits[1]["author"], "Photographe")
            self.assertEqual(result.failures, [])
            for credit in result.credits:
                self.assertEqual((staging / credit["file"]).read_bytes(), b"image")

    def test_failed_download_is_reported_and_other_files_are_downloaded(self):
        first, second = [wikimedia._image_summary(page(number)) for number in (1, 2)]
        with TemporaryDirectory() as tmp:
            staging = Path(tmp)
            (staging / "photos").mkdir()
            with (patch.object(gallery, "candidates", return_value=iter([("commons:category", first), ("commons:category", second)])),
                  patch.object(gallery, "photo_bytes", side_effect=[FetchError("unavailable"), b"image"])):
                result = gallery.download_gallery(Mock(), "species", "Species", {}, staging, 640, 1)
            self.assertEqual(len(result.credits), 1)
            self.assertIn("File:2.jpg", result.credits[0]["source"])
            self.assertIn("File:1.jpg", result.failures[0])
