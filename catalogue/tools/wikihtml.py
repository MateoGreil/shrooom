from __future__ import annotations

import re
from html import unescape
from html.parser import HTMLParser

HEADING = re.compile(r"<h([2-4])\b[^>]*>(.*?)</h\1>", re.IGNORECASE | re.DOTALL)
TAG = re.compile(r"<[^>]+>")
WHITESPACE = re.compile(r"\s+")
VOID_TAGS = {
    "area",
    "br",
    "col",
    "embed",
    "hr",
    "img",
    "input",
    "link",
    "meta",
    "param",
    "source",
    "track",
    "wbr",
}
DROPPED_TAGS = {"audio", "figcaption", "figure", "map", "nav", "script", "style", "sup", "table", "video"}
DROPPED_CLASSES = {
    "bandeau-cell",
    "bandeau-container",
    "bandeau-portail",
    "catlinks",
    "cite-bracket",
    "dablink",
    "gallery",
    "hatnote",
    "infobox",
    "mbox",
    "metadata",
    "mw-cite-backlink",
    "mw-editsection",
    "mw-references-wrap",
    "navbox",
    "noexcerpt",
    "noprint",
    "references",
    "rellink",
    "stub",
    "thumb",
    "toc",
}
BLOCK_TAGS = {
    "article",
    "aside",
    "blockquote",
    "center",
    "div",
    "dl",
    "footer",
    "h1",
    "h2",
    "h3",
    "h4",
    "h5",
    "h6",
    "header",
    "hr",
    "li",
    "main",
    "ol",
    "p",
    "pre",
    "section",
    "summary",
    "ul",
}

ROLE_PATTERNS = {
    "lookalikes": re.compile(r"confusion|ressemblance|similair", re.IGNORECASE),
    "edibility": re.compile(
        r"comestib|toxicit|poison|intoxication|syndr|consomm|gastronom|culinaire|cuisine|usage",
        re.IGNORECASE,
    ),
    "habitat": re.compile(r"habitat|distribution|écologi", re.IGNORECASE),
    "description": re.compile(r"description", re.IGNORECASE),
}


def strip_tags(html_text: str) -> str:
    return WHITESPACE.sub(" ", unescape(TAG.sub(" ", html_text))).strip()


def split_sections(html_text: str) -> list[dict]:
    sections = []
    headings = list(HEADING.finditer(html_text))
    for index, heading in enumerate(headings):
        end = headings[index + 1].start() if index + 1 < len(headings) else len(html_text)
        sections.append(
            {
                "level": int(heading.group(1)),
                "title": strip_tags(heading.group(2)),
                "titleHtml": heading.group(2),
                "html": html_text[heading.end() : end],
            }
        )
    return sections


def claim_role(title: str) -> str | None:
    for role, pattern in ROLE_PATTERNS.items():
        if pattern.search(title):
            return role
    return None


def lead_text(html_text: str) -> str | None:
    first_heading = HEADING.search(html_text)
    text = html_to_text(html_text[: first_heading.start()] if first_heading else html_text)
    return text or None


def role_sections(html_text: str, role: str) -> list[str]:
    sections = split_sections(html_text)
    matches = []
    for index, section in enumerate(sections):
        if claim_role(section["title"]) != role:
            continue
        chunks = [section["html"]]
        skip_level = None
        for subsection in sections[index + 1 :]:
            level = subsection["level"]
            if level <= section["level"]:
                break
            if skip_level is not None and level > skip_level:
                continue
            if claim_role(subsection["title"]) is None:
                chunks.append(subsection["html"])
                skip_level = None
            else:
                skip_level = level
        text = html_to_text("".join(chunks))
        if text:
            matches.append(text)
    return matches


def section_text(html_text: str, role: str) -> str | None:
    return next(iter(role_sections(html_text, role)), None)


class TextExtractor(HTMLParser):
    def __init__(self) -> None:
        super().__init__(convert_charrefs=True)
        self.parts: list[str] = []
        self.stack: list[bool] = []
        self.drop_depth = 0
        self.after_term = False

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        if tag in VOID_TAGS:
            if tag == "br" and not self.drop_depth:
                self.parts.append("\n")
            return
        if tag in DROPPED_TAGS or self._is_excluded(attrs):
            self.stack.append(True)
            self.drop_depth += 1
            return
        self.stack.append(False)
        if self.drop_depth:
            return
        if tag in BLOCK_TAGS:
            self.parts.append("\n")
        if tag == "dt":
            self.parts.append("\n")
        if tag == "li":
            self.parts.append("\u2022 ")
        if tag == "dd":
            self.parts.append(" " if self.after_term else "\n")

    def handle_endtag(self, tag: str) -> None:
        if tag in VOID_TAGS or not self.stack:
            return
        dropped = self.stack.pop()
        if dropped:
            self.drop_depth -= 1
            return
        if self.drop_depth:
            return
        if tag in BLOCK_TAGS or tag == "dd":
            self.parts.append("\n")
        if tag == "dt":
            self.parts.append(" :")
            self.after_term = True

    def handle_data(self, data: str) -> None:
        if self.drop_depth or not data:
            return
        text = WHITESPACE.sub(" ", data)
        if text.strip():
            self.parts.append(text)
            self.after_term = False
        elif self.parts and not self.parts[-1].endswith((" ", "\n")):
            self.parts.append(" ")

    def _is_excluded(self, attrs: list[tuple[str, str | None]]) -> bool:
        attributes = dict(attrs)
        classes = (attributes.get("class") or "").split()
        language = (attributes.get("lang") or "fr").lower().split("-", 1)[0]
        return bool(DROPPED_CLASSES.intersection(classes)) or language not in {"fr", "la"}


def html_to_text(html_text: str) -> str:
    extractor = TextExtractor()
    extractor.feed(html_text)
    extractor.close()
    raw = "".join(extractor.parts)
    lines = []
    for line in raw.split("\n"):
        line = re.sub(r"[ \t]{2,}", " ", line).strip()
        if line and line != "\u2022":
            lines.append(line)
    return "\n".join(lines)
