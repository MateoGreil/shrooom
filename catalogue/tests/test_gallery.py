import io
import sys
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import Mock, patch
from urllib.parse import parse_qs, urlsplit

from PIL import Image, ImageDraw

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


def prepared_for_id(selector: str, info: dict, photo_size: int) -> gallery.PreparedPhoto:
    payload = str(info["pageId"]).encode()
    return gallery.PreparedPhoto(payload, (gallery.VisualSignature(info["pageId"], info["pageId"], bytes([info["pageId"]])),))


def jpeg_bytes(color: str) -> bytes:
    image = Image.new("RGB", (64, 48), color)
    ImageDraw.Draw(image).rectangle((10, 10, 30, 30), fill="#eeddcc")
    output = io.BytesIO()
    image.save(output, "JPEG")
    return output.getvalue()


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
                  patch.object(gallery, "prepare_photo", side_effect=prepared_for_id)):
                result = gallery.download_gallery(Mock(), "amanita-phalloides", "Amanita phalloides", {}, staging, 640)
            self.assertEqual([credit["file"] for credit in result.credits], [
                "photos/amanita-phalloides.webp", "photos/amanita-phalloides-2.webp", "photos/amanita-phalloides-3.webp",
            ])
            self.assertEqual(result.credits[0]["selectedBy"], "wikidata:P18")
            self.assertEqual(result.credits[1]["author"], "Photographe")
            self.assertEqual(result.failures, [])
            for identifier, credit in enumerate(result.credits, start=1):
                self.assertEqual((staging / credit["file"]).read_bytes(), str(identifier).encode())

    def test_failed_download_is_reported_and_other_files_are_downloaded(self):
        first, second = [wikimedia._image_summary(page(number)) for number in (1, 2)]
        with TemporaryDirectory() as tmp:
            staging = Path(tmp)
            (staging / "photos").mkdir()
            with (patch.object(gallery, "candidates", return_value=iter([("commons:category", first), ("commons:category", second)])),
                  patch.object(gallery, "prepare_photo", side_effect=[FetchError("unavailable"), gallery.PreparedPhoto(b"image", ())])):
                result = gallery.download_gallery(Mock(), "species", "Species", {}, staging, 640, 1)
            self.assertEqual(len(result.credits), 1)
            self.assertIn("File:2.jpg", result.credits[0]["source"])
            self.assertIn("File:1.jpg", result.failures[0])

    def test_a_gallery_never_exceeds_ten_photos(self):
        with TemporaryDirectory() as tmp:
            staging = Path(tmp)
            (staging / "photos").mkdir()
            images = [wikimedia._image_summary(page(number)) for number in range(1, 14)]
            with (patch.object(gallery, "candidates", return_value=iter(("commons:category", image) for image in images)),
                  patch.object(gallery, "prepare_photo", side_effect=prepared_for_id)):
                result = gallery.download_gallery(Mock(), "species", "Species", {}, staging, 640)
            self.assertEqual([credit["selectedBy"] for credit in result.credits], ["commons:category"] * gallery.MAX_PHOTOS_PER_SPECIES)
            self.assertEqual(result.duplicates, 0)
            with self.assertRaises(ValueError):
                gallery.download_gallery(Mock(), "species", "Species", {}, staging, 640, limit=gallery.MAX_PHOTOS_PER_SPECIES + 1)

    def test_near_duplicate_images_are_skipped_and_counted(self):
        with TemporaryDirectory() as tmp:
            staging = Path(tmp)
            (staging / "photos").mkdir()
            original = Image.new("RGB", (64, 48), "#774422")
            ImageDraw.Draw(original).rectangle((10, 10, 30, 30), fill="#eeddcc")
            resized = original.resize((32, 24)).resize((64, 48))
            distinct = Image.new("RGB", (64, 48), "#334d66")
            ImageDraw.Draw(distinct).ellipse((8, 8, 56, 40), fill="#eeddcc")
            payloads = [jpeg_bytes("#774422") for _ in range(2)] + [jpeg_bytes("#334d66")]
            infos = [dict(wikimedia._image_summary(page(index + 1)), pageId=index) for index in range(3)]
            with (patch.object(gallery, "candidates", return_value=iter(("commons:category", info) for info in infos)),
                  patch.object(gallery.Fetcher, "get", side_effect=payloads)):
                result = gallery.download_gallery(gallery.Fetcher("", "UA", None), "species", "Species", {}, staging, 640)
            self.assertEqual(len(result.credits), 2)
            self.assertEqual(result.duplicates, 1)
            self.assertNotEqual(result.credits[0]["source"], result.credits[1]["source"])
            for variant, expected_duplicate in (
                (Image.open(io.BytesIO(payloads[0])), True),
                (resized, True),
                (distinct, False),
            ):
                base = gallery.visual_signatures(original)[0]
                closest = min(
                    gallery.visual_signatures(variant),
                    key=lambda signature: (base.gradients ^ signature.gradients).bit_count(),
                )
                self.assertEqual(base.resembles(closest), expected_duplicate, variant)
