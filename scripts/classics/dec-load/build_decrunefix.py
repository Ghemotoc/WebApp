"""decrunefix: single-word scan repairs in Danish and Swedish books, each checked against the printed page
scan of the same edition (coordinator, 1 Jan 2027). A patch (no text in the pack); the loader keeps the
older version as with any repair.
Usage: python3 build_decrunefix.py <live rows .jsonl.gz>"""
import gzip, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, HERE)
from patch_rows import as_stored, patch_row  # noqa: E402
OUT = os.path.join(ROOT, "content", "classics", "bulk-2026-11", "works-decrunefix.jsonl.gz")
# id: [(chapter position, old word, new word)]; each old word stands exactly once, as a whole word, in its chapter.
FIXES = {
    "da-dec-de-vilde-svaner": [(1, "liøjt", "højt"), (1, "livor", "hvor")],
    "da-dec-elverhj": [(1, "liøre", "høre")],
    "da-dec-den-standhaftige-tinsoldat": [(1, "lians", "hans")],
    "da-dec-boghveden": [(1, "liar", "har")],
    "da-dec-snedronningen": [(2, "lik", "fik")],
    "sv-dec-sagor-och-berattelser-h-c-andersen-2-delar": [(156, "llyga", "flyga")],
    "sv-dec-rosor-i-blom": [(19, "ctt", "ett")],
    "sv-dec-den-svenske-ulspegel": [(1, "rnästare", "mästare")],
    "sv-dec-norska-folksagor-och-afventyr": [(46, "lionom", "honom")],
}
want = set(FIXES); rows = []
for line in gzip.open(sys.argv[1], "rt", encoding="utf-8"):
    row = json.loads(line)
    if row["id"] not in want: continue
    bodies = {}
    for pos, old, new in FIXES[row["id"]]:
        body = bodies.get(pos, as_stored(row["chapters"][pos - 1]["body"], row.get("language")))
        rx = re.compile(r"(?<![^\W\d_])" + re.escape(old) + r"(?![^\W\d_])")
        assert len(rx.findall(body)) == 1, (row["id"], old)
        bodies[pos] = rx.sub(new, body)
    patch = patch_row(row, bodies)
    print(row["id"], [(e["position"], e["changes"]) for e in patch["patch"]])
    rows.append(patch); want.discard(row["id"])
assert not want, want
with gzip.open(OUT, "wt", encoding="utf-8") as f:
    for row in rows: f.write(json.dumps(row, ensure_ascii=False) + "\n")
