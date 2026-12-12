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

SPECIES = "Amanita phalloides"
SPECIES_ID = "amanita-phalloides"
TAXA = gallery.CatalogTaxa.build([SPECIES, "Galerina autumnalis", "Tricholoma irinum"], frozenset({"phallacidin"}))


def page(identifier: int) -> dict:
    return {
        "pageid": identifier,
        "title": f"File:{SPECIES} {identifier}.jpg",
        "imageinfo": [{
            "url": f"https://upload.wikimedia.org/{identifier}.jpg",
            "width": 800, "height": 600, "mime": "image/jpeg", "sha1": str(identifier),
            "extmetadata": {"Artist": {"value": "Photographe"}, "LicenseShortName": {"value": "CC BY 4.0"}},
        }],
    }


def jpeg(image: Image.Image, quality: int = 75) -> bytes:
    output = io.BytesIO()
    image.save(output, "JPEG", quality=quality)
    return output.getvalue()


def prepared_for_id(fetcher: Mock, info: dict, size: int) -> gallery.PreparedPhoto:
    identifier = info["pageId"]
    image = Image.new("RGB", (256, 256), (identifier * 11, 32, 64))
    return gallery.PreparedPhoto(jpeg(image), ())


def download(staging: Path, fetcher: Mock, limit: int = 10) -> gallery.GalleryResult:
    (staging / "photos").mkdir(exist_ok=True)
    return gallery.download_gallery(fetcher, SPECIES_ID, SPECIES, {}, staging, 512, limit, TAXA)


class CommonsGalleryTest(unittest.TestCase):
    def test_category_images_consumes_all_pages(self):
        fetcher = Mock()
        fetcher.get_json.side_effect = [
            {"query": {"pages": [{"title": f"Category:{SPECIES}"}]}},
            {"query": {"pages": [page(1), page(2)]}, "continue": {"gcmcontinue": "file|B", "continue": "gcmcontinue||"}},
            {"query": {"pages": [page(3)]}},
        ]
        self.assertEqual([photo["pageId"] for photo in wikimedia.category_images(fetcher, SPECIES, 640)], [1, 2, 3])
        query = parse_qs(urlsplit(fetcher.get_json.call_args.args[0]).query)
        self.assertEqual(query["gcmcontinue"], ["file|B"])
        self.assertEqual(query["gcmtype"], ["file"])

    def test_commons_api_error_is_not_an_empty_gallery(self):
        fetcher = Mock()
        fetcher.get_json.return_value = {"error": {"code": "maxlag", "info": "Temporary failure"}}
        with self.assertRaises(FetchError):
            list(wikimedia.category_images(fetcher, SPECIES, 640))

    def test_thumbnail_and_credits_keep_a_single_priority_cover(self):
        first, second = [wikimedia._image_summary(page(n)) for n in (1, 2)]
        duplicate = {**first, "pageId": 8}
        foreign = {**wikimedia._image_summary(page(3)), "title": "File:Galerina autumnalis.jpg"}
        records = [("wikidata:P18", first), ("commons:category", duplicate), ("commons:category", foreign), ("commons:category", second)]
        with TemporaryDirectory() as path:
            root = Path(path)
            with (patch.object(gallery, "candidates", return_value=iter(records)),
                  patch.object(gallery, "prepare_photo", side_effect=prepared_for_id)):
                result = download(root, Mock())
            self.assertEqual([credit["file"] for credit in result.credits], [
                f"photos/{SPECIES_ID}.webp", f"photos/{SPECIES_ID}-2.webp",
            ])
            self.assertEqual(result.credits[0]["selectedBy"], "wikidata:P18")
            self.assertEqual(result.credits[1]["author"], "Photographe")
            with Image.open(root / result.credits[0]["thumbnail"]) as thumbnail:
                self.assertEqual(thumbnail.size, (160, 160))
                self.assertEqual(thumbnail.format, "WEBP")

    def test_failed_download_is_reported_and_other_files_are_downloaded(self):
        records = [("commons:category", wikimedia._image_summary(page(n))) for n in (1, 2)]
        with TemporaryDirectory() as path:
            with (patch.object(gallery, "candidates", return_value=iter(records)),
                  patch.object(gallery, "prepare_photo", side_effect=[FetchError("unavailable"), prepared_for_id(Mock(), records[1][1], 512)])):
                result = download(Path(path), Mock(), limit=1)
            self.assertEqual(len(result.credits), 1)
            self.assertEqual(len(result.failures), 1)
            self.assertIn("unavailable", result.failures[0])

    def test_a_gallery_never_exceeds_ten_photos(self):
        records = [("commons:category", wikimedia._image_summary(page(n))) for n in range(1, 14)]
        with TemporaryDirectory() as path:
            with (patch.object(gallery, "candidates", return_value=iter(records)),
                  patch.object(gallery, "prepare_photo", side_effect=prepared_for_id)):
                result = download(Path(path), Mock())
            self.assertEqual(len(result.credits), 10)
            with self.assertRaises(ValueError):
                download(Path(path), Mock(), limit=11)

    def test_recompressed_and_rotated_photo_is_not_a_different_photo(self):
        original = Image.new("RGB", (384, 256), "#774422")
        ImageDraw.Draw(original).ellipse((20, 50, 110, 180), fill="#eeddcc")
        rotated = original.resize((192, 128)).transpose(Image.Transpose.ROTATE_90)
        distinct = Image.new("RGB", (384, 256), "#334d66")
        ImageDraw.Draw(distinct).rectangle((220, 20, 340, 70), fill="#eeddcc")
        records = [("commons:category", wikimedia._image_summary(page(n))) for n in (1, 2, 3)]
        fetcher = Mock()
        fetcher.get.side_effect = [jpeg(original), jpeg(rotated, 50), jpeg(distinct)]
        with TemporaryDirectory() as path:
            with patch.object(gallery, "candidates", return_value=iter(records)):
                result = download(Path(path), fetcher)
        self.assertEqual(result.duplicates, 1)
        self.assertEqual([credit["file"] for credit in result.credits], [
            f"photos/{SPECIES_ID}.webp", f"photos/{SPECIES_ID}-3.webp",
        ])

    def test_other_taxa_ambiguous_names_and_non_photos_are_rejected(self):
        for title in (
            "File:Galerina.autumnalis.-.Lindsey.jpg", "File:Galerina autumnalis2 - Lindsey.jpg",
            "File:Tricholoma irinum by Emma Amy Rea.jpg", "File:Amanita phalloides and Galerina autumnalis2.jpg",
            "File:Amanita phalloides distribution.png", "File:Botanisches Bilderbuch Amanita phalloides.jpg",
            "File:Phallacidin.png", "File:Waxy mushroom in moss.jpg",
        ):
            with self.subTest(title=title):
                self.assertTrue(TAXA.rejects_title(title, (SPECIES,)))
        self.assertFalse(TAXA.rejects_title("File:Amanita.phalloides2-photo.jpg", (SPECIES,)))

    def test_same_title_png_and_jpg_keep_a_single_copy(self):
        jpg = dict(wikimedia._image_summary(page(1)), title=f"File:{SPECIES} 44.jpg", mime="image/jpeg")
        png = dict(wikimedia._image_summary(page(2)), title=f"File:{SPECIES} 44.png", mime="image/png")
        for versions in ((png, jpg), (jpg, png)):
            self.assertEqual(gallery._prefer_single_copy([("commons:category", item) for item in versions]), [("commons:category", jpg)])

    def test_transparency_is_composited_on_white(self):
        raw = io.BytesIO()
        Image.new("RGBA", (32, 32), (0, 0, 0, 0)).save(raw, "PNG")
        payload = gallery.prepare_photo(Mock(get=Mock(return_value=raw.getvalue())), {"thumbUrl": "unused"}, 512).payload
        with Image.open(io.BytesIO(payload)) as image:
            self.assertGreaterEqual(min(image.getpixel((0, 0))), 245)
