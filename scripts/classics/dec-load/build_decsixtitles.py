"""decsixtitles: chapter titles of six long novels carry the part and book, from the source's own headings, so no two
chapters of a book share a title (coordinator, 1 Jan 2027). Title-only rows; numbers are those after decsixbooksfix.
Usage: python3 build_decsixtitles.py <table .tsv: book, chapter, title now, new title, note> <probe .jsonl> <live rows .jsonl.gz>"""
import csv, gzip, json, os, sys, collections
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT = os.path.join(ROOT, "content", "classics", "bulk-2026-11", "works-decsixtitles.jsonl.gz")
FOLDED = {"en-dec-war-and-peace": {26, 283, 291}, "en-dec-the-brothers-karamazov": {40, 56}}
ADDED = {"fr-les-miserables": {85: ("15", "Deuxième partie, livre premier, XV. Cambronne")}}
T = collections.defaultdict(list)
for r in csv.DictReader(open(sys.argv[1], encoding="utf-8"), delimiter="\t"): T[r["book"]].append(r)
P = {json.loads(l)["id"]: json.loads(l)["found"] for l in open(sys.argv[2])}
LIVE = {json.loads(l)["id"]: json.loads(l) for l in gzip.open(sys.argv[3], "rt", encoding="utf-8")}
rows, held = [], []
for i, rs in T.items():
    f = P.get(i)
    if not f:
        # a 16+ book a signed-out visitor can't see: found by its details instead of its address, and the
        # "from" titles are our loaded rows' (the loader still checks each against the live title)
        w = LIVE[i]; f = {"addr": None, "title": w["title"], "lang": w["language"], "author": w["author"], "translator": w.get("translator_name"),
                          "chapters": [[n, c["title"]] for n, c in enumerate(w["chapters"], 1)]}
    if f.get("likes") or f.get("comments"): held.append((i, "likes or comments")); continue
    live = {c[0]: c[1] for c in f["chapters"]}
    assert all(live.get(int(r["chapter"])) == r["title now"] for r in rs), i
    after = []
    for r in rs:
        k = int(r["chapter"])
        if k in FOLDED.get(i, ()): continue
        after.append((r["title now"], r["new title"]))
        if k in ADDED.get(i, {}): after.append(ADDED[i][k])
    assert len({t for _, t in after}) == len(after), i
    ch = [{"number": n, "from": a, "to": b} for n, (a, b) in enumerate(after, 1) if a != b]
    order = {"slug": f["addr"].split("/s/")[1]} if f["addr"] else {"author": f["author"], **({"translator_name": f["translator"]} if f["translator"] else {})}
    order.update({"title": f["title"], "language": f["lang"], "chapters": ch,
                  "reason": "part and book in front of the chapter title, from the source's headings (coordinator 1 Jan 2027)"})
    rows.append({"chapter_title_by_address": order})
    print(i, len(after), "chapters,", len(ch), "titles change")
with gzip.open(OUT, "wt", encoding="utf-8") as fo:
    for r in rows: fo.write(json.dumps(r, ensure_ascii=False) + "\n")
for h in held: print("HELD", *h)
