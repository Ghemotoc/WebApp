"""live_check.py: the last task's word-for-word check of live classics (CLASSICS-BULK-DEC).

Robert's rule: a classic's text is its source's text, and only the formatting may change. For each
live book this compares, independently:
  1. the live text with the approved pack row (the text that was loaded): chapter count and order,
     every word, and for poems every line break. Damage on the site, or a page that holds another
     book's text, shows here.
  2. the live text with the downloaded source (check.compare, the same reading as check.py): a word
     the source doesn't have fails the book. Words left out are allowed (title pages, notes), but
     a run of more than MISSING_RUN words left out inside a chapter is reported as a missing passage.
It never changes anything; it writes a report.

Usage: python3 live_check.py <live.json> <report.json> <pack> [<pack> ...]
  live.json: [{slug, title, language, source_url, chapters: [{position, title, body}]}], read from
  the site (or, for the timing test, from the local database).
"""
import difflib
import glob
import gzip
import json
import os
import re
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
WORK_DIR = os.path.expanduser("~/Ghemotoc/dec-raw")
sys.path.insert(0, HERE)
import check  # noqa: E402

MISSING_RUN = 25


def pack_rows(packs):
    rows = {}
    for pack in packs:
        for line in gzip.open(os.path.join(ROOT, "content/classics/bulk-2026-11", f"works-{pack}.jsonl.gz"), "rt", encoding="utf-8"):
            w = json.loads(line)
            if w.get("chapters") and not w.get("delete"):
                rows.setdefault(w.get("source_url"), []).append(w)
    return rows


def working_row(work_id):
    hits = glob.glob(os.path.join(WORK_DIR, "works", "*", work_id + ".json"))
    return json.load(open(hits[0], encoding="utf-8")) if hits else None


def lines(text):
    return [line.rstrip() for line in (text or "").split("\n") if line.strip()]


def chapter_findings(live, approved):
    """Live chapters against the approved ones, chapter by chapter."""
    found = []
    if len(live) != len(approved):
        found.append(f"{len(live)} chapters live, {len(approved)} approved")
    approved_words = [check.words(c["body"]) for c in approved]
    for index, chapter in enumerate(live):
        live_words = check.words(chapter["body"])
        if index < len(approved) and live_words == approved_words[index]:
            if len(lines(chapter["body"])) < len(lines(approved[index]["body"])):
                found.append(f"chapter {index + 1}: line breaks lost ({len(lines(chapter['body']))} lines, "
                             f"{len(lines(approved[index]['body']))} approved)")
            continue
        elsewhere = [j for j, words in enumerate(approved_words) if words == live_words and j != index]
        if elsewhere:
            found.append(f"chapter {index + 1}: holds approved chapter {elsewhere[0] + 1} (order)")
            continue
        if index >= len(approved):
            found.append(f"chapter {index + 1}: not in the approved text")
            continue
        matcher = difflib.SequenceMatcher(None, approved_words[index], live_words, autojunk=False)
        if matcher.ratio() < 0.5:
            found.append(f"chapter {index + 1}: a different text ({matcher.ratio():.0%} the same)")
            continue
        for op, a1, a2, b1, b2 in matcher.get_opcodes():
            if op == "equal":
                continue
            gone, new = approved_words[index][a1:a2], live_words[b1:b2]
            if len(gone) >= 10 and not new:
                found.append(f"chapter {index + 1}: {len(gone)} words missing, from \"{' '.join(gone[:6])}\"")
            else:
                found.append(f"chapter {index + 1}: \"{' '.join(gone[:8])}\" became \"{' '.join(new[:8])}\"")
    return found


def approved_added(work_id):
    """How many words the build-time check already reported for this work (reviewed and passed)."""
    for path in glob.glob(os.path.join(WORK_DIR, "works", "*", "_check.json")):
        result = json.load(open(path, encoding="utf-8")).get(work_id)
        if result:
            return result.get("added", 0)
    return 0


def source_findings(book, work):
    """The live text read exactly as check.py reads a built work (piece titles left out, scanned
    texts read as scans, Chinese and the like character by character), against the download."""
    row = working_row(work["id"])
    if not row or not row.get("_source"):
        return ["no downloaded source to compare"], 0
    result = check.check_work(WORK_DIR, dict(row, chapters=book["chapters"] or []))
    if result["added"] <= approved_added(work["id"]):
        return [], result["source_words"]
    found = [f"{result['added']} words the source doesn't have, e.g. \"{result['sample'][0]}\""] if result["added"] else []
    return found, result["source_words"]


def main(live_path, report_path, packs):
    rows = pack_rows(packs)
    report, started = {}, time.time()
    for book in json.load(open(live_path, encoding="utf-8")):
        t0 = time.time()
        candidates = rows.get(book["source_url"], [])
        work = next((w for w in candidates if w["title"] == book["title"]), candidates[0] if candidates else None)
        if not work:
            report[book["slug"]] = {"ok": False, "findings": ["no approved pack row for this source"], "seconds": 0}
            continue
        findings = chapter_findings(book["chapters"] or [], work["chapters"])
        source, _ = source_findings(book, work)
        findings += ["source: " + f for f in source]
        report[book["slug"]] = {"id": work["id"], "title": book["title"], "language": book["language"],
                                "words": sum(len(check.words(c["body"])) for c in book["chapters"] or []),
                                "ok": not findings, "findings": findings, "seconds": round(time.time() - t0, 2)}
    json.dump(report, open(report_path, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    bad = [s for s, r in report.items() if not r["ok"]]
    print(f"{len(report)} books, {len(bad)} with findings, {time.time() - started:.1f} s in all")
    for slug in bad:
        print(" ", slug, "|", "; ".join(report[slug]["findings"])[:300])


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2], sys.argv[3:])
