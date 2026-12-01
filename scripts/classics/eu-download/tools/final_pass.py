"""The last pass over a classics pack before it loads: site leftovers and other people's pages out.

Classics load, 1 Dec 2026. Robert's rule (30 Nov and 1 Dec 2026): a classic holds only the
author's own words, notes and appendices, word for word, with only the formatting changed;
"Please ensure that everything is perfect for the launch." A read of the first and last
chapters of every work found two kinds of leftovers the earlier cleaning did not catch:
- site furniture repeated in many works (Polish Wikisource's licence line under every chapter,
  scan-page links, image placeholders, file names, "Texte entier" and "Édition ..., 1904" in
  chapter titles), removed here by the rules in GLOBAL_LINES, GLOBAL_INLINE and TITLE_PREFIXES;
- pages other people wrote (an editor's introduction or biography, critics' opinions, a
  publisher's notice, a printer's title page), removed work by work as listed in
  editorial-fixes.csv beside this folder's other lists.

Who calls it: a person or the cloud session, on each pack, after tools/long_titles.py:
    python3 tools/final_pass.py <pack.jsonl.gz> --fixes editorial-fixes.csv [--withdraw live-withdraw.csv] --out <new pack>
What it calls next: nothing; the pack goes to tools/add_country_blocks.py and the load.
editorial-fixes.csv has one row per change: id, action, chapter, text, why. Actions:
- drop: remove the chapter (chapter = its number counted from 0, or its exact title);
- cut_before: remove the start of the chapter up to and including the text (a regular
  expression), for a printer's title page or an editor's note above the author's words;
- cut_from: remove the end of the chapter from the text on;
- replace: replace the text (a plain string, "old => new") in the chapter;
- sub: replace every match of a regular expression ("pattern => new") in the chapter;
- title: give the chapter the title in text;
- drop_work: leave the whole work out (it is not the author's text, or can't be made so).
Errors: a row whose chapter or text is not found is printed and the tool ends with exit code 1,
so a pack never loads half fixed.
"""

import argparse
import csv
import gzip
import json
import re
import sys

# Whole lines that are only site furniture.
GLOBAL_LINES = {
    # Polish Wikisource's licence template, printed under every chapter.
    "pl_licence": re.compile(r"^\*?Tekst jest \**własnością publiczną\**.*$", re.M),
    # A placeholder for a picture nobody uploaded (Portuguese Wikisource).
    "image_placeholder": re.compile(r"^Esta página contém uma imagem\. É necessário extraí-la e inserir o novo arquivo no lugar deste aviso\.\s*$", re.M),
    # A picture's file name left as text ("Plik:Gloria Victis Orzeszkowa portret.png").
    "file_name": re.compile(r"^(Plik|Fichier|Datei|File|Archivo|Ficheiro|Soubor|Файл):[^\n]*\.(png|jpe?g|gif|svg|tiff?|djvu|pdf)\s*$", re.M | re.I),
    # A broken template's leftover heading.
    "no_match": re.compile(r"^#+ no match\s*$", re.M),
    # French Wikisource's link to the contents.
    "contents_link": re.compile(r"^Aller à la table des matières\s*$", re.M),
    # Portuguese Wikisource's warning about a page's sort key, printed under many poems.
    "sort_key_warning": re.compile(r"^\*\*Aviso:\*\* A chave de ordenação padrão .*$", re.M),
    # Macedonian Wikisource's licence line ("Ова дело е во јавна сопственост ...").
    "mk_licence": re.compile(r"^(Ова дело е|Сите дела од овој автор се) во \*\*јавна сопственост\*\*.*$", re.M),
}
# Furniture inside a line.
GLOBAL_INLINE = {
    # Links to scan pages ("Page:Théophraste - Caractères.djvu/43"), one after another.
    "scan_page_links": re.compile(r"(?:(?:Page|Pagină|Strona|Seite|Stránka|Página|Pagina|Сторінка|Страница):[^\n]{1,120}?\.(?:djvu|pdf)/\d+\s*)+"),
    "contents_link": re.compile(r"Aller à la table des matières\s*"),
}
# French Wikisource pads headings with invisible text ("Les fanfreluches antidotées xxxxx
# trouvées ... xxxxx Chap. ii"); the builders kept it. It becomes one space.
HIDDEN_SPACER = re.compile(r"\s*xxxxx\s*")
# A chapter that is a page of the site itself, not of the book (Polish Wikisource's copyright
# policy, "Wikiźródła:Prawa autorskie", ended up as the last chapter of ten works).
SITE_PAGE_TITLE = re.compile(r"^(Wikiźródła|Wikisource|Wikizdroje|Wikipedia|Wikisursa|Wikiquelle|Викитека|Вікіджерела|Plik|File|Fichier|Datei):")
# Words a site put in front of chapter titles ("Texte entier, Préface", "Édition Garnier, 1904, Acte I").
TITLE_PREFIXES = re.compile(r"^(Texte entier|Édition [^,]{1,40}, \d{4})(, |$| (?=\())")


def clean_body(body, removed):
    """Remove the global furniture from one chapter body and count what went."""
    for name, pattern in GLOBAL_LINES.items():
        body, count = pattern.subn("", body)
        removed[name] = removed.get(name, 0) + count
    for name, pattern in GLOBAL_INLINE.items():
        body, count = pattern.subn("", body)
        removed[name] = removed.get(name, 0) + count
    body, count = HIDDEN_SPACER.subn(" ", body)
    removed["hidden_spacer"] = removed.get("hidden_spacer", 0) + count
    # A byte-order mark (U+FEFF) left inside the text by the source files: invisible, but it
    # breaks search and copying, so it goes (about 180 new works had one).
    count = body.count("﻿")
    body = body.replace("﻿", "")
    removed["byte_order_mark"] = removed.get("byte_order_mark", 0) + count
    # Blank lines left where a line went.
    body = re.sub(r"\n{3,}", "\n\n", body).strip()
    return body


def clean_title(title, work_title):
    """Drop a site's prefix from a chapter title; a title left empty becomes the work's."""
    cleaned = HIDDEN_SPACER.sub(" ", TITLE_PREFIXES.sub("", title)).strip()
    # "Édition Nourry, 1530 (partie 2)" keeps its part number after the work's title.
    if cleaned.startswith("("):
        return f"{work_title} {cleaned}"
    return cleaned or work_title


def chapter_index(chapters, reference):
    """Find a chapter by its number (from 0) or its exact title. Returns the index or None."""
    if reference.isdigit() and int(reference) < len(chapters):
        return int(reference)
    for index, chapter in enumerate(chapters):
        if chapter is not None and chapter["title"] == reference:
            return index
    return None


def apply_row(chapters, row):
    """Apply one row of editorial-fixes.csv. Returns an error text, or None when it worked."""
    index = chapter_index(chapters, row["chapter"])
    if index is None:
        return f"chapter {row['chapter']!r} not found"
    if chapters[index] is None:
        return f"chapter {row['chapter']!r} was already taken out"
    body = chapters[index]["body"]
    action, text = row["action"], row["text"]
    if action == "drop":
        chapters[index] = None
    elif action == "title":
        chapters[index] = {**chapters[index], "title": text}
    elif action == "cut_before":
        match = re.search(text, body, flags=re.S)
        if not match:
            return f"text {text!r} not found"
        chapters[index] = {**chapters[index], "body": body[match.end():].strip()}
    elif action == "cut_from":
        match = re.search(text, body, flags=re.S)
        if not match:
            return f"text {text!r} not found"
        chapters[index] = {**chapters[index], "body": body[:match.start()].strip()}
    elif action == "replace":
        old, new = text.split(" => ", 1)
        if old not in body:
            return f"text {old!r} not found"
        chapters[index] = {**chapters[index], "body": body.replace(old, new.replace("\\n", "\n")).strip()}
    elif action == "sub":
        # A regular expression, every match replaced: "pattern => replacement" (\\n is a new line).
        pattern, new = text.split(" => ", 1)
        new_body, count = re.subn(pattern, new.replace("\\n", "\n"), body)
        if not count:
            return f"pattern {pattern!r} not found"
        chapters[index] = {**chapters[index], "body": new_body.strip()}
    else:
        return f"unknown action {action}"
    return None


def fix_work(work, rows, problems):
    """Clean one work: the global furniture, then its rows from editorial-fixes.csv."""
    removed = {}
    # Pages of the site itself go first; they are counted, and the rows' chapter numbers below
    # still count them (a dropped site page is set to None, not taken out of the list).
    chapters = []
    for chapter in work["chapters"]:
        if SITE_PAGE_TITLE.match(chapter["title"]):
            removed["site_page_chapter"] = removed.get("site_page_chapter", 0) + 1
            chapters.append(None)
            continue
        chapters.append({**chapter, "title": clean_title(chapter["title"], work["title"]),
                         "body": clean_body(chapter["body"], removed)})
    # Rows refer to chapter numbers before anything is dropped, so drop only at the end.
    for row in rows:
        error = apply_row(chapters, row)
        if error:
            problems.append(f"{work['id']}: {row['action']} {row['chapter']}: {error}")
    chapters = [chapter for chapter in chapters if chapter and chapter["body"].strip()]
    return {**work, "chapters": chapters}, removed


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("pack")
    parser.add_argument("--fixes", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--report", help="JSON file listing, per work, what the global rules took out")
    parser.add_argument("--withdraw", help="live-withdraw.csv: live works to take down (id, why)")
    arguments = parser.parse_args()
    # Live works that can't be made whole are kept in the pack with no chapters and a reason:
    # the loader then unpublishes their chapters (load-classic.sql, the "withdraw" step).
    withdraw = {}
    if arguments.withdraw:
        withdraw = {row["id"]: row["why"] for row in csv.DictReader(open(arguments.withdraw, encoding="utf-8"))}
    rows_by_work = {}
    for row in csv.DictReader(open(arguments.fixes, encoding="utf-8")):
        rows_by_work.setdefault(row["id"], []).append(row)
    problems, totals, lines_out, dropped, report = [], {}, [], [], {}
    for line in gzip.open(arguments.pack, "rt", encoding="utf-8"):
        work = json.loads(line)
        rows = rows_by_work.get(work["id"], [])
        if work["id"] in withdraw:
            lines_out.append(json.dumps({**work, "chapters": [], "withdraw": withdraw[work["id"]]}, ensure_ascii=False))
            dropped.append(work["id"] + " (withdrawn)")
            continue
        if any(row["action"] == "drop_work" for row in rows):
            dropped.append(work["id"])
            continue
        fixed, removed = fix_work(work, rows, problems)
        per_work = {name: count for name, count in removed.items() if count}
        if per_work or rows:
            report[work["id"]] = {"removed": per_work, "rows": [f"{row['action']} {row['chapter']}: {row['why']}" for row in rows]}
        for name, count in removed.items():
            totals[name] = totals.get(name, 0) + count
        lines_out.append(json.dumps(fixed, ensure_ascii=False))
    with gzip.open(arguments.out, "wt", encoding="utf-8") as out:
        out.write("\n".join(lines_out) + "\n")
    if arguments.report:
        # What went from each book, so a person can see it per book (Robert, 30 Nov 2026).
        with open(arguments.report, "w", encoding="utf-8") as out:
            json.dump(report, out, ensure_ascii=False, indent=1)
    print(len(lines_out), "works;", {k: v for k, v in totals.items() if v}, "; left out:", dropped)
    for problem in problems:
        print("  PROBLEM", problem)
    sys.exit(1 if problems else 0)


if __name__ == "__main__":
    main()
