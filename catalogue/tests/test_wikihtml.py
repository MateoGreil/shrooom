import sys
from pathlib import Path
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))

from wikihtml import claim_role, html_to_text, lead_text, section_text, split_sections


class HtmlToTextTest(unittest.TestCase):
    def test_keeps_text_and_drops_figures_tables_notes_and_portals(self):
        html = """
        <div class="mw-parser-output">
        <p>Premier <a href="/wiki/X">paragraphe</a> avec une note<sup id="cite_ref-1" class="reference"><a href="#cite_note-1">1</a></sup>.</p>
        <figure class="mw-default-size"><a><img src="x.jpg" /></a><figcaption>Légende de la photo</figcaption></figure>
        <table class="infobox biota"><tr><td>Infobox</td></tr></table>
        <div class="bandeau-portail">Portail Mycologie</div>
        <div class="mw-references-wrap"><ol class="references"><li>Source</li></ol></div>
        <p>Dernier &#233;l&#233;ment &amp; fin.</p>
        </div>
        """
        self.assertEqual(html_to_text(html), "Premier paragraphe avec une note.\nDernier élément & fin.")

    def test_renders_lists_and_definition_lists_line_by_line(self):
        html = "<dl><dt>Chapeau</dt><dd>5 à 15&nbsp;cm</dd><dt>Lames</dt><dd>Libres, blanches</dd></dl><ul><li>Premier</li><li>Second</li></ul>"
        self.assertEqual(html_to_text(html), "Chapeau : 5 à 15 cm\nLames : Libres, blanches\n• Premier\n• Second")

    def test_omits_foreign_language_markup_but_keeps_scientific_names(self):
        html = '<p>Il se nomme <i lang="la">Amanita muscaria</i> <span lang="en">fly agaric</span> en latin.</p>'
        self.assertEqual(html_to_text(html), "Il se nomme Amanita muscaria en latin.")

    def test_preserves_spaces_between_inline_elements(self):
        self.assertEqual(html_to_text("<i>Champignons</i> <a>mortels</a>"), "Champignons mortels")

    def test_line_breaks_inside_a_paragraph_become_new_lines(self):
        self.assertEqual(html_to_text("<p>Ligne un<br />Ligne deux</p>"), "Ligne un\nLigne deux")

    def test_banners_and_citation_brackets_are_removed_from_the_lead(self):
        html = (
            '<div class="bandeau-container metadata homonymie hatnote">« Champignon » redirige ici.</div>'
            '<table class="taxobox_v3"><tr><td>Infobox</td></tr></table>'
            '<p>Amanita ponderosa<sup class="reference"><a href="#note">1</a></sup> est une espèce.</p>'
            '<h2 id="Références">Références</h2><p>Source</p>'
        )
        self.assertEqual(lead_text(html), "Amanita ponderosa est une espèce.")


class SectionsTest(unittest.TestCase):
    HTML = (
        "<p>intro</p>"
        '<h2 id="a">Description</h2><p>Chair blanche.</p>'
        '<h3 id="b">Espèces similaires</h3><p>Ressemble à.</p>'
        '<h2 id="c">Habitat et répartition</h2><p>Sous les chênes.</p>'
        '<h3 id="d">Europe</h3><p>Partout en Europe.</p>'
        '<h2 id="e">Toxicité</h2><p>Mortel.</p>'
    )

    def test_sections_are_split_with_their_level(self):
        self.assertEqual([(s["level"], s["title"]) for s in split_sections(self.HTML)],
                         [(2, "Description"), (3, "Espèces similaires"), (2, "Habitat et répartition"), (3, "Europe"), (2, "Toxicité")])

    def test_a_section_includes_its_unclaimed_subsections_only(self):
        self.assertEqual(section_text(self.HTML, "description"), "Chair blanche.")
        self.assertEqual(section_text(self.HTML, "lookalikes"), "Ressemble à.")
        self.assertEqual(section_text(self.HTML, "habitat"), "Sous les chênes.\nPartout en Europe.")
        self.assertEqual(section_text(self.HTML, "edibility"), "Mortel.")

    def test_a_missing_role_gives_none(self):
        self.assertIsNone(section_text(self.HTML, "missing"))

    def test_each_title_is_claimed_by_one_role(self):
        self.assertEqual(claim_role("Ressemblance avec des espèces comestibles"), "lookalikes")
        self.assertEqual(claim_role("Comestibilité et usages"), "edibility")
        self.assertEqual(claim_role("Habitat et distribution"), "habitat")
        self.assertIsNone(claim_role("Galerie"))


if __name__ == "__main__":
    unittest.main()
