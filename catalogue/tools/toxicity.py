from __future__ import annotations

import io
import re
import unicodedata
from dataclasses import dataclass

from http_cache import FetchError, Fetcher
from rules import DEADLY, POISONOUS
from wikihtml import split_sections, strip_tags

MNHN_URL = "https://www.mnhn.fr/fr/attention-aux-champignons-dangereux"
MNHN_LETHAL_HEADING = "Connaître les champignons mortels les plus communs"
MNHN_LEPIOTA_HEADING = "Les petites lépiotes et la Galère marginée"
MNHN_END_HEADING = "Ne vous fiez pas aux noms des champignons"
ARS_URL = "https://www.normandie.ars.sante.fr/media/18812/download"
ARS_LETHAL_HEADING = re.compile(r"CHAMPIGNONS MORTELS avec un syndrome phalloïdien\s*:\s*\n")
ARS_SECTION_END = re.compile(r"\nPar prudence toutes les petites lépiotes")
EMPHASIS = re.compile(r"<(em|i)\b[^>]*>(.*?)</\1>", re.IGNORECASE | re.DOTALL)
BINOMIAL = re.compile(r"[A-Z][a-z]+ [a-z]+(?:-[a-z]+)?")
SENTENCE_BREAK = re.compile(r"[.!?]\s+(?=[A-ZÀ-Ö])|\n+")
REQUIRES_COOKING = re.compile(
    r"\b(?:toxiques? (?:à l['’]état )?cru(?:e|s|es)?(?:\b|,)|"
    r"comestibles? (?:uniquement |seulement )?(?:une fois |bien )?cuit(?:e|s|es)?\b|"
    r"comestibles?[^.\n]{0,60}à condition d['’]être (?:bien )?cuit(?:e|s|es)?\b|"
    r"consommation crue\b|"
    r"insuffisamment cuit(?:e|s|es)?\b|"
    r"ne pas (?:la |le |les |être )?consomm(?:er|é|ée)[^.\n]{0,60}cru(?:e|s|es)?\b|"
    r"à l['’]état cru(?:e|s|es)?\b)",
    re.IGNORECASE,
)
CONSUMPTION_CAUTION = re.compile(
    r"\b(?:consommation (?:est |en est )?(?:(?:fortement|vivement) )?déconseillée|"
    r"déconseillé(?:e|s|es)? à la consommation|non comestibles?|"
    r"cueillette[^.\n]{0,40}déconseillée|"
    r"est (?:plutôt )?déconseillée?\b|"
    r"déconseill(?:é|e)(?:e|s|es)? d['’]en (?:manger|consommer)|"
    r"déconseill\w*|"
    r"intolérances?\b|"
    r"grandes? quantités?\b|"
    r"à éviter\b)",
    re.IGNORECASE,
)


def _scientific_names(markup: str) -> list[str]:
    names = [strip_tags(content) for _, content in EMPHASIS.findall(markup)]
    return [name for name in names if BINOMIAL.fullmatch(name)]


def mnhn_lethal_names(fetcher: Fetcher) -> list[str]:
    sections = split_sections(fetcher.get(MNHN_URL).decode("utf-8"))
    start = next((index for index, section in enumerate(sections) if section["title"] == MNHN_LETHAL_HEADING), None)
    if start is None:
        raise FetchError(f"MNHN lethal species heading missing: {MNHN_URL}")

    names = []
    found_lepiota = False
    for section in sections[start + 1 :]:
        if section["title"].startswith(MNHN_END_HEADING) or section["level"] <= sections[start]["level"]:
            break
        names.extend(_scientific_names(section["titleHtml"]))
        if section["title"] == MNHN_LEPIOTA_HEADING:
            cited = _scientific_names(section["html"])
            names.extend(cited)
            found_lepiota = bool(cited)
    if not names or not found_lepiota:
        raise FetchError(f"MNHN lethal species list incomplete: {MNHN_URL}")
    return list(dict.fromkeys(names))


def ars_lethal_names(fetcher: Fetcher) -> set[str]:
    from pypdf import PdfReader

    document = PdfReader(io.BytesIO(fetcher.get(ARS_URL)))
    for page in document.pages:
        table = phalloid_table_names(page.extract_text())
        if table.bullets:
            if table.parsed_bullets != table.bullets:
                raise FetchError(
                    f"ARS phalloid syndrome table incomplete: {table.parsed_bullets}/{table.bullets} entries"
                )
            return table.names
    raise FetchError(f"ARS phalloid syndrome table missing: {ARS_URL}")


@dataclass(frozen=True)
class ArsTable:
    names: set[str]
    bullets: int
    parsed_bullets: int


def _binomial_forms(spelling: str) -> list[str]:
    forms = [spelling]
    parts = spelling.split()
    if len(parts) == 3 and parts[0][:1].isupper() and parts[1].islower() and parts[2].islower():
        forms.append(f"{parts[0]} {parts[1]}{parts[2]}")
    if len(parts) == 4 and parts[2] in {"var.", "f.", "subsp."} and parts[3].islower():
        forms.append(" ".join(parts[:2]))
    return forms


def phalloid_table_names(page: str) -> ArsTable:
    start = ARS_LETHAL_HEADING.search(page)
    end = ARS_SECTION_END.search(page, start.end()) if start else None
    if not start or not end:
        return ArsTable(set(), 0, 0)
    names: set[str] = set()
    bullets = 0
    parsed_bullets = 0
    for line in re.findall(r"^\s*•\s*([^\n]+)", page[start.end() : end.start()], re.MULTILINE):
        if "suspect" in line.casefold():
            continue
        bullets += 1
        entry_names = set()
        for spelling in line.split("(", 1)[0].split("="):
            unaccented = unicodedata.normalize("NFKD", spelling).encode("ascii", "ignore").decode().strip()
            for form in _binomial_forms(unaccented):
                if BINOMIAL.fullmatch(form):
                    entry_names.add(form.casefold())
        if entry_names:
            parsed_bullets += 1
            names.update(entry_names)
    return ArsTable(names, bullets, parsed_bullets)


def article_indications(passages: list[str], scientific_name: str, french_title: str) -> tuple[str | None, set[str]]:
    names = "|".join(map(re.escape, (scientific_name, french_title)))
    own_subject = rf"(?:ce champignon|cette espèce(?: asiatique)?|(?:l['’]|le |la )?(?:{names}))"
    sentential_subject = rf"{own_subject}(?: à la toxicité importante)? est "
    taxon_type = r"(?:(?:une espèce|un champignon)(?: de champignons(?: [A-Za-z]+)?)? )?"
    lethal_assertion = re.compile(
        rf"^(?:{sentential_subject}(?:(?:considéré|considérée) comme )?{taxon_type}"
        r"(?:(?:particulièrement |très )?toxique,? (?:et |voire )?(?:parfois |potentiellement )?|potentiellement )?mortel(?:le)?\b|"
        r"cette petite lépiote particulièrement toxique, voire mortelle\b|"
        r"sa toxicité peut s['’]avérer mortelle\b|"
        r"les fructifications de ce champignon sont très toxiques et ont causé plusieurs décès\b|"
        r"proche de [^,]{1,60}, (?:il|elle) provoque (?:aussi |lui aussi )?des empoisonnements mortels\b)",
        re.IGNORECASE,
    )
    toxic_assertion = re.compile(
        rf"^(?:{sentential_subject}{taxon_type}(?:très |extrêmement )?toxique\b|"
        r"moyennement toxique, il est préférable de ne pas la consommer\b|"
        r"[^.\n]{0,220} du genre [A-Za-z]+ extrêmement toxique contenant de la muscarine\b)",
        re.IGNORECASE,
    )
    sentences = [sentence.strip() for passage in passages for sentence in SENTENCE_BREAK.split(passage)]
    verdict = None
    if any(lethal_assertion.match(sentence) for sentence in sentences):
        verdict = DEADLY
    elif any(toxic_assertion.match(sentence) and not REQUIRES_COOKING.search(sentence) for sentence in sentences):
        verdict = POISONOUS
    flags = set()
    if any(REQUIRES_COOKING.search(passage) for passage in passages):
        flags.add("requiresCooking")
    if any(CONSUMPTION_CAUTION.search(passage) for passage in passages):
        flags.add("caution")
    return verdict, flags
