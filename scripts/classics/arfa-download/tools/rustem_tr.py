"""Rebuild Zhukovsky's "Рустем и Зораб" from its saved ru.wikisource page (restart, 3 Dec 2026).

Why: the CONTENT read-through (commit 7c543a23) found the verse lines run together, wiki markup (''')
left in the text, the lib.ru source line and the 1980 edition's note. The page holds the poem as one
preformatted block (<pre>), line by line, so this script reads that block directly:
  - one chapter per book ("Книга первая" ... "Книга десятая"), the book's own title under it;
  - each verse line on its own line (Markdown line break), stanzas kept apart;
  - left out and listed: the separator rules, the "Источник: ... 1980" and "Lib.ru" lines, and the
    closing editor's note ("Написано в 1846-1847 годах ..."), which is the 1980 edition's;
  - formatting only: ''' marks become headings, letter-spaced book names ("К н и г а") are written
    as words, "________" becomes a scene break.
The words that come out are checked against the source block word for word (minus what is listed).

Who calls it: a person: python3 tools/rustem_tr.py. It replaces the work's line in
work/built_tr/tr-ru.jsonl.gz and its entry in work/built_tr/_report_tr-ru.json.
What comes next: tools/pack_tr.sh.
"""
import gzip
import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_ws  # noqa: E402
from bs4 import BeautifulSoup  # noqa: E402
from mdtools import escape_text  # noqa: E402

HERE = Path(__file__).resolve().parents[1]
WORK_ID = "tr-ru-rustem-and-zorab"
BOOK = re.compile(r"^К н и г а ")
DROP_LINE = re.compile(r"^(=+|Источник:.*|Lib\.ru.*)$")
EDITOR_NOTE = re.compile(r"^Написано в 1846")


def plain(line):
    """A line without the wiki's ''' and '' marks; letter-spaced words written together."""
    text = re.sub(r"'{2,}", "", line).strip()
    if BOOK.match(text):
        text = text.replace(" ", "").replace("Книга", "Книга ", 1)
    return text


def main():
    record = json.load(open(HERE / "raw" / "ws" / "tr-ru" / f"{WORK_ID}.json"))
    block = BeautifulSoup(record["html"], "lxml").select_one("pre").get_text()
    lines = block.split("\n")
    removed, chapters, title, body, source_words = [], [], None, [], []
    for raw in lines:
        stripped = raw.strip()
        text = plain(stripped)
        # Step 1: furniture and the edition's note are left out and listed.
        if DROP_LINE.match(text):
            removed.append(text); continue
        if EDITOR_NOTE.match(text):
            removed.append(text); continue
        source_words.extend(build_ws.words(text))
        # Step 2: a book starts a chapter; its title line follows as a heading.
        if BOOK.match(stripped.replace("'", "")):
            if title or body:
                chapters.append((title, body))
            title, body = text, []
            continue
        if stripped.startswith("'''") or stripped.startswith("''"):
            body.append(("heading", text)); continue
        if not text:
            body.append(("blank", "")); continue
        if re.fullmatch(r"_+", text):
            body.append(("break", "")); continue
        body.append(("line", escape_text(text)))
    chapters.append((title, body))
    # The title page before book one: the title (the work's own name) and Zhukovsky's subtitle.
    opening = [t for kind, t in chapters[0][1]] if chapters[0][0] is None else []
    out = []
    for number, (book, items) in enumerate(chapters):
        if book is None:
            continue
        blocks, verse = [], []

        def flush():
            if verse:
                blocks.append("  \n".join(verse)); verse.clear()
        for kind, text in items:
            if kind == "line":
                verse.append(text)
            else:
                flush()
                if kind == "heading":
                    blocks.append(f"### {escape_text(text)}")
                elif kind == "break":
                    blocks.append("* * *")
        flush()
        out.append({"title": book, "body": "\n\n".join(blocks)})
    # Step 3: the word check, in the source's order: the subtitle, then each book's name and text
    # (the title line "РУСТЕМ И ЗОРАБ" of the title page is the work's name).
    subtitle = [t for t in opening if t and t != "РУСТЕМ И ЗОРАБ"]
    out_words = [w for t in subtitle for w in build_ws.words(t)]
    for chapter in out:
        out_words.extend(build_ws.words(chapter["title"]))
        out_words.extend(build_ws.words(chapter["body"]))
    if subtitle:
        out[0]["body"] = "\n\n".join(f"*{escape_text(t)}*" for t in subtitle) + "\n\n" + out[0]["body"]
    source_check = list(source_words)
    title_words = build_ws.words("РУСТЕМ И ЗОРАБ")
    if source_check[:len(title_words)] == title_words:
        source_check = source_check[len(title_words):]
    difference = build_ws.first_difference(source_check, out_words)
    if difference:
        raise SystemExit(f"word check failed: {difference}")
    print(len(out), "books,", len(out_words), "words; removed:", removed)
    # Step 4: replace the work in the built pack and its report.
    plan = {w["id"]: w for w in json.load(open(HERE / "work" / "plan_tr.json"))}
    row = plan[WORK_ID]["row"]
    translated = int(re.search(r"\d{4}", row["translation_published_year"]).group())
    line = {"id": WORK_ID, "title": row["translated_title"].strip(), "author": row["author"].strip(),
            "author_died": int(re.search(r"\d{3,4}", row["author_death_year"]).group()) if re.search(r"\d{3,4}", row["author_death_year"] or "") else None,
            "language": "ru", "kind": "poem", "category": "poetry", "rating": None,
            "first_published": translated,
            "blurb": "", "translator": row["translator"].strip(),
            "source_title": f"Wikisource, CC BY-SA 4.0; formatting adapted; translated by {row['translator'].strip()} ({translated})",
            "source_url": f"https://{record['host']}/w/index.php?oldid={record['revid']}", "chapters": out}
    pack_path = HERE / "work" / "built_tr" / "tr-ru.jsonl.gz"
    lines_out = [json.loads(x) for x in gzip.open(pack_path, "rt", encoding="utf-8")]
    lines_out = [l for l in lines_out if l["id"] != WORK_ID] + [line]
    with gzip.open(pack_path, "wt", encoding="utf-8") as handle:
        handle.writelines(json.dumps(l, ensure_ascii=False) + "\n" for l in lines_out)
    report_path = HERE / "work" / "built_tr" / "_report_tr-ru.json"
    report = json.load(open(report_path))
    report["built"] = [b for b in report["built"] if b[0] != WORK_ID] + [
        [WORK_ID, len(out), sum(len(c["body"]) for c in out), len(out_words), "linked"]]
    report["short"] = [s for s in report["short"] if s[0] != WORK_ID]
    report["removed"][WORK_ID] = {"lines_left_out": removed,
                                  "formatting": "verse lines kept one per line; ''' marks made headings; letter-spaced book names written as words"}
    report["match"][WORK_ID] = {"match": "yes"}
    json.dump(report, open(report_path, "w"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
