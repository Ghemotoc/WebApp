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
- The Ben-Yehuda copy notice on Hebrew pages.
- Scan page numbers: "\\[**12**\\]" (German) and "\\[p. 12\\]" (Galician).
- Wikisource editors' notes in German scans ("*WS: Besitzervermerk*").
- The page header block of a Wikisource page: the "← previous" and "next →" links and the
  "*Author: name*" line (szerző, Höfundur, Autor, Author, Auteur, Автор).
- Unexpanded template names ("{{Personnage|", "{{Цэнтар|") and their closing "}}".

What it flags instead of fixing (the work is held back and fetched again):
- Untranscluded scan pages ("Page:Book.djvu/134"): the words of those pages are missing.
- Chapters left empty once the furniture is gone: their text never came down.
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
    "fi_contents_notice": re.compile(r"^\s*Tämä sisältösivu on koostettu useasta lähteestä\..*$"),
    "audio_player": re.compile(r"^\s*Audio playback is not supported in your browser\..*$"),
    "ben_yehuda_notice": re.compile(r"^\s*טקסט זה הועתק מפרויקט בן-יהודה.*$"),
    "page_number_bracket": re.compile(r"^\s*\\\[(\*\*)?(p\. ?)?\d+(\*\*)?\\\]\s*$"),
    "previous_link": re.compile(r"^\s*←.{0,80}$"),
    "next_link": re.compile(r"^.{0,80}→\s*$"),
    "author_line": re.compile(
        r"^\s*\*(szerző|Höfundur|Autor|Author|Auteur|Автор|Аўтар|Автор твору):[^*]*\*\s*$",
        re.IGNORECASE,
    ),
    "scan_page_word": re.compile(r"^\s*(сторінка|страница|старонка)\s*$", re.IGNORECASE),
}

# Furniture inside a line: removed, the rest of the line stays.
INLINE_FURNITURE = {
    "page_number_inline": re.compile(r"\\\[\*\*\d+\*\*\\\]\s*"),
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
        if SOURCE_ONLY_CHAPTER.search(chapter.get("title", "")):
            removed["source_only_chapter"] = removed.get("source_only_chapter", 0) + 1
            continue
        body = clean_body(chapter.get("body", ""), removed)
        # Untranscluded scan pages mean the words of those pages never came down.
        missing_pages = len(MISSING_PAGE.findall(body))
        if missing_pages:
            hold_reasons.append(f"{missing_pages} scan pages not transcluded")
        if len(body.split()) < EMPTY_CHAPTER_WORDS:
            empty_chapters += 1
            continue
        kept_chapters.append({**chapter, "body": body})
    if empty_chapters:
        hold_reasons.append(f"{empty_chapters} chapters empty")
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
