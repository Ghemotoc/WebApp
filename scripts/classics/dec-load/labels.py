"""LABELS-1: take translators' names (and an author's own name in brackets) off classic cover labels.

What it is for: Robert, 23 Dec 2026: "On the tags we should never have the translators." A title
such as "The Iliad (translated by Alexander Pope)" or an author such as "Walter Scott; translated by
A. H. Tammsaare" becomes "The Iliad" by Homer, or "Ivanhoe" by Walter Scott, and the translator goes
in translator_name, which the book's credit shows. A title ending in its own author's name in
brackets ("Ana (Hüseyn Cavid)") loses the brackets too.
Input: content/classics/plan-2026-12/label-fixes.json, one entry per work id: the new title and/or
author, and for an empty credit the translator's name, year of death and rights, each from the
source page (never guessed). What it changes: every pack row with that id (keeping the old label as
was_title / was_author so the loader finds the book under it), the tags list, and it writes
works-labelfix.jsonl.gz (labels_only rows for the books already loaded) and label-fixes.csv.
Who runs it: a person, once, from the repository root: python3 scripts/classics/dec-load/labels.py
It is safe to run twice: a row already fixed is left as it is.
"""
import csv
import glob
import gzip
import json
import os

PACKS = "content/classics/bulk-2026-11"
PLAN = "content/classics/plan-2026-12/label-fixes.json"
TAGS = ["content/classics/tags/classic-tags.jsonl", "content/classics/tags/classic-tags-histdoc.jsonl"]
# Packs not loaded yet on 23 Dec 2026 (load-batches2.txt): their rows are fixed, but need no labelfix row.
NOT_LOADED = {"decpali", "decscriptured", "decrufix", "decanthems", "decscifia", "decscifib", "decscific",
              "decnonfictiona", "decnonfictionb", "decnonfictionc", "decreligiousa", "decreligiousb",
              "decreligiousc", "decmythsa", "decsciencea", "decwomena", "decsacred", "dectopup", "decrepair", "decrepairb", "decrepairc", "decrepaird", "decrepaire", "decrating",
              "histdoc", "labelfix", "decownpage", "decmature", "histdocheld", "decpolitical",
              "deckidsrating", "decpoliticalfix", "decgrimm", "deccarolfix", "decanthemfix", "dectwintitles", "decchinaback", "decincompletefix",
              "deckidsa", "deckidsb", "deckidsc", "deckidsd", "deckidse", "deckidsf", "deckidsg", "deckidsh",
              "deckidsheld", "deckidsrepair"}
CREDIT = ("translator_name", "translator_died_year", "translation_rights")


def read(path):
    """A pack's rows, as dicts."""
    with gzip.open(path, "rt", encoding="utf-8") as lines:
        return [json.loads(line) for line in lines if line.strip()]


def write(path, rows):
    """Write rows back the way the packs are written (one JSON object per line, gzip)."""
    with gzip.open(path, "wt", encoding="utf-8") as out:
        for row in rows:
            out.write(json.dumps(row, ensure_ascii=False) + "\n")


def fix_row(row, fix):
    """Give one row its corrected label. Returns: (old title, old author) when it changed, else None."""
    old_title, old_author = row.get("title"), row.get("author")
    changed = False
    if fix.get("title") and row.get("title") != fix["title"]:
        row.setdefault("was_title", old_title)
        row["title"] = fix["title"]
        changed = True
    if fix.get("author") and row.get("author") != fix["author"]:
        row.setdefault("was_author", old_author)
        row["author"] = fix["author"]
        if "author_died" in fix:
            row["author_died"] = fix["author_died"]
        changed = True
    if fix.get("translator_name") and not row.get("translator_name"):
        for key in CREDIT:
            if fix.get(key) is not None:
                row[key] = fix[key]
        changed = True
    # A credit this load wrote itself, now completed ("Andrew Lang" -> all three translators): the
    # old one stays as was_translator_name so the loader finds the book and replaces only that value.
    if fix.get("was_translator_name") and row.get("translator_name") == fix["was_translator_name"]:
        row["was_translator_name"] = fix["was_translator_name"]
        for key in CREDIT:
            if fix.get(key) is not None:
                row[key] = fix[key]
        changed = True
    return (old_title, old_author) if changed else None


def main():
    plan = json.load(open(PLAN, encoding="utf-8"))
    report, labelfix, fixed_rows = [], {}, {}
    # Step 1: every pack row of a planned work gets its new label (deleted and withdrawn rows too,
    # so the deletion list names the book as the site will then call it).
    for path in sorted(glob.glob(f"{PACKS}/works-*.jsonl.gz")):
        pack = os.path.basename(path)[len("works-"):-len(".jsonl.gz")]
        if pack == "labelfix":
            continue
        rows, touched = read(path), False
        for row in rows:
            fix = plan.get(row.get("id"))
            if not fix or "title" not in row:
                continue
            if fix_row(row, fix) is not None:
                touched = True
            # The list and works-labelfix cover every planned row, also one fixed by an earlier run.
            before = (row.get("was_title", row.get("title")), row.get("was_author", row.get("author")))
            fixed_rows[row["id"]] = row
            live = pack not in NOT_LOADED and not row.get("delete") and not row.get("withdraw")
            report.append({"pack": pack, "id": row["id"], "language": row.get("language"),
                           "loaded": "live" if live else "still to load", "group": fix.get("group", ""),
                           "title_before": before[0], "title_after": row["title"],
                           "author_before": before[1], "author_after": row["author"],
                           "translator_name": row.get("translator_name") or "",
                           "translator_died_year": row.get("translator_died_year") or "",
                           "translation_rights": row.get("translation_rights") or "",
                           "source": fix.get("src", row.get("source_url") or ""),
                           "unsure": fix.get("unsure", ""), "note": fix.get("note", "")})
            # Step 2: a book already on the site gets a labels_only row: label and empty credit only.
            if live:
                labelfix[row["id"]] = {key: row[key] for key in (
                    "id", "title", "was_title", "author", "was_author", "author_died", "language",
                    "original_language", "translator_name", "was_translator_name", "translator_died_year",
                    "translation_rights", "source_url") if row.get(key) is not None}
                labelfix[row["id"]].update(details_only=True, labels_only=True, chapters=[])
        if touched:
            write(path, rows)
    write(f"{PACKS}/works-labelfix.jsonl.gz", list(labelfix.values()))
    # Step 3: the tags list follows the packs. A work that now shares its title, author and language
    # with another names its translator and source, so each translation keeps its own tags.
    pack_rows = {}
    for path in sorted(glob.glob(f"{PACKS}/works-*.jsonl.gz")):
        if "labelfix" not in path:
            for row in read(path):
                if "title" in row and not row.get("delete"):
                    pack_rows[row["id"]] = row
    for tags_path in TAGS:
        lines = [json.loads(line) for line in open(tags_path, encoding="utf-8") if line.strip()]
        for line in lines:
            row = fixed_rows.get(line["id"])
            if row:
                for key in ("title", "author", "was_title", "was_author"):
                    if row.get(key):
                        line[key] = row[key]
                line.setdefault("language", row.get("language"))
        shared = {}
        for line in lines:
            shared.setdefault((line["author"], line["title"]), []).append(line)
        for group in shared.values():
            if len(group) > 1:
                for line in group:
                    row = pack_rows.get(line["id"], {})
                    if row.get("language"):
                        line.setdefault("language", row["language"])
                languages = [line.get("language") for line in group]
                for line in group:
                    row = pack_rows.get(line["id"], {})
                    if languages.count(line.get("language")) > 1:
                        for key in ("translator_name", "was_translator_name", "source_url"):
                            if row.get(key):
                                line[key] = row[key]
        with open(tags_path, "w", encoding="utf-8") as out:
            for line in lines:
                out.write(json.dumps(line, ensure_ascii=False) + "\n")
    # Step 4: the before/after list.
    with open("content/classics/plan-2026-12/label-fixes.csv", "w", encoding="utf-8", newline="") as out:
        writer = csv.DictWriter(out, fieldnames=list(report[0]) if report else ["id"])
        writer.writeheader()
        writer.writerows(report)
    print(f"{len(report)} pack rows fixed, {len(labelfix)} books already loaded go in works-labelfix")


if __name__ == "__main__":
    main()
