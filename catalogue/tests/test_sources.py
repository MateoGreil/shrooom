import sys
import unittest
from pathlib import Path
from unittest.mock import Mock, patch
from urllib.parse import parse_qs, urlsplit

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))

import sync_catalogue
import toxicity
import wikimedia
from gallery import is_acceptable_photo
from http_cache import FetchError
from sync_catalogue import Candidate, add_synonyms, authorship, build_names, resolve_shared_names, _vernacular


def statement(value, rank="normal", **details):
    if isinstance(value, str) and value.startswith("Q"):
        value = {"id": value}
    return {"mainsnak": {"datavalue": {"value": value}}, "rank": rank, **details}


ENTITY = {
    "id": "Q1",
    "claims": {
        "P225": [statement("Amanita phalloides")],
        "P105": [statement("Q7432")],
        "P1843": [statement({"text": "amanite phalloïde", "language": "fr"}),
                  statement({"text": "death cap", "language": "en"})],
    },
    "labels": {"fr": {"value": "amanite phalloïde"}},
    "aliases": {"fr": [{"value": "oronge verte"}]},
    "sitelinks": {"frwiki": {"title": "Amanite phalloïde"}},
}
REFERENCE = {"hash": "ref1", "snaks": {"P248": [{"datavalue": {"value": {"id": "Q42"}}}]}}
IMPORT = {"hash": "ref2", "snaks": {"P143": [{"datavalue": {"value": {"id": "Q328"}}}]}}
EDIBLE_CATEGORY = ("fr.wikipedia:Catégorie:Champignon comestible", "edible")
POISONOUS_CATEGORY = ("fr.wikipedia:Catégorie:Champignon toxique", "poisonous")


def entity_with_edibility(*statements):
    return {**ENTITY, "claims": {**ENTITY["claims"], "P789": statements}}


def verdict(entity, categories=(), article="<p>Une espèce de champignon.</p>", **details):
    candidate = Candidate("Q1", entity, "Amanita phalloides", "Amanite phalloïde", list(categories), **details)
    page = {"text": article, "revisionId": 123, "title": candidate.fr_title} if article else None
    return sync_catalogue.rules.merge_edibility(
        sync_catalogue.edibility_votes(candidate, page, sync_catalogue.Report(), False)
    )


class EntityTest(unittest.TestCase):
    def test_scientific_name_requires_a_taxon_name_claim(self):
        self.assertEqual(wikimedia.scientific_name(ENTITY), "Amanita phalloides")
        self.assertIsNone(wikimedia.scientific_name({"sitelinks": {"frwiki": {"title": "Boletus edulis"}}}))

    def test_species_rank_must_be_explicit_and_active(self):
        self.assertTrue(wikimedia.is_species(ENTITY))
        self.assertTrue(wikimedia.is_species({"claims": {"P105": [statement("Q68947")]}}))
        self.assertFalse(wikimedia.is_species({"claims": {"P31": [statement("Q16521")]}}))
        self.assertFalse(wikimedia.is_species({"claims": {"P105": [statement("Q7432", "deprecated")]}}))
        self.assertFalse(wikimedia.is_species({"claims": {"P105": [statement("Q7432"), statement("Q34740", "preferred")]}}))

    def test_common_names_and_sitelinks(self):
        self.assertEqual(wikimedia.common_names(ENTITY, "fr"), ["amanite phalloïde"])
        self.assertEqual(wikimedia.aliases(ENTITY, "fr"), ["oronge verte"])
        self.assertEqual(wikimedia.sitelink(ENTITY, "frwiki"), "Amanite phalloïde")

    def test_wikidata_request_asks_for_french_metadata_and_claims(self):
        fetcher = Mock()
        fetcher.get_json.return_value = {"entities": {"Q1": ENTITY}}
        self.assertEqual(wikimedia.entities(fetcher, ["Q1"]), {"Q1": ENTITY})
        url = urlsplit(fetcher.get_json.call_args.args[0])
        query = parse_qs(url.query)
        self.assertEqual(url.hostname, "www.wikidata.org")
        self.assertEqual(query["languages"], ["fr"])
        self.assertEqual(query["sitefilter"], ["frwiki"])
        self.assertIn("claims", query["props"][0].split("|"))

    def test_categories_and_explicit_includes_use_french_wikipedia(self):
        fetcher = Mock()

        def fetch(url):
            request = urlsplit(url)
            action = parse_qs(request.query)["action"]
            if action == ["wbgetentities"]:
                return {"entities": {"Q1": ENTITY}}
            self.assertEqual(request.hostname, "fr.wikipedia.org")
            query = parse_qs(request.query)
            if "list" in query:
                return {"query": {"categorymembers": [{"title": "Amanita phalloides", "ns": 0}]}}
            return {"query": {"pages": [{"pageprops": {"wikibase_item": "Q1"}}]}}

        fetcher.get_json.side_effect = fetch
        with (patch.object(toxicity, "mnhn_lethal_names", return_value=["Amanita phalloides"]),
              patch.object(toxicity, "ars_lethal_names", return_value={"amanita phalloides"})):
            selected, _ = sync_catalogue.select_species(fetcher, ["Amanita phalloides"], set(), sync_catalogue.Report().selection)
            with self.assertRaises(FetchError):
                sync_catalogue.select_species(fetcher, [], {"amanita phalloides"}, sync_catalogue.Report().selection)
        self.assertEqual(len(selected), 1)
        self.assertTrue(selected[0].mnhn_lethal)
        self.assertTrue(selected[0].ars_lethal)


class EdibilitySourceTest(unittest.TestCase):
    def test_unrefenced_warnings_override_referenced_edibility(self):
        edible = statement("Q654236", id="Q1$edible", references=[REFERENCE])
        for qid, expected in (("Q359511", "poisonous"), ("Q19888591", "deadly"), ("Q4317894", "unknown")):
            with self.subTest(qid=qid):
                entity = entity_with_edibility(edible, statement(qid, id="Q1$warning"))
                result = verdict(entity, [EDIBLE_CATEGORY])
                self.assertEqual(result["value"], expected)
                self.assertIn("caution", result["flags"])

    def test_precautions_in_article_sections_block_edible(self):
        entity = entity_with_edibility(statement("Q654236", id="Q1$edible", references=[REFERENCE]))
        cases = {
            "Gastronomie": "Ne pas consommer ce champignon à l'état cru ou insuffisamment cuit.",
            "Consommation": "La consommation crue de ce champignon peut provoquer des intolérances.",
            "Usage culinaire": "Sa cueillette est plutôt déconseillée.",
            "Cuisine": "Il est déconseillé d'en manger de grandes quantités.",
        }
        for title, prose in cases.items():
            with self.subTest(title=title):
                article = f"<p>Introduction.</p><h2>{title}</h2><p>{prose}</p>"
                self.assertNotEqual(verdict(entity, [EDIBLE_CATEGORY], article=article)["value"], "edible")

    def test_edible_category_is_only_a_cross_check(self):
        self.assertEqual(verdict(ENTITY, [EDIBLE_CATEGORY])["value"], "unknown")
        self.assertEqual(verdict(ENTITY, [POISONOUS_CATEGORY])["value"], "poisonous")
        referenced = entity_with_edibility(statement("Q654236", id="Q1$statement", references=[REFERENCE]))
        self.assertEqual(verdict(referenced)["value"], "unknown")
        self.assertEqual(verdict(referenced, [EDIBLE_CATEGORY], article=None)["value"], "unknown")
        result = verdict(referenced, [EDIBLE_CATEGORY])
        self.assertEqual(result["value"], "edible")
        self.assertEqual(result["votes"][-1], {"source": "wikidata:P789", "value": "edible", "rank": "normal",
                                               "statement": "Q1$statement", "references": ["ref1"]})

    def test_unreferenced_deprecated_and_imported_claims_do_not_confirm_edibility(self):
        for claim in (statement("Q654236"), statement("Q654236", references=[IMPORT]),
                      statement("Q654236", "deprecated", references=[REFERENCE])):
            with self.subTest(claim=claim):
                self.assertEqual(verdict(entity_with_edibility(claim), [EDIBLE_CATEGORY])["value"], "unknown")

    def test_qualified_and_cooked_only_claims_cannot_show_as_edible(self):
        plain = statement("Q654236", references=[REFERENCE])
        cooked = statement("Q62102033", references=[REFERENCE])
        qualified = statement("Q19888517", "preferred", references=[REFERENCE], qualifiers={"P518": [{}]})
        self.assertEqual(verdict(entity_with_edibility(cooked), [EDIBLE_CATEGORY])["value"], "unknown")
        self.assertEqual(verdict(entity_with_edibility(plain, cooked), [EDIBLE_CATEGORY])["value"], "unknown")
        result = verdict(entity_with_edibility(plain, qualified), [EDIBLE_CATEGORY])
        self.assertEqual(result["value"], "unknown")
        self.assertEqual(result["flags"], ["caution"])

    def test_french_cooking_warning_blocks_an_affirmative_p789_claim(self):
        plain = statement("Q654236", references=[REFERENCE])
        article = "<p>Un champignon.</p><h2>Comestibilité</h2><p>C'est un comestible mais il est toxique cru.</p>"
        result = verdict(entity_with_edibility(plain), [EDIBLE_CATEGORY], article=article)
        self.assertEqual(result["value"], "unknown")
        self.assertIn("requiresCooking", result["flags"])

    def test_preferred_rank_does_not_erase_a_referenced_lethal_statement(self):
        edible = statement("Q654236", "preferred", references=[REFERENCE])
        deadly = statement("Q19888591", references=[REFERENCE])
        self.assertEqual(verdict(entity_with_edibility(edible, deadly), [EDIBLE_CATEGORY])["value"], "deadly")

    def test_mnhn_warning_beats_conditional_claim_even_without_an_article(self):
        cooked = statement("Q62102033", references=[REFERENCE])
        result = verdict(entity_with_edibility(cooked), [POISONOUS_CATEGORY], article=None, mnhn_lethal=True)
        self.assertEqual(result["value"], "deadly")
        self.assertEqual(result["votes"][1], {"source": "mnhn", "value": "deadly", "references": [toxicity.MNHN_URL]})

    def test_french_article_death_warning_is_attributed_to_its_revision(self):
        text = "<h2>Toxicité</h2><p>Ce champignon est considéré comme potentiellement mortel.</p>"
        result = verdict(ENTITY, [POISONOUS_CATEGORY], article=text)
        self.assertEqual(result["value"], "deadly")
        self.assertEqual(result["votes"][-1], {"source": "fr.wikipedia:article", "value": "deadly",
                                               "references": ["https://fr.wikipedia.org/w/index.php?oldid=123"]})

    def test_article_mentions_of_other_taxa_or_negative_statements_are_not_lethal_votes(self):
        for article in ("<p>Ce champignon est toxique, mais non mortel.</p>",
                        "<p>Ce champignon est confondu avec un champignon mortel.</p>",
                        "<p>Ne pas confondre avec la Galère marginée qui est mortelle.</p>"):
            with self.subTest(article=article):
                self.assertEqual(verdict(ENTITY, [POISONOUS_CATEGORY], article=article)["value"], "poisonous")

    def test_ars_parser_keeps_confirmed_species_from_the_lethal_table_only(self):
        text = """
        Liste d'espèces avec intoxications
        • Amanita muscaria
        CHAMPIGNONS MORTELS avec un syndrome phalloïdien :
        • Amanita phalloïdes
        • Lepiota josserandii = Lepiota subincarnata
        • Lepiota castanea
        • Lepiota cristata (suspecte)
        • Galerina marginata
Par prudence toutes les petites lépiotes ne sont pas à consommer.
        • Amanita fulva
        """
        table = toxicity.phalloid_table_names(text)
        self.assertEqual(table.names, {
            "amanita phalloides", "lepiota josserandii", "lepiota subincarnata", "lepiota castanea", "galerina marginata",
        })
        self.assertEqual(table.bullets, 4)
        self.assertEqual(toxicity.phalloid_table_names("• Amanita phalloides").names, set())

    def test_ars_parser_rejoins_split_epithets_and_rejects_incomplete_tables(self):
        text = (
            "CHAMPIGNONS MORTELS avec un syndrome phalloïdien :\n"
            "• Lepiota brunneo incarnata\n"
            "• Lepiota brunneo lilacea\n"
            "• Lepiota pseudo helveola\n\n"
            "Par prudence toutes les petites lépiotes"
        )
        table = toxicity.phalloid_table_names(text)
        self.assertEqual(table.names, {"lepiota brunneoincarnata", "lepiota brunneolilacea", "lepiota pseudohelveola"})
        self.assertEqual(table.bullets, 3)
        incomplete = text.replace("• Lepiota pseudo helveola\n", "• Espèce au nom illisible\n")
        fetcher = Mock()
        fetcher.get.return_value = b"pdf-bytes"
        import io as io_module
        class _Page:
            def extract_text(self): return incomplete
        class _Reader:
            pages = [_Page()]
        import sys
        fake_module = type(sys)("pypdf_stub")
        fake_module.PdfReader = lambda raw: _Reader()
        sys.modules["pypdf"] = fake_module
        try:
            with self.assertRaises(FetchError):
                toxicity.ars_lethal_names(fetcher)
        finally:
            del sys.modules["pypdf"]

    def test_mnhn_parser_reads_only_the_named_lethal_section(self):
        fetcher = Mock()
        fetcher.get.return_value = f"""
        <h2>{toxicity.MNHN_LETHAL_HEADING}</h2>
        <h3>Gyromitre (<em>Gyromitra esculenta</em>)</h3><p>Comparée à <em>Morchella esculenta</em>.</p>
        <h3>{toxicity.MNHN_LEPIOTA_HEADING}</h3><p>La Galère marginée (<em>Galerina marginata</em>).</p>
        <h2>Les champignons toxiques</h2><h3><em>Amanita pantherina</em></h3>
        """.encode()
        self.assertEqual(toxicity.mnhn_lethal_names(fetcher), ["Gyromitra esculenta", "Galerina marginata"])
        fetcher.get.assert_called_once_with(toxicity.MNHN_URL)
        fetcher.get.return_value = b"<h2>Un autre article</h2>"
        with self.assertRaises(FetchError):
            toxicity.mnhn_lethal_names(fetcher)


class SheetPartsTest(unittest.TestCase):
    def test_french_name_prefers_taxref_then_keeps_the_others_as_aliases(self):
        candidate = Candidate("Q2", {}, "Boletus edulis", "Boletus edulis", [])
        vernacular = [
            {"language": "fra", "name": "Cèpe de Bordeaux, Cèpe du Périgord", "source": "TAXREF"},
            {"language": "fr", "name": "Cèpe", "source": "Catalogue of Life"},
            {"language": "eng", "name": "Penny bun", "source": "Catalogue of Life"},
        ]
        names, aliases, _ = build_names(candidate, vernacular, {"boletus edulis"})
        self.assertEqual(names, {"fr": "Cèpe de Bordeaux"})
        self.assertEqual(aliases, ["Cèpe du Périgord", "Cèpe"])

    def test_french_title_is_used_when_no_database_has_a_name(self):
        candidate = Candidate("Q3", {}, "Sparassis crispa", "Sparassis crépu", [])
        names, aliases, _ = build_names(candidate, [], {"sparassis crispa"})
        self.assertEqual(names, {"fr": "Sparassis crépu"})
        self.assertEqual(aliases, [])

    def test_scientific_names_never_become_french_names(self):
        candidate = Candidate("Q5", {}, "Lycoperdon pyriforme", "Lycoperdon pyriforme", [])
        scientific = {"lycoperdon pyriforme", "apioperdon pyriforme (schaeff.) vizzini", "apioperdon pyriforme"}
        names, _, candidates = build_names(
            candidate,
            [
                {"language": "fr", "name": "Apioperdon pyriforme", "source": "TAXREF"},
                {"language": "fr", "name": "Vesse de loup en poire", "source": "Catalogue of Life"},
            ],
            scientific,
            genus="Apioperdon",
        )
        self.assertEqual(names, {"fr": "Vesse de loup en poire"})
        self.assertEqual(candidates, ["Vesse de loup en poire"])
        wikidata_label = Candidate("Q8", {}, "Lycoperdon pyriforme", "Lycoperdon pyriforme", [])
        names, _, candidates = build_names(
            wikidata_label, [], scientific, genus="Apioperdon",
        )
        self.assertEqual(names, {"fr": None})
        self.assertEqual(candidates, [])
        hapalopilus = Candidate("Q9", {}, "Hapalopilus nidulans", "Hapalopilus nidulans", [])
        names, _, candidates = build_names(
            hapalopilus,
            [{"language": "fr", "name": "Polypore rutilant nimbe", "source": "TAXREF"}],
            {"hapalopilus nidulans", "hapalopilus rutilans"},
            genus="Hapalopilus",
        )
        self.assertEqual(names, {"fr": "Polypore rutilant nimbe"})

    def test_infraspecific_titles_and_trailing_articles_are_cleaned(self):
        candidate = Candidate("Q6", {}, "Boletus clavipes", "Boletus edulis var. clavipes", [])
        names, _, candidates = build_names(candidate, [], {"boletus clavipes"})
        self.assertEqual(names, {"fr": None})
        self.assertEqual(candidates, [])
        candidate = Candidate("Q7", {}, "Lactarius sanguifluus", "Lactaire sanguin", [])
        names, _, candidates = build_names(
            candidate, [{"language": "fr", "name": "Sanguin (Le)", "source": "TAXREF"}], {"lactarius sanguifluus"},
        )
        self.assertEqual(names, {"fr": "Sanguin"})
        self.assertEqual(candidates, ["Sanguin", "Lactaire sanguin"])

    def test_a_species_sharing_a_name_takes_an_unused_one(self):
        def sheet(sid, name, candidates, aliases):
            return {"id": sid, "scientificName": sid.title(), "name": {"fr": name},
                    "aliases": list(aliases), "scientificName": sid.title()}
        brumale = sheet("tuber-brumale", "Truffe", ["Truffe", "Rougeotte", "Truffe musquée"], ["Rougeotte", "Truffe musquée"])
        mesentericum = sheet("tuber-mesentericum", "Truffe", ["Truffe", "Truffe de Lorraine"], ["Truffe de Lorraine"])
        uncinatum = sheet("tuber-uncinatum", "Truffe", ["Truffe"], [])
        resolve_shared_names(
            [brumale, mesentericum, uncinatum],
            {s["id"]: c for s, c in zip((brumale, mesentericum, uncinatum),
                                        (["Truffe", "Rougeotte", "Truffe musquée"], ["Truffe", "Truffe de Lorraine"], ["Truffe"]))},
        )
        self.assertEqual(brumale["name"]["fr"], "Truffe musquée")
        self.assertIn("Truffe", brumale["aliases"])
        self.assertEqual(mesentericum["name"]["fr"], "Truffe de Lorraine")
        self.assertEqual(uncinatum["name"]["fr"], "Truffe")

    def test_vernacular_names_come_from_the_species_own_usage(self):
        taxon = {"usageKey": 6016370, "taxonKey": 5954958}
        fetcher = Mock()
        with patch.object(sync_catalogue.gbif, "vernacular_names", return_value=[]) as vernacular_names:
            self.assertEqual(_vernacular(fetcher, taxon), [])
        vernacular_names.assert_called_once_with(fetcher, 6016370)

    def test_a_name_equal_to_the_scientific_name_is_not_a_common_name(self):
        candidate = Candidate("Q4", {}, "Agaricus urinascens", "Agaricus urinascens", [])
        vernacular = [
            {"language": "fra", "name": "Agaricus urinascens", "source": "TAXREF"},
            {"language": "eng", "name": "almost bluing king bolete", "source": "Catalogue of Life"},
        ]
        names, aliases, _ = build_names(candidate, vernacular, {"agaricus urinascens"})
        self.assertEqual(names, {"fr": None})
        self.assertEqual(aliases, [])

    def test_synonyms_are_added_without_duplicates(self):
        self.assertEqual(add_synonyms(["Oronge"], ["Agaricus phalloides", "Oronge"], {"scientificName": "Amanita phalloides"}),
                         ["Oronge", "Agaricus phalloides", "Amanita phalloides"])

    def test_authorship_is_what_follows_the_canonical_name(self):
        self.assertEqual(authorship({"scientificName": "Amanita virosa Bertill.", "canonicalName": "Amanita virosa"}), "Bertill.")
        self.assertIsNone(authorship(None))

    def test_photo_needs_an_open_licence_a_jpeg_and_a_reasonable_shape(self):
        photo = {"license": "CC BY-SA 4.0", "author": "Nicolas", "mime": "image/jpeg", "width": 1200, "height": 900}
        self.assertTrue(is_acceptable_photo(photo))
        self.assertFalse(is_acceptable_photo({**photo, "author": ""}))
        self.assertTrue(is_acceptable_photo({**photo, "author": "", "license": "CC0"}))
        self.assertFalse(is_acceptable_photo({**photo, "license": "CC BY-NC 4.0"}))
        self.assertTrue(is_acceptable_photo({**photo, "mime": "image/png"}))
        self.assertFalse(is_acceptable_photo({**photo, "mime": "image/svg+xml"}))
        self.assertFalse(is_acceptable_photo({**photo, "width": 180}))
        self.assertFalse(is_acceptable_photo({**photo, "width": 6000, "height": 400}))
        self.assertFalse(is_acceptable_photo(None))


if __name__ == "__main__":
    unittest.main()
