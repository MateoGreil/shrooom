import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))

import wikiformat
from sync_catalogue import extract_formatted_text, extract_text

TITLE = "Exemple de champignon"
REVISION = "https://fr.wikipedia.org/w/index.php?oldid=123"


class WikiFormattingTest(unittest.TestCase):
    def test_keeps_inline_formatting_and_article_and_citation_links(self):
        html = (
            '<p>Un <b>champignon</b>, <i lang="la">Fungus test</i>, <q>une citation</q> &amp; '
            'H<sub>2</sub>O, XIX<sup>e</sup>. '
            '<a href="/wiki/Hym%C3%A9nium">Article</a> <a href="./Stipe">Stipe</a> '
            '<a href="//bibliotheque.example.org/source?x=1&amp;y=2">Source</a> '
            '<a href="https://example.org/?a=1&amp;b=2">Extérieur</a> '
            '<a href="/wiki/Exemple_de_champignon#R%C3%A9partition">renvoi</a> '
            '<a href="/wiki/Autre#Section">autre</a>'
            '<sup class="reference"><a href="#cite_note-test"><span class="cite-bracket">[</span>1]</a></sup>.</p>'
        )
        self.assertEqual(wikiformat.extract(html, TITLE, REVISION), {"intro": (
            '<p>Un <b>champignon</b>, <i lang="la">Fungus test</i>, <q>une citation</q> &amp; '
            'H<sub>2</sub>O, XIX<sup>e</sup>. '
            '<a href="https://fr.wikipedia.org/wiki/Hym%C3%A9nium">Article</a> '
            '<a href="https://fr.wikipedia.org/wiki/Stipe">Stipe</a> '
            '<a href="https://bibliotheque.example.org/source?x=1&amp;y=2">Source</a> '
            '<a href="https://example.org/?a=1&amp;b=2">Extérieur</a> '
            f'<a href="{REVISION}#R%C3%A9partition">renvoi</a> '
            '<a href="https://fr.wikipedia.org/wiki/Autre#Section">autre</a>'
            f'<sup><a href="{REVISION}#cite_note-test">[1]</a></sup>.</p>'
        )})

    def test_keeps_typography_without_allowing_arbitrary_source_css(self):
        html = (
            '<p><span style="font-style: italic; font-weight:bold; color:red; '
            'background-image:url(https://example.org/tracker)">Nom</span> '
            '<span style="text-decoration:underline">Souligné</span></p>'
        )
        self.assertEqual(wikiformat.extract(html, TITLE, REVISION), {"intro": (
            '<p><span style="font-style:italic;font-weight:bold">Nom</span> '
            '<span style="text-decoration:underline">Souligné</span></p>'
        )})

    def test_keeps_selected_subtrees_and_separates_notes_from_navigation(self):
        html = """
        <div class="mw-parser-output">
          <p>Introduction.</p>
          <div class="mw-heading mw-heading2"><h2><span class="mw-headline">Description</span></h2></div>
          <h3>Chapeau et <i>stipe</i></h3><dl><dt>Chapeau</dt><dd>Brun</dd></dl>
          <div class="mw-heading mw-heading3"><h3>Espèces similaires</h3></div><p>À ne pas confondre.</p>
          <h4>Genre voisin</h4><ul><li>Exemple</li></ul>
          <h3>Spores</h3><table class="wikitable"><caption>Mesures</caption><tbody><tr>
            <th colspan="2" scope="colgroup">Diamètre</th><td rowspan="2">5 µm</td><td></td>
          </tr></tbody></table>
          <h2>Description microscopique</h2><p>Microscope.</p>
          <h2>Habitat et répartition</h2><p>Sous les chênes.</p>
          <h2>Comestibilité</h2><p>Inconnue.</p>
          <h2>Notes et références</h2><div class="mw-references-wrap">
            <ol class="references" start="2"><li><span class="mw-cite-backlink"><a href="#cite_ref-test">↑</a></span>
            <cite>Une étude</cite></li></ol>
          </div>
          <h2>Voir aussi</h2><h3>Liens externes</h3><ul><li>Navigation.</li></ul>
          <h3>Bibliographie</h3><ul><li><a href="https://example.org/ouvrage">Un ouvrage</a></li></ul>
          <h2>Unrelated</h2><p>Not selected.</p>
        </div>
        """
        rich = wikiformat.extract(html, TITLE, REVISION)
        self.assertEqual(set(rich), {"intro", "description", "habitat", "edibility", "lookalikes", "references"})
        self.assertEqual(rich["intro"], "<p>Introduction.</p>")
        self.assertIn("<h2>Description</h2>", rich["description"])
        self.assertIn("<h3>Chapeau et <i>stipe</i></h3>\n<dl><dt>Chapeau</dt><dd>Brun</dd></dl>", rich["description"])
        self.assertIn('<th colspan="2" scope="colgroup">Diamètre</th><td rowspan="2">5 µm</td><td></td>', rich["description"])
        self.assertIn('<h2>Description microscopique</h2>', rich["description"])
        self.assertNotIn("Espèces similaires", rich["description"])
        self.assertIn("<h4>Genre voisin</h4>\n<ul><li>Exemple</li></ul>", rich["lookalikes"])
        self.assertIn('<ol start="2">', rich["references"])
        self.assertIn(f'<a href="{REVISION}#cite_ref-test">↑</a>', rich["references"])
        self.assertIn("<h3>Bibliographie</h3>", rich["references"])
        self.assertNotIn("Navigation.", rich["references"])
        self.assertNotIn("Not selected.", "".join(rich.values()))

    def test_moves_a_reference_list_without_a_heading_to_references(self):
        html = '<div><p>Intro.</p><h2>Description</h2><p>Corps.</p><ol class="references"><li>Note.</li></ol></div>'
        self.assertEqual(wikiformat.extract(html, TITLE, REVISION), {
            "intro": "<p>Intro.</p>", "description": "<h2>Description</h2>\n<p>Corps.</p>",
            "references": "<ol><li>Note.</li></ol>",
        })

    def test_strips_active_content_and_template_chrome_but_keeps_media_captions(self):
        html = """
        <div class="bandeau-container"><h2>Description</h2>Navigation</div>
        <table class="taxobox_v3"><tr><td>Infobox</td></tr></table>
        <p style="background:url(https://example.org/tracker)" onclick="run()">
          <a href="javascript:run()">one</a><a href="java&#x09;script:run()">two</a>
          <a href="data:text/html,run()">three</a><a href="https:relative">four</a>
          <a href="https://example.org/source" download ping="https://example.org/track">five</a>
          <a href="https://example.org@other.example/path">six</a>
          <span class="italique">Fungus</span>
        </p>
        <script>visibleScript</script><style>visibleStyle</style><link rel="stylesheet" href="/wiki/styles">
        <iframe src="https://example.org/frame">visibleFrame</iframe>
        <form action="https://example.org/submit"><input>visibleForm</form>
        <svg><text>visibleSvg</text></svg><video src="/v" autoplay><source src="/v">visibleVideo</video>
        <figure><a href="/wiki/Fichier:X"><img src="/x" srcset="/y 2x"></a>
          <figcaption>La <a href="/wiki/Spore">spore</a> (<em>détail</em>)</figcaption></figure>
        <figure><img src="/other"></figure>
        <ul class="gallery"><li class="gallerybox"><div class="thumb"><img src="/x"></div>
          <div class="gallerytext">Asques</div></li></ul>
        <div class="navbox"><p>visibleNavbox</p></div>
        """
        rich = wikiformat.extract(html, TITLE, REVISION)
        self.assertEqual(set(rich), {"intro"})
        intro = rich["intro"]
        self.assertIn("onetwo", intro)
        self.assertIn("threefour", intro)
        self.assertIn('<a href="https://example.org/source">five</a>', intro)
        self.assertIn("<i>Fungus</i>", intro)
        self.assertEqual(intro.count("<figure>"), 1)
        self.assertIn('<figcaption>La <a href="https://fr.wikipedia.org/wiki/Spore">spore</a> (<em>détail</em>)</figcaption>', intro)
        self.assertIn("<div>Asques</div>", intro)
        for excluded in ("visible", "Navigation", "Infobox", "javascript:", "data:", "https:relative", "other.example",
                         "<img", "<svg", "<video", "<iframe", "<form", "<style", "<link", " style=", " src=", " srcset=",
                         " onclick=", " autoplay", " ping=", " download", "Fichier:X"):
            with self.subTest(excluded=excluded):
                self.assertNotIn(excluded, intro)

    def test_hidden_style_and_red_links_do_not_become_visible_or_active(self):
        html = (
            '<p>Visible <span style=" DISPLAY : /* details */ NONE !important;">hidden one</span>'
            '<span style="color:red; visibility:Hidden">hidden two</span>'
            '<span style="font-style:italic;--display:none">italic</span> '
            '<a class="new" href="/w/index.php?title=Missing&amp;redlink=1">red link</a> '
            '<a href="/w/index.php?title=Missing&amp;action=edit&amp;redlink=1">another red link</a></p>'
        )
        self.assertEqual(wikiformat.extract(html, TITLE, REVISION), {
            "intro": '<p>Visible <span style="font-style:italic">italic</span> red link another red link</p>',
        })

    def test_preserves_safe_citation_ids_and_links_to_the_pinned_source(self):
        html = (
            '<p>Intro <sup id="cite_ref-Émile_&amp;_Cie_1-0" class="reference">'
            '<a href="#cite_note-%C3%89mile_%26_Cie-1">[1]</a></sup>.</p>'
            '<h2>Notes</h2><ol class="references">'
            '<li id="cite_note-Émile_&amp;_Cie-1" onclick="bad()">'
            '<a href="/wiki/Exemple_de_champignon#cite_ref-%C3%89mile_%26_Cie_1-0">↑</a> Une étude</li>'
            '<li><a id="cite_note-empty-2"></a>Anchor</li>'
            '</ol>'
        )
        rich = wikiformat.extract(html, TITLE, REVISION)
        self.assertEqual(rich["intro"], (
            f'<p>Intro <sup id="cite_ref-Émile_&amp;_Cie_1-0">'
            f'<a href="{REVISION}#cite_note-%C3%89mile_%26_Cie-1">[1]</a></sup>.</p>'
        ))
        self.assertIn('<li id="cite_note-Émile_&amp;_Cie-1">', rich["references"])
        self.assertIn(f'<a href="{REVISION}#cite_ref-%C3%89mile_%26_Cie_1-0">↑</a>', rich["references"])
        self.assertIn('<li><span id="cite_note-empty-2"></span>Anchor</li>', rich["references"])
        self.assertNotIn('onclick', rich["references"])

    def test_unrelated_or_unsafe_ids_are_removed_but_anchor_text_survives(self):
        html = (
            '<p id="unrelated">Text <span id="cite_note-stuff other">one</span> '
            '<span id="cite_note-evil&quot; onclick=&quot;bad()">two</span> '
            '<span id="cite_ref-">three</span> <span id="cite_ref-abc&amp;lt;">four</span> '
            '<a id="cite_ref-safe" href="javascript:bad()">five</a> '
            '<a id="cite_ref-red" class="new" href="#cite_note-1">six</a></p>'
        )
        self.assertEqual(wikiformat.extract(html, TITLE, REVISION), {"intro": (
            '<p>Text one two three four <span id="cite_ref-safe">five</span> '
            '<span id="cite_ref-red">six</span></p>'
        )})

    def test_rich_extraction_does_not_change_plaintext(self):
        page = {"title": TITLE, "revisionId": 123, "text": (
            '<p>Fungus<sup><a href="#cite_note-1">1</a></sup>.</p>'
            '<h2>Description</h2><h3>Chapeau</h3><p><b>Brun</b>.</p>'
        )}
        self.assertEqual(extract_text(page), {"intro": "Fungus.", "description": "Brun."})
        self.assertIn("<h3>Chapeau</h3>", extract_formatted_text(page)["description"])
        self.assertIn(f'{REVISION}#cite_note-1', extract_formatted_text(page)["intro"])


if __name__ == "__main__":
    unittest.main()
