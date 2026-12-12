import hashlib
import json
import sys
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
from urllib.parse import unquote, urlsplit

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))

from gallery import CatalogTaxa
from sync_catalogue import check_safety_regression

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
        taxa = CatalogTaxa.build([entry['scientificName'] for entry in self.entries.values()], frozenset({'phallacidin'}))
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
                self.assertLessEqual(len(gallery), 10)
                if primary:
                    self.assertEqual(entry["thumbnail"], primary["thumbnail"])
                    photos.add(primary["thumbnail"])
                    with Image.open(ASSETS / primary["thumbnail"]) as thumbnail:
                        self.assertEqual(thumbnail.size, (160, 160))
                else:
                    self.assertIsNone(entry["thumbnail"])
                self.assertEqual(len({photo["file"] for photo in gallery}), len(gallery))
                self.assertEqual(len({hashlib.sha256((ASSETS / photo["file"]).read_bytes()).digest() for photo in gallery}), len(gallery))
                for photo in gallery:
                    photos.add(photo["file"])
                    self.assertTrue(photo["source"].startswith("https://commons.wikimedia.org/"))
                    title = unquote(urlsplit(photo["source"]).path).removeprefix("/wiki/")
                    self.assertFalse(taxa.rejects_title(title, (entry["scientificName"],)), title)
                    self.assertTrue(photo["author"])
                    self.assertTrue(photo["license"])
                    self.assertNotIn("English Wikipedia", photo["author"])
                for vote in sheet["edibility"]["votes"]:
                    if vote["source"] == "wikidata:P789":
                        self.assertIn(vote["rank"], {"normal", "preferred"})
                        self.assertTrue(vote["statement"].startswith(sheet["taxon"]["wikidataId"] + "$"))
                        if not vote.get("references"):
                            self.assertTrue({"caution", "requiresCooking", "allergenic"} & set(sheet["edibility"]["flags"]))
                            self.assertNotEqual(sheet["edibility"]["value"], "edible")
        self.assertEqual(digest.hexdigest()[:12], self.index["contentHash"])
        self.assertEqual({path.relative_to(ASSETS).as_posix() for path in (ASSETS / "photos").glob("*.webp")}, photos)

    def test_french_names_are_unique_per_species(self):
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

    def test_edibility_safety_invariants(self):
        for entry in self.entries.values():
            with self.subTest(species=entry["id"]):
                sheet = json.loads((ASSETS / entry["sheet"]).read_text(encoding="utf-8"))
                votes = sheet["edibility"]["votes"]
                values = {vote["value"] for vote in votes}
                if "deadly" in values:
                    self.assertEqual(sheet["edibility"]["value"], "deadly", votes)
                if sheet["edibility"]["value"] == "edible":
                    self.assertNotIn("poisonous", values, votes)
                    self.assertNotIn("deadly", values, votes)
                    self.assertLessEqual(set(sheet["edibility"]["flags"]), {"choice"}, votes)

    def test_unverified_poisoning_and_cooking_warnings_block_edible(self):
        for species in ("aleuria-aurantia", "imleria-badia", "laetiporus-sulphureus", "lepista-nuda",
                        "lactarius-vellereus", "schizophyllum-commune", "lentinula-edodes",
                        "leccinum-scabrum", "chroogomphus-helveticus", "agaricus-arvensis", "calvatia-gigantea"):
            with self.subTest(species=species):
                self.assertNotEqual(self.entries[species]["edibility"], "edible")

    def test_safety_guard_detects_downgraded_and_missing_ids(self):
        with TemporaryDirectory() as path:
            old = Path(path)
            (old / "catalogue.json").write_text(json.dumps({"species": [
                {"id": "warning", "edibility": "deadly"},
                {"id": "kept", "edibility": "edible"},
            ]}), encoding="utf-8")
            new = [{"id": "warning", "edibility": {"value": "poisonous"}}]
            errors = check_safety_regression(old, new, set())
            self.assertEqual(len(errors), 2)
            self.assertIn("deadly -> poisonous", errors[0])
            self.assertIn("kept:", errors[1])
            self.assertEqual(check_safety_regression(old, new, {"warning", "kept"}), [])

    def test_the_known_lethal_species_stay_deadly(self):
        for species in ("amanita-phalloides", "amanita-virosa", "galerina-marginata",
                        "lepiota-brunneoincarnata", "lepiota-castanea", "gyromitra-esculenta",
                        "cortinarius-orellanus", "paxillus-involutus"):
            with self.subTest(species=species):
                self.assertIn(species, self.entries, species)
                self.assertEqual(self.entries[species]["edibility"], "deadly", species)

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
