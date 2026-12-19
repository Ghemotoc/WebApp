"""Books still in copyright, or offered for non-commercial use only, that came in with the December list (19 Dec 2026).
Found by reading the notice at the head of every downloaded file. Each leaves its pack; one that had loaded already is
withdrawn through works-decrepair (Robert, 30 Nov 2026: a book that can't be fixed is removed entirely).
Usage: rights.py <bulk folder> <plan folder> <tags file>
"""
import csv
import gzip
import json
import sys

from missing_pages import save

READERS = "a modern edition, copyright 2002 by its editor"
OUT = {
    "en-dec-all-four-gospels-for-readers": READERS,
    "en-dec-the-gospel-of-john-for-readers": READERS,
    "en-dec-the-gospel-of-luke-for-readers": READERS,
    "en-dec-the-gospel-of-mark-for-readers": READERS,
    "en-dec-the-gospel-of-matthew-for-readers": READERS,
    "en-dec-the-story-of-the-prophet-jonas": "this edition is copyright 2004, for non-commercial use only",
    "en-dec-shaman": "in copyright everywhere (1991)",
    "en-dec-the-saracen-land-of-the-infidel": "in copyright everywhere (1989)",
    "en-dec-the-saracen-the-holy-war": "in copyright everywhere (1989)",
    "en-dec-bad-medicine": "the file claims a copyright of 2003",
}
LOADED = ("decwidea", "decwideb")


def main():
    folder, plan, tags = sys.argv[1:4]
    gone, withdrawn = [], []
    for pack in ("decreligiousa", "decreligiousb", "decreligiousc", "decwidea"):
        path = f"{folder}/works-{pack}.jsonl.gz"
        works = [json.loads(line) for line in gzip.open(path, "rt", encoding="utf-8")]
        for work in works:
            if work.get("id") in OUT:
                gone.append(work)
                if pack in LOADED:
                    withdrawn.append(dict(work, chapters=[], withdraw=True))
        save(path, [w for w in works if w.get("id") not in OUT])
    assert {w["id"] for w in gone} == set(OUT), set(OUT) - {w["id"] for w in gone}
    path = f"{folder}/works-decrepair.jsonl.gz"
    repair = [json.loads(line) for line in gzip.open(path, "rt", encoding="utf-8")]
    save(path, [w for w in repair if w.get("id") not in OUT] + withdrawn)
    lines = [l for l in open(tags, encoding="utf-8") if json.loads(l)["id"] not in OUT]
    open(tags, "w", encoding="utf-8").writelines(lines)
    path = f"{plan}/dropped-on-load.csv"
    head = next(csv.reader(open(path, encoding="utf-8")))
    with open(path, "a", encoding="utf-8", newline="") as out:
        for w in gone:
            row = {"id": w["id"], "title": w["title"], "author": w["author"], "reason": "Out: " + OUT[w["id"]]}
            csv.writer(out, lineterminator="\n").writerow([row.get(name, "") for name in head])
    print(len(gone), "out,", len(withdrawn), "withdrawn;", head)


main()
