"""decjoinlines: a print line break inside a sentence becomes one space; the words stay identical. A patch
(load-classic.sql Step 1b3): no text in the pack.
Kept: breaks after sentence punctuation, lines under 50 characters, poetry books, breaks before a capital,
letter closings and signatures, hums and songs (KEEP below).
Usage: python3 build_decjoinlines.py <rows .jsonl.gz> <before-copy dir>"""
import gzip, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, HERE)
from patch_rows import as_stored, patch_row  # noqa: E402
OUT = os.path.join(ROOT, "content", "classics", "bulk-2026-11", "works-decjoinlines.jsonl.gz")
POETRY = {"en-dec-peacock-pie", "en-dec-the-listeners-and-other-poems", "en-dec-now-we-are-six", "en-dec-when-we-were-very-young"}
BREAK = re.compile(r'([^\n]{50,}?)(?<![.!?:;»"”’)\]—-])[ \t]*\n(?=[ \t]*[a-zäöüéáíóúñ])')
CLOSING = re.compile(r"affec|yours|hochachtungsvoll|empfehle mich|affectionate friend|Tiddle-um-tum|joggle", re.I)
def keep(body, m):
    """True for a break that stays: a letter closing, a signature, a hum or a song."""
    return bool(CLOSING.search(m.group(1).split("\n")[-1][-60:]) or CLOSING.search(body[m.end():].split("\n", 1)[0]))
rows = []
for line in gzip.open(sys.argv[1], "rt", encoding="utf-8"):
    r = json.loads(line)
    if r["id"] in POETRY: continue
    json.dump(r, open(os.path.join(sys.argv[2], r["id"] + ".json"), "w", encoding="utf-8"), ensure_ascii=False)
    bodies = {}
    for position, c in enumerate(r["chapters"], 1):
        old = as_stored(c["body"], r.get("language")); new = BREAK.sub(lambda m, b=old: m.group(0) if keep(b, m) else m.group(1).rstrip() + " ", old)
        assert old.split() == new.split(), (r["id"], c.get("title"))
        if new != old: bodies[position] = new
    if bodies:
        row = patch_row(r, bodies); rows.append(row)
        print(r["id"], "chapters:", len(row["patch"]), "changes:", sum(len(e["changes"]) for e in row["patch"]))
print(len(rows), "books")
with gzip.open(OUT, "wt", encoding="utf-8") as out:
    for r in rows: out.write(json.dumps(r, ensure_ascii=False) + "\n")
print(len(rows), "books")
