"""Plan the Arabic and Persian Wikisource download (Job 2, 1 Dec 2026).

What it does: reads the research lists (lists/arabic__ar.csv, lists/persian__fa.csv), keeps only the
rows marked "Free worldwide" or "Free with blocks", and gives each row a work id and a starting page.
Ids of works already in the first download (../eu-download/eu/rows.json) are kept, so the old 74
Arabic and 27 Persian works keep their ids; new rows get the same slug rule ("<lang>-" + the English
title in lower case, non-letters as "-", at most 60 characters).

Who calls it: a person, once per list change:
    python3 tools/plan_ws.py
What comes next: tools/search_ws.py finds pages for rows with no address (it reads and updates
work/plan.json), then tools/fetch_ws.py downloads, then tools/build_ws.py builds the packs.

Output: work/plan.json = {lang: [{id, host, title, author, origin, row}, ...]}. origin is
"old_built", "old_short" (in the first download), "new" (has an address) or "unlinked" (no address).
"""
import csv
import json
import re
import urllib.parse
from pathlib import Path

HERE = Path(__file__).resolve().parents[1]
EU = HERE.parent / "eu-download"
LISTS = {"ar": "arabic__ar.csv", "fa": "persian__fa.csv"}
LOADABLE = {"Free worldwide", "Free with blocks"}


def normalised(url):
    """One spelling for a Wikisource address (escapes, underscores, end slash)."""
    return urllib.parse.unquote(url or "").replace("_", " ").strip().rstrip("/")


def page_of(url):
    """The page title in a Wikisource address ("https://ar.wikisource.org/wiki/X" -> "X")."""
    return normalised(url).split("/wiki/", 1)[1] if "/wiki/" in url else None


def slug(language, english):
    """The id rule of the first download (checked against all 308 old ids)."""
    return language + "-" + re.sub(r"[^a-z0-9]+", "-", english.lower()).strip("-")[:60].strip("-")


def main():
    old_rows = json.load(open(EU / "eu" / "rows.json"))
    plan = {}
    for language, list_name in LISTS.items():
        # Step 1: what the first download did with each old row (built or short).
        report = json.load(open(EU / "out" / f"_report_{language}.json"))
        built = {entry[0] for entry in report["built"]}
        old_by_url = {normalised(r[4]["wikisource_url"]): r[0] for r in old_rows[language]}
        works, used = [], set()
        for row in csv.DictReader(open(HERE / "lists" / list_name, encoding="utf-8")):
            if row["worldwide_status"] not in LOADABLE:
                continue
            url = row["wikisource_url"].strip()
            # Step 2: the old id when the address was in the first download, else a new slug.
            work_id = old_by_url.get(normalised(url)) if url else None
            if work_id:
                origin = "old_built" if work_id in built else "old_short"
            else:
                work_id = slug(language, row["title_english"] or row["title_original"])
                origin = "new" if url else "unlinked"
            # Two rows with one English title: number the second.
            base, number = work_id, 2
            while work_id in used:
                work_id = f"{base}-{number}"; number += 1
            used.add(work_id)
            host = urllib.parse.urlparse(url).netloc if url else f"{language}.wikisource.org"
            works.append({"id": work_id, "host": host, "title": page_of(url) if url else None,
                          "author": row["author"], "origin": origin, "row": row})
        plan[language] = works
        counts = {}
        for work in works:
            counts[work["origin"]] = counts.get(work["origin"], 0) + 1
        print(language, len(works), counts)
    out = HERE / "work"
    out.mkdir(exist_ok=True)
    # Keep pages search_ws.py already found for unlinked rows.
    previous = out / "plan.json"
    if previous.exists():
        found = {w["id"]: w for ws in json.load(open(previous)).values() for w in ws if w.get("found")}
        for works in plan.values():
            for work in works:
                if work["id"] in found:
                    work.update({k: found[work["id"]][k] for k in ("title", "host", "found")})
    json.dump(plan, open(previous, "w"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
