"""Compare every new pack's works word for word with the Wikisource pages they were built from.

What it is for: Robert's rule (30 Nov 2026) that a classic is word for word its source, with
only the formatting changed, checked for every book before it is loaded. The live books were
checked by tools/rebuild_live.py against out/live-sources/; the new packs were built from the
pages saved in raw/eu/<lang>/<id>.json, so this reads those same pages and measures the packed
text against them, with the same rules (runs of 5 words, the site's own furniture left out).
Who calls it: a person on the machine that holds raw/eu/ (the Mac that downloaded them):
    python3 tools/check_new_packs.py            # every out/<lang>.jsonl.gz
    python3 tools/check_new_packs.py de pl      # only these packs
What it writes: out/_check_new.csv, one row per work: how much of the source the book keeps
(kept), how much of the book is found in the source (in_source), and the longest source passages
the book lacks, so a person can read each and decide (an editor's page rightly left out, or lost text).
"""
import csv
import glob
import gzip
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rebuild_live as rl  # the comparison rules the live check used

HERE = os.path.dirname(os.path.abspath(__file__))
BASE = os.path.join(HERE, "..")
OUT = os.path.join(BASE, "out")
COLUMNS = ["id", "pack", "raw", "source_words", "book_words", "kept", "in_source", "missing_words", "longest_missing"]


def raw_path(work_id, language, old_ids):
    """The saved source of one work: raw/eu/<lang>/<id>.json under its old id if clean_packs renamed it."""
    for name in (old_ids.get(work_id), work_id):
        if not name:
            continue
        path = os.path.join(BASE, "raw", "eu", language, name + ".json")
        if os.path.exists(path):
            return path
    return None


def source_words_of(path):
    """The source's words by rebuild_live's rules; it reads .json.gz, so the plain file is gzipped to a temp copy."""
    temporary = path + ".check.json.gz"
    try:
        record = json.load(open(path, encoding="utf-8"))
        # raw/eu records keep the main page at the top level ({title, revid, html, subpages});
        # rebuild_live reads the live-sources shape, with the main page under "main" (1 Dec 2026).
        if "main" not in record:
            record = {**record, "main": {"title": record.get("title", ""), "revid": record.get("revid"),
                                         "html": record.get("html", "")}}
        with gzip.open(temporary, "wt", encoding="utf-8") as copy:
            json.dump(record, copy, ensure_ascii=False)
        # A work whose only subpage is its "whole text" page ("Wywczasy Młynowskie/całość") was
        # built from that page, so it is the source to compare with; rebuild_live otherwise leaves
        # whole-text pages out as repeats of the chapter pages (1 Dec 2026).
        subpage_names = [s["title"].split("/")[-1].strip() for s in record.get("subpages", [])]
        if subpage_names and all(rl.DROP_SUBPAGES.match(name) for name in subpage_names):
            return rl.source_words(temporary, whole_text=subpage_names[0])
        return rl.source_words(temporary)
    finally:
        if os.path.exists(temporary):
            os.remove(temporary)


def missing_runs(source, book_shingles):
    """Passages of 8 words or more in the source that the book lacks, longest first: (length, first words)."""
    runs, current = [], []
    for index in range(len(source) - 4):
        if tuple(source[index:index + 5]) not in book_shingles:
            current.append(source[index])
        elif current:
            runs.append(current)
            current = []
    if current:
        runs.append(current)
    runs = [run for run in runs if len(run) >= 8]
    return sorted(((len(run), " ".join(run[:20])) for run in runs), reverse=True)


def check_work(work, pack, old_ids):
    """One report row for one packed work."""
    row = {"id": work["id"], "pack": pack}
    path = raw_path(work["id"], work["language"] if len(work["language"]) <= 3 else pack, old_ids)
    if path is None:
        path = raw_path(work["id"], pack.split("-")[0], old_ids)
    if path is None:
        return {**row, "raw": "not found"}
    # Step 1: both texts as words, by the same rules the live check used.
    source = source_words_of(path)
    book = rl.work_words(work["chapters"])
    source_set, book_set = rl.shingles(source), rl.shingles(book)
    # Step 2: how much of each is found in the other, and what the book lacks.
    runs = missing_runs(source, book_set)
    return {**row, "raw": os.path.basename(path), "source_words": len(source), "book_words": len(book),
            "kept": round(rl.overlap(source_set, book_set), 4), "in_source": round(rl.overlap(book_set, source_set), 4),
            "missing_words": sum(length for length, _ in runs),
            "longest_missing": " | ".join(f"{length}: {head}" for length, head in runs[:3])}


def main():
    """Check the packs named on the command line, or all of them, and write out/_check_new.csv."""
    wanted = set(sys.argv[1:])
    report = json.load(open(os.path.join(OUT, "_clean_report.json"), encoding="utf-8"))
    old_ids = {work_id: entry.get("was") for work_id, entry in report.items() if entry.get("was")}
    rows = []
    for pack_path in sorted(glob.glob(os.path.join(OUT, "*.jsonl.gz"))):
        pack = os.path.basename(pack_path).split(".")[0]
        if wanted and pack not in wanted and pack.split("-")[0] not in wanted:
            continue
        for line in gzip.open(pack_path, "rt", encoding="utf-8"):
            work = json.loads(line)
            try:
                rows.append(check_work(work, pack, old_ids))
            except Exception as error:  # one broken source is reported, the rest still run
                rows.append({"id": work["id"], "pack": pack, "raw": f"error: {error}"})
        print(pack, len(rows), flush=True)
    with open(os.path.join(OUT, "_check_new.csv"), "w", newline="", encoding="utf-8") as handle:
        writer = csv.DictWriter(handle, fieldnames=COLUMNS)
        writer.writeheader()
        writer.writerows(rows)


if __name__ == "__main__":
    main()
