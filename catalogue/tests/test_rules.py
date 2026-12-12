import sys
from pathlib import Path
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))

from rules import Vote, clean_author, dedupe, is_allowed_license, merge_edibility, season_months, slugify, split_name_list


class MergeEdibilityTest(unittest.TestCase):
    def test_deadly_wins_over_every_other_verdict(self):
        votes = [Vote("a", "edible", None, "edible"), Vote("b", "poisonous", None, "poisonous"), Vote("c", "deadly", None, "deadly")]
        self.assertEqual(merge_edibility(votes)["value"], "deadly")

    def test_edible_against_poisonous_is_disputed(self):
        result = merge_edibility([Vote("a", "edible", None, "edible"), Vote("b", "poisonous", None, "poisonous")])
        self.assertEqual(result["value"], "disputed")
        self.assertTrue(result["conflict"])

    def test_any_deadly_verdict_wins_and_keeps_the_conflict(self):
        result = merge_edibility([Vote("a", "edible", None, "edible"), Vote("b", "edible", None, "edible"), Vote("c", "deadly", None, "deadly")])
        self.assertEqual(result["value"], "deadly")
        self.assertTrue(result["conflict"])

    def test_deadly_is_not_a_conflict_with_poisonous(self):
        result = merge_edibility([Vote("a", "poisonous", None, "poisonous"), Vote("b", "deadly", None, "deadly")])
        self.assertEqual(result["value"], "deadly")
        self.assertFalse(result["conflict"])

    def test_no_verdict_gives_unknown(self):
        result = merge_edibility([Vote("a", None, "caution", "caution")])
        self.assertEqual(result["value"], "unknown")
        self.assertEqual(result["flags"], ["caution"])
        self.assertEqual(result["votes"], [{"source": "a", "value": "caution"}])

    def test_flags_are_sorted_and_unique(self):
        votes = [Vote("a", "edible", "choice", "choice"), Vote("b", "edible", "requiresCooking", "x"), Vote("c", "edible", "choice", "choice")]
        result = merge_edibility(votes)
        self.assertEqual(result["flags"], ["choice", "requiresCooking"])
        self.assertEqual(result["value"], "unknown")


class SeasonTest(unittest.TestCase):
    def test_months_reaching_a_share_of_the_peak_are_kept(self):
        counts = [100, 0, 0, 0, 0, 800, 4700, 15000, 26000, 18000, 3900, 300]
        self.assertEqual(season_months(counts), [7, 8, 9, 10, 11])

    def test_too_few_observations_give_no_season(self):
        self.assertEqual(season_months([2] * 12), [])

    def test_empty_counts_give_no_season(self):
        self.assertEqual(season_months([0] * 12), [])


class LicenseTest(unittest.TestCase):
    def test_open_licences_are_allowed(self):
        for name in ["CC BY-SA 4.0", "CC BY 2.0", "CC-BY-SA 3.0", "CC0", "Public domain", "CC BY-SA 2.5 Generic"]:
            self.assertTrue(is_allowed_license(name), name)

    def test_restrictive_licences_are_rejected(self):
        for name in ["CC BY-NC 4.0", "CC BY-NC-SA 3.0", "CC BY-ND 2.0", "GFDL", "CC BY-SA 3.0, GFDL", "", None]:
            self.assertFalse(is_allowed_license(name), name)


class AuthorTest(unittest.TestCase):
    def test_commons_boilerplate_is_reduced_to_the_author(self):
        cases = {
            "No machine-readable author provided. Archenzo assumed (based on copyright claims). CC BY-SA 3.0": "Archenzo",
            "BoletusAestivalis.JPG : Archenzo derivative work: Ak ccm ( talk )": "Archenzo ; modifiée par Ak ccm",
            "This image was created by user Dan Molter (shroomydan) at Mushroom Observer , a source for mycological images. You can contact this user here .": "Dan Molter (shroomydan) (Mushroom Observer)",
            "The original uploader was Michaelll at English Wikipedia . ( Original text: Michael Mortensen )": "Michaelll",
            "Luridiformis at en.wikipedia": "Luridiformis",
            "Marshman at the English Wikipedia": "Marshman",
            "en:User:Ben DeRoy": "Ben DeRoy",
            "Photo by Archenzo . Northern Apennine Mountains (Appennino piacentino).": "Archenzo",
            "Jawahar Swaminathan and MSD staff at the European Bioinformatics Institute": "Jawahar Swaminathan and MSD staff at the European Bioinformatics Institute",
        }
        for value, expected in cases.items():
            self.assertEqual(clean_author(value), expected, value)

    def test_plain_author_is_kept(self):
        self.assertEqual(clean_author("  Archenzo "), "Archenzo")


class NamesTest(unittest.TestCase):
    def test_slug_drops_accents_and_punctuation(self):
        self.assertEqual(slugify("Boletus edulis"), "boletus-edulis")
        self.assertEqual(slugify("Lépiota brunneoincarnata (Chatin)"), "lepiota-brunneoincarnata-chatin")

    def test_comma_separated_lists_are_split_and_cleaned(self):
        self.assertEqual(split_name_list("Cèpe de Bordeaux, Cèpe du Périgord,"), ["Cèpe de Bordeaux", "Cèpe du Périgord"])

    def test_dedupe_is_case_insensitive_and_keeps_order(self):
        self.assertEqual(dedupe(["Girolle", "girolle", "Chanterelle"]), ["Girolle", "Chanterelle"])


if __name__ == "__main__":
    unittest.main()
