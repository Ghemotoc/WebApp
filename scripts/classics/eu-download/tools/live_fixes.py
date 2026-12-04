"""Apply the fixes a person wrote down after reading a live classic (live-fixes.csv).

What it is for: Robert's rule (30 Nov 2026) that a classic holds only the author's own words,
word for word, with headers, page numbers and editors' pages taken out. Some of that furniture
can't be found by a pattern: an editor's preface, a publisher's title page, a translator's
introduction, the papers of a trial printed after a novel. Each was read by a person and written
down as one row of live-fixes.csv, so every change is listed per book and can be checked.
Who calls it: tools/rebuild_live.py, once per live work, after the source repair and clean-up.
What it calls: nothing outside this file.

The rows: id, action, chapter, value, why.
  action remove     takes the chapter out (an editor's or translator's page, a contents list)
  action trim_start keeps the chapter from the first place `value` appears (title pages before it)
  action trim_end   keeps the chapter up to the end of the first place `value` appears
  action drop_text  deletes the exact text `value` wherever it stands in the chapter
  action rename     gives the chapter the title `value`
  action respace    `value` is "old => new": the same words, set differently (letter-spaced "N a c h t"
                    becomes "Nacht"); refused if the words change, so only the formatting moves
  chapter           an exact title, a title prefix ending in "*", or "#N" for the Nth chapter (from 0; "#-1" is the last)
Every row must match: a row that finds nothing raises an error, so a fix never silently lapses.
"""
import csv
import os

HERE = os.path.dirname(os.path.abspath(__file__))
FIXES = os.path.join(HERE, "..", "live-fixes.csv")
ACTIONS = ("remove", "trim_start", "trim_end", "drop_text", "rename", "respace")

_rows = None


def rows_for(work_id):
    """The rows of live-fixes.csv for one work, read once per run."""
    global _rows
    if _rows is None:
        _rows = {}
        if os.path.exists(FIXES):
            with open(FIXES, encoding="utf-8") as handle:
                for row in csv.DictReader(handle):
                    if row["action"] not in ACTIONS:
                        raise ValueError(f"live-fixes.csv: unknown action {row['action']!r} for {row['id']}")
                    _rows.setdefault(row["id"], []).append(row)
    return _rows.get(work_id, [])


def matching_indexes(chapters, selector):
    """The positions of the chapters a row's `chapter` column names."""
    if selector.startswith("#"):
        index = int(selector[1:])
        if index < 0:  # "#-1" is the last chapter
            index += len(chapters)
        return [index] if 0 <= index < len(chapters) else []
    if selector.endswith("*"):
        prefix = selector[:-1]
        return [i for i, chapter in enumerate(chapters) if chapter["title"].startswith(prefix)]
    return [i for i, chapter in enumerate(chapters) if chapter["title"] == selector]


def fix_body(body, action, value):
    """Return the chapter text after one trim or deletion, or None when `value` isn't in it."""
    if action == "respace":
        old, new = value.split(" => ", 1)
        if old.replace(" ", "") != new.replace(" ", ""):
            raise ValueError(f"respace may only move spaces: {old!r} => {new!r}")
        return body.replace(old, new) if old in body else None
    place = body.find(value)
    if place < 0:
        return None
    if action == "trim_start":
        return body[place:]
    if action == "trim_end":
        return body[:place + len(value)]
    # drop_text: take the text out and close up the blank lines it leaves.
    text = body.replace(value, "")
    while "\n\n\n" in text:
        text = text.replace("\n\n\n", "\n\n")
    return text.strip("\n")


def apply_fixes(work_id, chapters):
    """Apply every row for one work. Returns (chapters, notes), notes being one line per fix.

    Errors: ValueError when a row names no chapter, or none of its chapters holds the text, so it is fixed, not ignored.
    """
    notes = []
    for row in rows_for(work_id):
        # Step 1: find the chapters the row is about.
        indexes = matching_indexes(chapters, row["chapter"])
        if not indexes:
            raise ValueError(f"{work_id}: live-fixes.csv names no chapter {row['chapter']!r}")
        # Step 2: take chapters out, rename them, or change their text.
        if row["action"] == "remove":
            titles = [chapters[i]["title"] for i in indexes]
            chapters = [c for i, c in enumerate(chapters) if i not in indexes]
            notes.append(f"removed {', '.join(titles)} ({row['why']})")
            continue
        changed = 0
        for index in indexes:
            chapter = chapters[index]
            if row["action"] == "rename":
                chapters[index] = {**chapter, "title": row["value"]}
                notes.append(f"renamed {chapter['title']} to {row['value']}")
                changed += 1
                continue
            body = fix_body(chapter["body"], row["action"], row["value"])
            if body is None:  # this chapter doesn't hold the text; another one the row names may
                continue
            removed_words = len(chapter["body"].split()) - len(body.split())
            chapters[index] = {**chapter, "body": body}
            notes.append(f"{row['action']} in {chapter['title']}: {removed_words} words out ({row['why']})")
            changed += 1
        if not changed:
            raise ValueError(f"{work_id}: {row['action']} text not found in {row['chapter']!r}")
    return chapters, notes
