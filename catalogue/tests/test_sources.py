import sys
from pathlib import Path
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))

import sync_catalogue
import wikimedia
from rules import Vote
from sync_catalogue import Candidate, add_synonyms, authorship, build_names, edibility_votes, is_acceptable_photo

ENTITY = {
    "id": "Q1",
    "claims": {
        "P225": [{"mainsnak": {"datavalue": {"value": "Amanita phalloides"}}}],
        "P105": [{"mainsnak": {"datavalue": {"value": {"id": "Q7432"}}}}],
        "P789": [{"mainsnak": {"datavalue": {"value": {"id": "Q19888591"}}}}],
        "P1843": [
            {"mainsnak": {"datavalue": {"value": {"text": "amanite phalloïde", "language": "fr"}}}},
            {"mainsnak": {"datavalue": {"value": {"text": "death cap", "language": "en"}}}},
        ],
    },
    "labels": {"fr": {"value": "amanite phalloïde"}},
    "aliases": {"fr": [{"value": "oronge verte"}]},
    "sitelinks": {"frwiki": {"title": "Amanite phalloïde"}, "enwiki": {"title": "Amanita phalloides"}},
}


class EntityTest(unittest.TestCase):
    def test_scientific_name_comes_from_the_taxon_name_claim(self):
        self.assertEqual(wikimedia.scientific_name(ENTITY), "Amanita phalloides")

    def test_scientific_name_falls_back_to_the_english_title(self):
        entity = {"sitelinks": {"enwiki": {"title": "Boletus edulis (species)"}}}
        self.assertEqual(wikimedia.scientific_name(entity), "Boletus edulis")

    def test_species_rank_or_taxon_type_marks_a_species(self):
        self.assertTrue(wikimedia.is_species(ENTITY))
        self.assertTrue(wikimedia.is_species({"claims": {"P31": [{"mainsnak": {"datavalue": {"value": {"id": "Q16521"}}}}]}}))
        self.assertFalse(wikimedia.is_species({"claims": {"P105": [{"mainsnak": {"datavalue": {"value": {"id": "Q34740"}}}}]}}))

    def test_common_names_and_sitelinks(self):
        self.assertEqual(wikimedia.common_names(ENTITY, "fr"), ["amanite phalloïde"])
        self.assertEqual(wikimedia.aliases(ENTITY, "fr"), ["oronge verte"])
        self.assertEqual(wikimedia.sitelink(ENTITY, "frwiki"), "Amanite phalloïde")


class MycomorphboxTest(unittest.TestCase):
    WIKITEXT = (
        "Lead paragraph.\n"
        "{{mycomorphbox | name = ''Amanita muscaria'' | whichGills = free | capShape = convex | capShape2 = flat\n"
        "| ecologicalType = mycorrhizal | howEdible = poisonous | howEdible2 = psychoactive }}\n"
        "'''''Amanita muscaria''''' is a mushroom."
    )

    def test_fields_are_lowercased_and_second_values_merged(self):
        box = wikimedia.mycomorphbox(self.WIKITEXT)
        self.assertEqual(box["howedible"], ["poisonous", "psychoactive"])
        self.assertEqual(box["capshape"], ["convex", "flat"])
        self.assertEqual(box["ecologicaltype"], ["mycorrhizal"])

    def test_missing_box_gives_no_fields(self):
        self.assertEqual(wikimedia.mycomorphbox("Just text."), {})
        self.assertEqual(wikimedia.mycomorphbox(None), {})


class SheetPartsTest(unittest.TestCase):
    def test_edibility_votes_follow_the_most_severe_source(self):
        candidate = Candidate("Q1", ENTITY, "Amanita phalloides", "Amanite phalloïde", "Amanita phalloides", [("source", "edible")])
        report = sync_catalogue.Report()
        result = sync_catalogue.rules.merge_edibility(edibility_votes(candidate, {}, report))
        self.assertEqual(result["value"], "deadly")
        self.assertTrue(result["conflict"])

    def test_french_name_prefers_taxref_then_keeps_the_others_as_aliases(self):
        candidate = Candidate("Q2", {"labels": {}, "aliases": {}}, "Boletus edulis", "Boletus edulis", "Boletus edulis", [])
        vernacular = [
            {"language": "fra", "name": "Cèpe de Bordeaux, Cèpe du Périgord", "source": "TAXREF"},
            {"language": "fra", "name": "Cèpe", "source": "Catalogue of Life"},
            {"language": "eng", "name": "Cep", "source": "Catalogue of Life"},
        ]
        names, aliases = build_names(candidate, vernacular)
        self.assertEqual(names, {"fr": "Cèpe de Bordeaux", "en": "Cep"})
        self.assertEqual(aliases, ["Cèpe du Périgord", "Cèpe"])

    def test_french_title_is_used_when_no_database_has_a_name(self):
        candidate = Candidate("Q3", {"labels": {}, "aliases": {}}, "Sparassis crispa", "Sparassis crépu", None, [])
        names, aliases = build_names(candidate, [])
        self.assertEqual(names, {"fr": "Sparassis crépu", "en": None})
        self.assertEqual(aliases, [])

    def test_synonyms_are_added_without_duplicates(self):
        self.assertEqual(add_synonyms(["Oronge"], ["Agaricus phalloides", "Oronge"], {"scientificName": "Amanita phalloides"}),
                         ["Oronge", "Agaricus phalloides", "Amanita phalloides"])

    def test_authorship_is_what_follows_the_canonical_name(self):
        self.assertEqual(authorship({"scientificName": "Amanita virosa Bertill.", "canonicalName": "Amanita virosa"}), "Bertill.")
        self.assertIsNone(authorship(None))

    def test_photo_needs_an_open_licence_a_jpeg_and_a_reasonable_shape(self):
        photo = {"license": "CC BY-SA 4.0", "mime": "image/jpeg", "width": 1200, "height": 900}
        self.assertTrue(is_acceptable_photo(photo))
        self.assertFalse(is_acceptable_photo({**photo, "license": "CC BY-NC 4.0"}))
        self.assertFalse(is_acceptable_photo({**photo, "mime": "image/png"}))
        self.assertFalse(is_acceptable_photo({**photo, "width": 300}))
        self.assertFalse(is_acceptable_photo({**photo, "width": 6000, "height": 400}))
        self.assertFalse(is_acceptable_photo(None))


if __name__ == "__main__":
    unittest.main()
