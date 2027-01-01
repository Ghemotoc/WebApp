"""decwordfix: single-word repairs in two live books, as a patch (no text in the pack).
Usage: python3 build_decwordfix.py <dir with the live rows: id.json>"""
import gzip, json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, HERE)
from patch_rows import as_stored, patch_row  # noqa: E402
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
    bodies = {}
    for pos, old, new in fixes:
        body = bodies.get(pos, as_stored(row["chapters"][pos - 1]["body"], row.get("language")))
        assert body.count(old) == 1, (work_id, old)
        bodies[pos] = body.replace(old, new)
    patch = patch_row(row, bodies)
    print(work_id, [(e["position"], e["changes"]) for e in patch["patch"]])
    rows.append(patch)
with gzip.open(OUT, "wt", encoding="utf-8") as f:
    for row in rows: f.write(json.dumps(row, ensure_ascii=False) + "\n")
