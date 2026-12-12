import hashlib
import json
import unittest
from pathlib import Path

ASSETS = Path(__file__).resolve().parents[2] / "app" / "assets" / "catalogue"


class BundleTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.index = json.loads((ASSETS / "catalogue.json").read_text(encoding="utf-8"))
        cls.entries = {entry["id"]: entry for entry in cls.index["species"]}

    def test_all_bundled_sheets_and_credits_follow_the_french_contract(self):
        self.assertEqual(self.index["license"]["notice"].keys(), {"fr"})
        self.assertEqual(len(self.entries), len(self.index["species"]))
        self.assertEqual({path.name for path in (ASSETS / "species").glob("*.json")},
                         {f"{species}.json" for species in self.entries})
        photos = set()
        digest = hashlib.sha256()
        for entry in self.entries.values():
            with self.subTest(species=entry["id"]):
                contents = (ASSETS / entry["sheet"]).read_bytes()
                digest.update(contents)
                sheet = json.loads(contents)
                self.assertEqual(entry["name"].keys(), {"fr"})
                self.assertEqual(entry["name"], sheet["name"])
                self.assertEqual(entry["edibility"], sheet["edibility"]["value"])
                self.assertEqual(entry["ecology"], sheet["ecology"])
                self.assertEqual(sheet["text"].keys(), {"fr"})
                self.assertEqual(sheet["sources"].keys(), {"frenchWikipedia"})
                self.assertTrue(sheet["sources"]["frenchWikipedia"]["url"].startswith("https://fr.wikipedia.org/"))
                primary = sheet["photo"]
                gallery = sheet.get("photos", [primary] if primary else [])
                self.assertEqual(primary, gallery[0] if gallery else None)
                self.assertEqual(entry["photo"], primary["file"] if primary else None)
                self.assertEqual(len({photo["file"] for photo in gallery}), len(gallery))
                for photo in gallery:
                    photos.add(photo["file"])
                    self.assertTrue(photo["source"].startswith("https://commons.wikimedia.org/"))
                    self.assertTrue(photo["author"])
                    self.assertTrue(photo["license"])
                    self.assertNotIn("English Wikipedia", photo["author"])
                for vote in sheet["edibility"]["votes"]:
                    if vote["source"] == "wikidata:P789":
                        self.assertIn(vote["rank"], {"normal", "preferred"})
                        self.assertTrue(vote["statement"].startswith(sheet["taxon"]["wikidataId"] + "$"))
                        self.assertTrue(vote["references"])
        self.assertEqual(digest.hexdigest()[:12], self.index["contentHash"])
        self.assertEqual({path.relative_to(ASSETS).as_posix() for path in (ASSETS / "photos").glob("*.webp")}, photos)

    def test_french_names_are_unique_per_species_except_documented_shared_names(self):
        from collections import defaultdict
        index = json.loads((ASSETS / "catalogue.json").read_text(encoding="utf-8"))
        by_name = defaultdict(list)
        for entry in index["species"]:
            sheet = json.loads((ASSETS / entry["sheet"]).read_text(encoding="utf-8"))
            if sheet["name"]["fr"]:
                by_name[sheet["name"]["fr"]].append(sheet["scientificName"])
        shared = {name: species for name, species in by_name.items() if len(species) > 1}
        self.assertEqual(shared, {})
        betulicola = json.loads((ASSETS / "species/boletus-betulicola.json").read_text(encoding="utf-8"))
        self.assertEqual(betulicola["name"]["fr"], "Cèpe des bouleaux")
        self.assertNotIn("Cèpe de Bordeaux", betulicola["aliases"])

    def test_the_included_french_classics_are_bundled(self):
        index = json.loads((ASSETS / "catalogue.json").read_text(encoding="utf-8"))
        by_id = {entry["id"] for entry in index["species"]}
        self.assertIn("craterellus-cornucopioides", by_id)
        sheet = json.loads((ASSETS / "species/craterellus-cornucopioides.json").read_text(encoding="utf-8"))
        self.assertTrue(sheet["name"]["fr"], "la trompette doit avoir un nom français")
        for species in ("armillaria-mellea", "lactarius-sanguifluus", "russula-cyanoxantha",
                       "russula-vesca", "suillus-luteus", "leccinum-versipelle",
                       "agaricus-augustus", "lycoperdon-excipuliforme"):
            self.assertIn(species, by_id, species)

    def test_lepiota_castanea_keeps_the_lethal_ars_warning(self):
        entry = self.entries["lepiota-castanea"]
        sheet = json.loads((ASSETS / entry["sheet"]).read_text(encoding="utf-8"))
        self.assertEqual(entry["edibility"], "deadly")
        self.assertTrue(any(vote["source"] == "ars-normandie" and vote["value"] == "deadly"
                            for vote in sheet["edibility"]["votes"]))

    def test_gyromitra_keeps_the_lethal_french_warning(self):
        entry = self.entries["gyromitra-esculenta"]
        sheet = json.loads((ASSETS / entry["sheet"]).read_text(encoding="utf-8"))
        self.assertEqual(entry["edibility"], "deadly")
        self.assertTrue(any(vote["source"] == "mnhn" and vote["value"] == "deadly"
                            for vote in sheet["edibility"]["votes"]))
        self.assertNotEqual(self.entries["morchella-esculenta"]["edibility"], "edible")


if __name__ == "__main__":
    unittest.main()
