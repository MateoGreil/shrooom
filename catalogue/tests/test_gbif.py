import sys
import unittest
from pathlib import Path
from unittest.mock import Mock, call

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))

import gbif
from http_cache import FetchError


def page(offset, final, *results):
    return {"offset": offset, "limit": 200, "endOfRecords": final, "results": list(results)}


class GbifPaginationTest(unittest.TestCase):
    def test_synonyms_follow_short_pages_and_keep_legacy_first_page_url(self):
        fetcher = Mock()
        fetcher.get_json.side_effect = [
            page(0, False, {"scientificName": "X zeta"}),
            page(1, False, {"scientificName": "X alpha"}, {"scientificName": "X zeta"}),
            page(3, True, {"scientificName": "X beta"}),
        ]
        self.assertEqual(gbif.synonyms(fetcher, 42), ["X alpha", "X beta", "X zeta"])
        base = "https://api.gbif.org/v1/species/42/synonyms?limit=200"
        self.assertEqual(fetcher.get_json.call_args_list, [call(base), call(base + "&offset=1"), call(base + "&offset=3")])

    def test_vernacular_names_follow_server_end_flag(self):
        fetcher = Mock()
        fetcher.get_json.side_effect = [
            page(0, False, {"language": "fra", "vernacularName": " Premier ", "source": "TAXREF"}),
            page(1, True, {"language": "fra", "vernacularName": "Second"}),
        ]
        self.assertEqual(gbif.vernacular_names(fetcher, 42), [
            {"language": "fra", "name": "Premier", "source": "TAXREF"},
            {"language": "fra", "name": "Second", "source": ""},
        ])
        base = "https://api.gbif.org/v1/species/42/vernacularNames?limit=300"
        self.assertEqual(fetcher.get_json.call_args_list, [call(base), call(base + "&offset=1")])

    def test_explicit_empty_final_page_is_valid(self):
        fetcher = Mock(**{"get_json.return_value": page(0, True)})
        self.assertEqual(gbif.synonyms(fetcher, 42), [])
        fetcher.get_json.assert_called_once()

    def test_missing_or_nonadvancing_pages_are_not_silent_success(self):
        for invalid in (None, {}, {"offset": 0, "results": []}, page(0, False), page(3, True), page(0, True, "not a record")):
            fetcher = Mock(**{"get_json.return_value": invalid})
            with self.subTest(invalid=invalid), self.assertRaises(FetchError):
                gbif.synonyms(fetcher, 42)
            fetcher.get_json.assert_called_once()

    def test_next_page_failure_is_not_a_partial_result(self):
        fetcher = Mock()
        fetcher.get_json.side_effect = [page(0, False, {"scientificName": "X alpha"}), FetchError("Unavailable")]
        with self.assertRaisesRegex(FetchError, "Unavailable"):
            gbif.synonyms(fetcher, 42)


if __name__ == "__main__":
    unittest.main()
