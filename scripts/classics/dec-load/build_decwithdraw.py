"""decwithdrawone, decwithdrawrest: withdraw rows (load-classic.sql Step 1b) for the works in keep-hidden-ids.txt.
Each row carries only the fields that find the work (title, author and language as stored now), its source and
the withdraw text. Usage: python3 -I build_decwithdraw.py <rows.json: id -> title, author, language, source_url>"""
import gzip, json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
PACKS = os.path.join(ROOT, "content", "classics", "bulk-2026-11")
ids = [l.split()[0] for l in open(os.path.join(ROOT, "scripts", "classics", "keep-hidden-ids.txt"), encoding="utf-8") if l.strip() and not l.startswith("#")]
found = json.load(open(sys.argv[1], encoding="utf-8"))
FIRST = "pt-the-good-black-man"
def row(i):
    r = found[i]
    return {"id": i, "title": r["title"], "author": r["author"], "language": r["language"], "source_url": r["source_url"],
            "withdraw": "not offered on the site", "chapters": []}
for name, chosen in (("decwithdrawone", [FIRST]), ("decwithdrawrest", [i for i in ids if i != FIRST])):
    with gzip.open(os.path.join(PACKS, f"works-{name}.jsonl.gz"), "wt", encoding="utf-8") as out:
        for i in chosen: out.write(json.dumps(row(i), ensure_ascii=False) + "\n")
    print(name, len(chosen), "rows")
