"""deccreanga: in Amintiri din copilărie part 3, "\\1." shows its backslash (a backslash before a digit is no
Markdown escape); "1\\." keeps the number without making a list. A patch (load-classic.sql Step 1b3).
Usage: python3 build_deccreanga.py <live rows .jsonl.gz>"""
import gzip, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, HERE)
from patch_rows import as_stored, patch_row  # noqa: E402
OUT = os.path.join(ROOT, "content", "classics", "bulk-2026-11", "works-deccreanga.jsonl.gz")
row = next(json.loads(l) for l in gzip.open(sys.argv[1], "rt", encoding="utf-8") if '"ro-amintiri-din-copilarie"' in l[:300])
body = as_stored(row["chapters"][2]["body"], row.get("language"))
new = re.sub(r"(?m)^\\([0-9])\.", r"\1\\.", body)
assert new.count("\\.") - body.count("\\.") == 4 and len(new) == len(body)
patch = patch_row(row, {3: new})
print([e["changes"] for e in patch["patch"]])
with gzip.open(OUT, "wt", encoding="utf-8") as f: f.write(json.dumps(patch, ensure_ascii=False) + "\n")
