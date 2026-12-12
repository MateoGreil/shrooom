from __future__ import annotations

import re
from collections import defaultdict
from collections.abc import Iterator
from dataclasses import dataclass, field
from html import escape
from html.parser import HTMLParser
from urllib.parse import parse_qs, quote, unquote, urljoin, urlsplit

from wikihtml import VOID_TAGS, claim_role

HEADINGS = {f"h{level}" for level in range(2, 7)}
SECTION_WRAPPERS = {"article", "body", "html", "main", "section"}
WIKI_WRAPPERS = {"mw-heading", "mw-parser-output"}
REFERENCE_CLASSES = {"mw-references-wrap", "references", "references-small", "reflist"}
REFERENCES = re.compile(r"^(?:notes?|références?|bibliographies?|sources?|webographies?)\b", re.IGNORECASE)
NAVIGATION = re.compile(r"^(?:articles? connexes?|liens? externes?|voir aussi|annexes?)\b", re.IGNORECASE)
SKIP_TAGS = {
    "applet", "aside", "audio", "button", "canvas", "embed", "footer", "form", "frame", "frameset", "head",
    "header", "iframe", "map", "math", "nav", "noembed", "noframes", "noscript", "object", "script", "select",
    "style", "svg", "template", "textarea", "video", "xmp",
}
SKIP_CLASSES = {
    "ambox", "autres-projets", "bandeau", "catlinks", "dablink", "ext-phonos", "hatnote", "homonymie", "infobox",
    "magnify", "mbox", "metadata", "mw-editsection", "mw-empty-elt", "mw-jump-link", "mw-toc", "navbox",
    "rellink", "sistersitebox", "stub", "toc", "wikidata-linkback",
}
SKIP_PREFIXES = ("bandeau-", "infobox_", "navbox-", "taxobox")
CSS_COMMENT = re.compile(r"/\*.*?\*/", re.DOTALL)
HIDDEN_STYLE = re.compile(
    r"(?:^|;)\s*(?:display\s*:\s*none|visibility\s*:\s*(?:hidden|collapse))\s*(?:!\s*important\s*)?(?:;|$)",
    re.IGNORECASE,
)
CITATION_ID = re.compile(r"cite_(?:note|ref)-[\w.:&(),–-]{1,512}")
SAFE_TAGS = HEADINGS | {
    "a", "abbr", "b", "bdi", "bdo", "blockquote", "br", "caption", "cite", "code", "col", "colgroup", "dd", "del",
    "div", "dl", "dt", "em", "figcaption", "figure", "hr", "i", "ins", "kbd", "li", "mark", "ol", "p", "pre", "q",
    "rp", "rt", "ruby", "s", "samp", "small", "span", "strong", "sub", "sup", "table", "tbody", "td", "tfoot", "th",
    "thead", "time", "tr", "u", "ul", "var", "wbr",
}
HTML_VOID_TAGS = VOID_TAGS | {"base", "basefont", "bgsound", "frame", "keygen"}
KEEP_EMPTY = {"td", "th", "tr"} | HTML_VOID_TAGS
INTEGER = re.compile(r"-?[0-9]{1,9}")
LANGUAGE = re.compile(r"[A-Za-z0-9]{1,8}(?:-[A-Za-z0-9]{1,8})*")
URL_CONTROL = re.compile(r"[\x00-\x1f\x7f\\]")
TEXT_STYLE_VALUES = {
    "font-style": {"normal", "italic", "oblique"},
    "font-weight": {"normal", "bold", "bolder", "lighter", *(str(weight) for weight in range(100, 1000, 100))},
    "text-decoration": {"none", "underline", "overline", "line-through"},
    "text-align": {"center", "left", "right", "start", "end", "justify"},
    "vertical-align": {"baseline", "sub", "super", "middle"},
}


@dataclass
class Element:
    tag: str
    attrs: dict[str, str | None] = field(default_factory=dict)
    children: list[Element | str] = field(default_factory=list)

    @property
    def classes(self) -> set[str]:
        return set((self.attrs.get("class") or "").split())

    @property
    def excluded(self) -> bool:
        classes = self.classes
        style = self.attrs.get("style") or ""
        return (self.tag in SKIP_TAGS or "hidden" in self.attrs or bool(classes & SKIP_CLASSES)
                or any(name.startswith(SKIP_PREFIXES) for name in classes)
                or bool(HIDDEN_STYLE.search(CSS_COMMENT.sub("", style))))


class ArticleParser(HTMLParser):
    def __init__(self) -> None:
        super().__init__(convert_charrefs=True)
        self.root = Element("")
        self.stack = [self.root]

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        element = Element(tag, dict(attrs))
        self.stack[-1].children.append(element)
        if tag not in HTML_VOID_TAGS:
            self.stack.append(element)

    def handle_startendtag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        self.stack[-1].children.append(Element(tag, dict(attrs)))

    def handle_endtag(self, tag: str) -> None:
        for index in range(len(self.stack) - 1, 0, -1):
            if self.stack[index].tag == tag:
                del self.stack[index:]
                break

    def handle_data(self, data: str) -> None:
        self.stack[-1].children.append(data)


@dataclass
class Section:
    heading: Element | None = None
    body: list[Element | str] = field(default_factory=list)
    subsections: list[Section] = field(default_factory=list)


def _is_section_wrapper(node: Element) -> bool:
    if node.tag in SECTION_WRAPPERS or node.classes & WIKI_WRAPPERS:
        return True
    return node.tag == "div" and any(
        isinstance(child, Element) and (child.tag in HEADINGS or child.classes & WIKI_WRAPPERS)
        for child in node.children
    )


def _article_nodes(element: Element) -> Iterator[Element | str]:
    for child in element.children:
        if isinstance(child, str):
            yield child
        elif not child.excluded:
            if _is_section_wrapper(child):
                yield from _article_nodes(child)
            else:
                yield child


def _section_tree(article: Element) -> Section:
    lead = Section()
    stack = [(1, lead)]
    for node in _article_nodes(article):
        if isinstance(node, Element) and node.tag in HEADINGS:
            level = int(node.tag[1])
            while stack[-1][0] >= level:
                stack.pop()
            section = Section(heading=node)
            stack[-1][1].subsections.append(section)
            stack.append((level, section))
        else:
            stack[-1][1].body.append(node)
    return lead


def _visible_text(node: Element | str) -> str:
    if isinstance(node, str):
        return node
    return "" if node.excluded else "".join(map(_visible_text, node.children))


def _wiki_title(title: str) -> str:
    return " ".join(title.replace("_", " ").split())


@dataclass(frozen=True)
class ArticleLinks:
    title: str
    revision_url: str

    def href(self, raw: str) -> str | None:
        raw = raw.strip()
        if not raw or URL_CONTROL.search(raw):
            return None
        try:
            if raw.startswith("#"):
                return self._fragment(raw[1:])
            link = urlsplit(raw)
            if not link.scheme:
                base = self.revision_url if raw.startswith("?") else urljoin(self.revision_url, "/wiki/")
                link = urlsplit(urljoin(base, raw))
            if (link.scheme not in {"http", "https"} or not link.hostname or link.username is not None
                    or link.port == 0 or any(char.isspace() or char == "%" for char in link.netloc)):
                return None
            revision = urlsplit(self.revision_url)
            if (link.hostname == revision.hostname and link.path == revision.path
                    and "1" in parse_qs(link.query).get("redlink", ())):
                return None
            if link.fragment and self._targets_article(link):
                return self._fragment(link.fragment)
            return link.geturl()
        except ValueError:
            return None

    def _targets_article(self, link) -> bool:
        revision = urlsplit(self.revision_url)
        if link.hostname != revision.hostname or link.port not in {None, 443}:
            return False
        path = unquote(link.path)
        if path.startswith("/wiki/") and not link.query:
            return _wiki_title(path.removeprefix("/wiki/")) == _wiki_title(self.title)
        if path != revision.path:
            return False
        query = parse_qs(link.query)
        return query == parse_qs(revision.query) or (
            set(query) == {"title"} and list(map(_wiki_title, query["title"])) == [_wiki_title(self.title)]
        )

    def _fragment(self, fragment: str) -> str:
        return self.revision_url + "#" + quote(fragment, safe="%/?=&:+!$'()*,-.;@_~")


def _tag_for(node: Element) -> str:
    if node.tag == "div" and "thumbcaption" in node.classes:
        return "figcaption"
    if node.tag == "div" and "thumb" in node.classes:
        return "figure"
    if node.tag == "span" and "italique" in node.classes:
        return "i"
    if node.tag == "span" and "gras" in node.classes:
        return "b"
    return node.tag


def _text_style(style: str) -> str:
    declarations = []
    for declaration in style.split(";"):
        name, separator, value = declaration.partition(":")
        name = name.strip().lower()
        value = value.strip().lower()
        if separator and value in TEXT_STYLE_VALUES.get(name, ()):
            declarations.append(f"{name}:{value}")
    return ";".join(declarations)


def _safe_attrs(node: Element, tag: str, links: ArticleLinks) -> dict[str, str]:
    attrs = node.attrs
    retained = {}
    if style := _text_style(attrs.get("style") or ""):
        retained["style"] = style
    if title := attrs.get("title"):
        retained["title"] = title
    if LANGUAGE.fullmatch(lang := attrs.get("lang") or ""):
        retained["lang"] = lang
    if (direction := attrs.get("dir")) in {"auto", "ltr", "rtl"}:
        retained["dir"] = direction
    if CITATION_ID.fullmatch(citation_id := attrs.get("id") or ""):
        retained["id"] = citation_id
    if tag == "a" and "new" not in node.classes:
        if href := links.href(attrs.get("href") or ""):
            retained["href"] = href
    if tag in {"td", "th"}:
        for attr, minimum, maximum in (("colspan", 1, 1000), ("rowspan", 0, 65534)):
            if INTEGER.fullmatch(value := attrs.get(attr) or "") and minimum <= int(value) <= maximum:
                retained[attr] = value
    if tag == "th" and (scope := attrs.get("scope")) in {"col", "colgroup", "row", "rowgroup"}:
        retained["scope"] = scope
    if tag in {"col", "colgroup"} and INTEGER.fullmatch(span := attrs.get("span") or "") and 1 <= int(span) <= 1000:
        retained["span"] = span
    if tag == "ol":
        if INTEGER.fullmatch(start := attrs.get("start") or ""):
            retained["start"] = start
        if (list_type := attrs.get("type")) in {"1", "a", "A", "i", "I"}:
            retained["type"] = list_type
        if "reversed" in attrs:
            retained["reversed"] = ""
    if tag == "li" and INTEGER.fullmatch(value := attrs.get("value") or ""):
        retained["value"] = value
    return retained


def _render(node: Element | str, links: ArticleLinks) -> str:
    if isinstance(node, str):
        return escape(node, quote=False)
    if node.excluded:
        return ""
    tag = _tag_for(node)
    content = "".join(_render(child, links) for child in node.children)
    if tag not in SAFE_TAGS:
        return content
    allowed = _safe_attrs(node, tag, links)
    if not content.strip() and tag not in KEEP_EMPTY and "id" not in allowed:
        return content
    if tag == "a" and "href" not in allowed:
        if "id" not in allowed:
            return content
        tag = "span"
    if tag == "span" and not allowed:
        return content
    attrs = "".join(f' {name}="{escape(value, quote=True)}"' for name, value in allowed.items())
    return f"<{tag}{attrs}>" if tag in HTML_VOID_TAGS else f"<{tag}{attrs}>{content}</{tag}>"


def _render_sections(section: Section, links: ArticleLinks, parent_role: str | None = None) -> dict[str, str]:
    if section.heading is None:
        role = "intro"
    else:
        title = " ".join(_visible_text(section.heading).split())
        if REFERENCES.match(title):
            role = "references"
        elif NAVIGATION.match(title):
            role = None
        else:
            role = claim_role(title) or parent_role
    pieces = defaultdict(list)
    for node in section.body:
        node_role = "references" if isinstance(node, Element) and node.classes & REFERENCE_CLASSES else role
        if node_role:
            pieces[node_role].append(_render(node, links))
    for subsection in section.subsections:
        for subrole, html in _render_sections(subsection, links, role if section.heading is not None else None).items():
            pieces[subrole].append("\n" + html)
    rendered = {key: "".join(parts).strip() for key, parts in pieces.items()}
    if section.heading is not None and rendered.get(role):
        rendered[role] = _render(section.heading, links) + "\n" + rendered[role]
    return {key: html for key, html in rendered.items() if html}


def extract(article_html: str, title: str, revision_url: str) -> dict[str, str]:
    parser = ArticleParser()
    parser.feed(article_html)
    parser.close()
    return _render_sections(_section_tree(parser.root), ArticleLinks(title, revision_url))
