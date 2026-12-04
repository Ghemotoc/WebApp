"""Clean the downloaded classics packs before they are checked and loaded.

Classics load, 1 Dec 2026. The Mac downloader (run.sh -> wsapi_eu.py -> build_eu.py) writes
out/<lang>.jsonl.gz. Wikisource pages carry site furniture that is not the author's text, so
this script removes it, the same way for every work, and lists what it removed per work
(Robert, 30 Nov 2026: "word-for-word a duplicate, but obviously formatted better").

Who calls it: a person or the cloud session, by hand:
    python3 tools/clean_packs.py out/*.jsonl.gz --out clean/ --report clean/_report.json
What it calls next: nothing. The cleaned packs go to the read-through check, then to
scripts/classics/build-load-sql.py.

What it removes (site furniture only, never the author's words):
- Belarusian Wikisource's download banner ("Прапануем да спампаваньня!").
- Ukrainian Wikisource's broken-template error line ("Помилка Lua: ...").
- "Audio playback is not supported ..." lines from audio players.
- The Ben-Yehuda copy notice on Hebrew pages, and the Tatar publisher's upload notice.
- Belarusian Wikisource's header above each poem (title, kind, year, other printings).
- Scan page numbers: "\\[**12**\\]" (German) and "\\[p. 12\\]" (Galician).
- Wikisource editors' notes in German scans ("*WS: Besitzervermerk*").
- The page header block of a Wikisource page: the "← previous" and "next →" links and the
  "*Author: name*" line (szerző, Höfundur, Autor, Author, Auteur, Автор).
- Unexpanded template names ("{{Personnage|", "{{Цэнтар|") and their closing "}}".

What it flags instead of fixing (the work is held back and fetched again):
- Untranscluded scan pages ("Page:Book.djvu/134"): the words of those pages are missing.
- Works where more than a fifth of the chapters are empty once the furniture is gone: their
  text never came down. A few empty chapters (part pages holding only a heading) are dropped.
"""

import argparse
import gzip
import json
import re
import sys
from pathlib import Path

# Lines that are only site furniture. Each pattern must match the whole line.
FURNITURE_LINES = {
    "download_banner": re.compile(r"^\s*Прапануем да спампаваньня!\s*$"),
    "lua_error": re.compile(r"^\s*\**(Помилка Lua|Błąd Lua|Lua error|Erreur Lua|Lua-Fehler|Errore Lua|Error de Lua|Ошибка Lua)\b.*$"),
    "template_residue": re.compile(r"^\s*i: i\s*$"),
    "sort_key_warning": re.compile(
        r"^\s*\**(Увага|Warning|Attention|Uwaga|Внимание)\s*:?\**\s*:?\s*"
        r"(Прадвызначаны ключ сартавання|Default sort key|la clé de tri par défaut|"
        r"Domyślny klucz sortowania|Ключ сортування)\b.*$"),
    "fi_contents_notice": re.compile(r"^\s*Tämä sisältösivu on koostettu useasta lähteestä\..*$"),
    "audio_player": re.compile(r"^\s*Audio playback is not supported in your browser\..*$"),
    "ben_yehuda_notice": re.compile(r"^\s*טקסט זה הועתק מפרויקט בן-יהודה.*$"),
    # The uploader's notice on Tatar Wikisource pages (Tukay's poems), not the author's words.
    "tatar_publisher_notice": re.compile(r"^\s*This material is uploaded by Republic of Tatarstan State Unitary Enterprise.*$"),
    "page_number_bracket": re.compile(r"^\s*\\\[(\*\*)?(p\. ?)?\d+(\*\*)?\\\]\s*$"),
    # German Wikisource marks scan pages in bold brackets: roman numerals in the front matter
    # ([**XIV**]), "[**Titel**]" for the title page, newspaper columns ([**23396/15 Sp. 1**]).
    "page_mark_bracket": re.compile(r"^\s*(\\\[\*\*([IVXLCDM]+|[ivxlcdm]+|Titel|\d+[a-z]|\d+/\d+ Sp\. \d+)\*\*\\\]\s*)+$"),
    "previous_link": re.compile(r"^\s*←.{0,80}$"),
    "next_link": re.compile(r"^.{0,80}→\s*$"),
    "author_line": re.compile(
        r"^\s*\*(szerző|Höfundur|Autor|Author|Auteur|Автор|Аўтар|Автор твору):[^*]*\*\s*$",
        re.IGNORECASE,
    ),
    # German Wikisource's proofreading badge and its note on its own editing rules.
    "wikisource_status": re.compile(r"^\s*\*\*(Fertig|Korrigiert|Unkorrigiert|Unvollständig)!?\*\* Dieser Text wurde.*$"),
    "wikisource_rules": re.compile(r"^\s*(\*\*Editionsrichtlinien:?\*\*|Siehe: Wikisource:Editionsrichtlinien|Als Grundlage dien(t|en) die (Wikisource:)?Editionsrichtlinien.*)\s*$"),
    "scan_page_word": re.compile(r"^\s*(сторінка|страница|старонка)\s*$", re.IGNORECASE),
}

# Furniture inside a line: removed, the rest of the line stays.
INLINE_FURNITURE = {
    "page_number_inline": re.compile(r"\\\[\*\*\d+\*\*\\\]\s*"),
    "page_mark_inline": re.compile(r"\\\[\*\*([IVXLCDM]+|Titel|\d+[a-z]|\d+/\d+ Sp\. \d+)\*\*\\\]\s*"),
    "wikisource_note": re.compile(r"\*WS:[^*]*\*"),
    "template_open": re.compile(r"\{\{[^|{}\n]{1,40}\|"),
    "template_close": re.compile(r"\}\}"),
}

# Signs that words are missing: a scan page that was linked, not transcluded.
MISSING_PAGE = re.compile(
    r"(Page|Strona|Seite|Pagina|Página|Pàgina|Stránka|Stran|Сторінка|Страница|Старонка):"
    r"[^\n]{0,120}\.(djvu|pdf)/\d+"
)

# A chapter shorter than this after cleaning counts as empty (a heading alone is not text).
EMPTY_CHAPTER_WORDS = 3

# Wikisource part pages often hold only a heading (their text sits in the subpages), so a few
# empty chapters are dropped quietly. When more than this share of a work's chapters is empty,
# the text itself did not come down and the work is held to be fetched again.
EMPTY_SHARE_TO_HOLD = 0.2

# Research rows with no English title came down with ids like "uk--181". The id ends up in
# the story's address, so it gets a readable slug from the original title instead
# (Ukrainian and Belarusian Latin transliteration, plain ASCII).
CYRILLIC_TO_LATIN = {
    "а": "a", "б": "b", "в": "v", "г": "h", "ґ": "g", "д": "d", "е": "e", "є": "ie", "ж": "zh",
    "з": "z", "и": "y", "і": "i", "ї": "i", "й": "i", "к": "k", "л": "l", "м": "m", "н": "n",
    "о": "o", "п": "p", "р": "r", "с": "s", "т": "t", "у": "u", "ў": "u", "ф": "f", "х": "kh",
    "ц": "ts", "ч": "ch", "ш": "sh", "щ": "shch", "ь": "", "ю": "iu", "я": "ia", "ё": "io",
    "ы": "y", "э": "e", "ъ": "", "ѣ": "e", "ѳ": "f", "ѵ": "i", "'": "", "’": "",
}
NUMBER_ONLY_ID = re.compile(r"^([a-z]{2,3})--\d+$")


def readable_id(work, taken_ids):
    """Give a work with a numbered id ("uk--181") a slug made from its original title.

    Inputs: the work and the set of ids already used in all packs.
    Returns: the new id (or the old one when it is already readable). Adds it to taken_ids.
    """
    match = NUMBER_ONLY_ID.match(work["id"])
    if not match:
        return work["id"]
    language = match.group(1)
    latin = "".join(CYRILLIC_TO_LATIN.get(letter, letter) for letter in work["title"].lower())
    slug = re.sub(r"[^a-z0-9]+", "-", latin).strip("-")[:60].strip("-") or "untitled"
    candidate = f"{language}-{slug}"
    # Two works with the same title: the author's surname tells them apart, then a number.
    if candidate in taken_ids:
        surname = "".join(CYRILLIC_TO_LATIN.get(ch, ch) for ch in work["author"].split()[-1].lower())
        candidate = f"{candidate}-{re.sub(r'[^a-z0-9]+', '-', surname).strip('-')}"
    base, counter = candidate, 2
    while candidate in taken_ids:
        candidate, counter = f"{base}-{counter}", counter + 1
    taken_ids.add(candidate)
    return candidate


def clean_body(body, removed):
    """Remove site furniture from one chapter body.

    Inputs: the chapter's Markdown and a dict of counters to add to.
    Returns: the cleaned Markdown, with no more than one blank line between paragraphs.
    Fits in the flow: called once per chapter by clean_work().
    """
    kept_lines = []
    for line in body.split("\n"):
        # Step 1: drop whole lines that are only furniture.
        matched = next((name for name, rule in FURNITURE_LINES.items() if rule.match(line)), None)
        if matched:
            removed[matched] = removed.get(matched, 0) + 1
            continue
        # Step 2: cut furniture out of the line and keep the rest.
        for name, rule in INLINE_FURNITURE.items():
            line, count = rule.subn("", line)
            if count:
                removed[name] = removed.get(name, 0) + count
        kept_lines.append(line)
    # Step 3: tidy the blank lines the removals left behind.
    text = "\n".join(kept_lines)
    text = re.sub(r"\n{3,}", "\n\n", text)
    return text.strip()


# Wikisource subpages that hold only a bibliography ("Source" pages), not the author's text.
SOURCE_ONLY_CHAPTER = re.compile(r",\s*(Извор|Извори|Izvor|Izvori)\s*$")

# Works whose chapters came down in the wrong shape and need building again by hand
# (Bay Ganyo: each story repeats the collection's contents page and is split in two).
REBUILD_BY_HAND = {"bg-bay-ganyo"}


# Chapters an editor or the site added (contents lists, a publisher's note, a list of the
# illustrations). Classics keep only the author's own notes and appendices (Robert, 30 Nov 2026).
EDITOR_CHAPTERS = {
    ("de-fairy-tale-almanac-for-1826-the-caravan", "Inhaltsübersicht"),
    ("de-fantasy-pieces-in-callot-s-manner", "Inhalt (Wikisource)"),
    ("es-my-last-peruvian-traditions-and-bric-a-brac", "Editorial"),
    ("fr-thoughts", "Table sommaire des Pensées"),
    ("fr-droll-stories", "Table des dessins"),
    ("fr-the-devil-s-pool", "Table gravures"),
    ("fr-the-widow-lerouge", "Sommaire"),
}

# Chapter kinds from the chapter title (CHAPTER-KINDS, PR #755): the reader shows a prologue,
# preface or epilogue by name instead of as "Chapter 1". Checked in order; the first match wins.
KIND_BY_TITLE = [
    ("authors_note", r"^(nota|note|notă|anmerkung) (dell[’']autore|autora|de l[’']auteur|del autor|do autor|autorului|des verfassers)\b"),
    ("prologue", r"^(prologue|prologo|prólogo|pròleg|prolog|prológus|prolegomena|пролог|пролёг)\b"),
    ("epilogue", r"^(epilogue|épilogue|epilogo|epílogo|epíleg|epilog|epilógus|эпилог|епілог|эпілог)\b"),
    ("preface", r"^(pr[ée]face|prefacio|prefazione|pref[áa]cio|prefaci|przedmowa|vorrede|vorwort|"
                r"předmluva|predgovor|predhovor|előszó|предисловие|передмова|прадмова|предговор|esipuhe|förord|forord|voorrede)\b"),
    ("foreword", r"^(avant-propos|foreword|proemio|proêmio|proemi)\b"),
    ("introduction", r"^(introduction|introducci[óo]n|introduzione|introdução|wstęp|einleitung|"
                     r"úvod|bevezetés|введение|вступ|увод|johdanto|inledning|inleiding)\b"),
    ("afterword", r"^(postface|posfacio|postfazione|posłowie|nachwort|doslov|utószó|послесловие|післямова|jälkisana|efterord)\b"),
    ("glossary", r"^(glossaire|glosario|glossario|glossário|słownik|wörterbuch|glosář|словарь|словник|слоўнік)\b"),
    ("appendix", r"^(appendix|appendice|apéndice|apêndice|apèndix|dodatek|anhang|příloha|függelék|приложение|додаток|дадатак)\b"),
    # Notes and interludes only when the title is that word alone ("Nota de estío" is a poem).
    ("notes", r"^(notes?|notas?|note|anmerkungen|przypisy|poznámky|jegyzetek|примечания|примітки|"
              r"заўвагі|nota bibliografica|nota finale|nota al canto [ivxlc]+)[.:]?$"),
    ("interlude", r"^(interlude|intermède|intermezzo|interludio|intermedio|zwischenspiel)[.:]?$"),
]


def chapter_kind(title):
    """Pick the chapter kind from its title; a plain chapter when nothing matches."""
    plain = re.sub(r"[*_#]", "", title).strip().lower()
    for kind, pattern in KIND_BY_TITLE:
        if re.match(pattern, plain):
            return kind
    return "chapter"


# Belarusian Wikisource puts a header above every poem: the title in bold, the kind of text
# ("Верш", "Беларуская народная песьня") and the year ("*1924 год*"), then a line linking other
# printings ("Іншыя публікацыі гэтага твора: …"). The poem repeats its own title below, so the
# header is the site's, not the author's (new-pack check, 1 Dec 2026).
BELARUSIAN_YEAR = re.compile(r"^\*\d{3,4}(\s*[-–—]\s*\d{3,4})?\s*(год|гг?\.?)?\*$")
BELARUSIAN_OTHER_PRINTINGS = re.compile(r"^(Іншыя публікацыі гэтага твора|Гл\. таксама)\b.*$")


def without_belarusian_header(body, removed):
    """Drop the site's header paragraphs at the start of a Belarusian chapter, if they are there."""
    paragraphs = body.split("\n\n")
    start = 0
    first_lines = [line.strip() for line in paragraphs[0].split("\n")] if paragraphs else []
    # The header paragraph: a bold title, at most one kind line, and the year line when it is there.
    if 2 <= len(first_lines) <= 3 and first_lines[0].startswith("**") and first_lines[0].endswith("**") and \
            (BELARUSIAN_YEAR.match(first_lines[-1]) or (len(first_lines) == 2 and not first_lines[1].startswith("**") and len(first_lines[1].split()) <= 4)):
        start = 1
    # The year on its own paragraph, then the line linking other printings.
    while start < len(paragraphs) and (BELARUSIAN_YEAR.match(paragraphs[start].strip())
                                       or BELARUSIAN_OTHER_PRINTINGS.match(paragraphs[start].strip())):
        start += 1
    if start == 0 or start >= len(paragraphs):
        return body
    removed["belarusian_header"] = removed.get("belarusian_header", 0) + 1
    return "\n\n".join(paragraphs[start:]).strip()


def clean_work(work):
    """Clean every chapter of one work and decide whether it can go on.

    Inputs: one pack line (dict with chapters [{title, body, ...}]).
    Returns: (work, report) where report lists what was removed and any reason to hold it.
    """
    removed = {}
    hold_reasons = []
    kept_chapters = []
    empty_chapters = 0
    if work["id"] in REBUILD_BY_HAND:
        hold_reasons.append("chapters in the wrong shape, rebuild by hand")
    for chapter in work.get("chapters") or []:
        if (work["id"], chapter.get("title", "").strip()) in EDITOR_CHAPTERS:
            removed["editor_chapter"] = removed.get("editor_chapter", 0) + 1
            continue
        if SOURCE_ONLY_CHAPTER.search(chapter.get("title", "")):
            removed["source_only_chapter"] = removed.get("source_only_chapter", 0) + 1
            continue
        body = clean_body(chapter.get("body", ""), removed)
        if work.get("language") == "be":
            body = without_belarusian_header(body, removed)
        # Untranscluded scan pages mean the words of those pages never came down.
        missing_pages = len(MISSING_PAGE.findall(body))
        if missing_pages:
            hold_reasons.append(f"{missing_pages} scan pages not transcluded")
        if len(body.split()) < EMPTY_CHAPTER_WORDS:
            empty_chapters += 1
            continue
        kind = chapter.get("kind") or chapter_kind(chapter.get("title", ""))
        kept_chapters.append({**chapter, "body": body, "kind": kind})
    chapter_count = len(work.get("chapters") or [])
    if empty_chapters:
        removed["empty_chapter"] = empty_chapters
        if empty_chapters > EMPTY_SHARE_TO_HOLD * chapter_count:
            hold_reasons.append(f"{empty_chapters} of {chapter_count} chapters empty")
    if not kept_chapters:
        hold_reasons.append("no text")
    work = {**work, "chapters": kept_chapters}
    report = {"removed": removed, "hold": sorted(set(hold_reasons))}
    return work, report


def main():
    """Read the packs, write cleaned packs plus a held list and a report."""
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("packs", nargs="+")
    parser.add_argument("--out", required=True, help="folder for the cleaned packs")
    parser.add_argument("--report", required=True, help="JSON report path")
    args = parser.parse_args()

    out_dir = Path(args.out)
    out_dir.mkdir(parents=True, exist_ok=True)
    report = {}
    held = []
    # Every id already used, in these packs and in the live packs, so a new slug never
    # collides with a book that is already on the site.
    live_packs = Path(__file__).resolve().parents[3] / "content" / "classics" / "bulk-2026-11"
    taken_ids = set()
    for pack in list(args.packs) + sorted(str(p) for p in live_packs.glob("works-*.jsonl.gz")):
        with gzip.open(pack, "rt", encoding="utf-8") as source:
            taken_ids.update(json.loads(line)["id"] for line in source)
    for pack in args.packs:
        target = out_dir / Path(pack).name
        with gzip.open(pack, "rt", encoding="utf-8") as source, gzip.open(
            target, "wt", encoding="utf-8"
        ) as sink:
            for line in source:
                work = json.loads(line)
                new_id = readable_id(work, taken_ids)
                if new_id != work["id"]:
                    report.setdefault(new_id, {})["was"] = work["id"]
                    work["id"] = new_id
                work, work_report = clean_work(work)
                work_report = {**report.get(work["id"], {}), **work_report}
                if work_report["removed"] or work_report["hold"] or "was" in work_report:
                    report[work["id"]] = work_report
                if work_report["hold"]:
                    held.append(work["id"])
                    continue
                sink.write(json.dumps(work, ensure_ascii=False) + "\n")
    Path(args.report).write_text(json.dumps(report, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"cleaned {len(report)} works, held {len(held)}", file=sys.stderr)


if __name__ == "__main__":
    main()
