"""decwordfix: single-word repairs in two live books, the rest of each text unchanged (checked word by word).
Usage: python3 build_decwordfix.py <dir with the live rows: id.json>"""
import gzip, json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT = os.path.join(ROOT, "content", "classics", "bulk-2026-11", "works-decwordfix.jsonl.gz")
# id: [(chapter position, old text, new text)]; each old text occurs exactly once in its chapter.
FIXES = {
    "da-dec-den-lille-pige-med-svovlstikkerne": [(1, "ikke at linde", "ikke at finde"), (1, "men liun frøs", "men hun frøs"),
                                                  (1, "nej, livad var det", "nej, hvad var det")],
    "ro-amintiri-din-copilarie": [(2, "casa parinteascã din", "casa părintească din")],
}
rows = []
for work_id, fixes in FIXES.items():
    row = json.load(open(os.path.join(sys.argv[1], work_id + ".json"), encoding="utf-8"))
    before = [c["body"] for c in row["chapters"]]
    for pos, old, new in fixes:
        body = row["chapters"][pos - 1]["body"]
        assert body.count(old) == 1, (work_id, old)
        row["chapters"][pos - 1]["body"] = body.replace(old, new)
    changed = sum(a != b for c, b in zip(row["chapters"], before) for a in [c["body"]] if a != b)
    words = sum(x != y for c, b in zip(row["chapters"], before) for x, y in zip(c["body"].split(), b.split()))
    assert all(len(c["body"].split()) == len(b.split()) for c, b in zip(row["chapters"], before))
    print(work_id, "chapters changed:", changed, "words changed:", words)
    rows.append(row)
with gzip.open(OUT, "wt", encoding="utf-8") as f:
    for row in rows: f.write(json.dumps(row, ensure_ascii=False) + "\n")
