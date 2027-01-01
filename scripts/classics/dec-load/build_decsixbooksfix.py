"""decsixbooksfix (and decsixbooksfixb): whole rows for long novels whose chapter list differs from the source.
- A piece cut out at a heading or signature inside the text goes back into the chapter before it; its heading
  words become a line of the text again, where the source prints them. Every word stays, in order.
- A chapter the download missed goes in at its place, converted the same way as its neighbours.
The before-copy of each row is written to the laptop folder given, not to the repository.
Usage: python3 build_decsixbooksfix.py <live rows .jsonl.gz> <missing chapters .json> <before-copy dir>"""
import gzip, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
B = os.path.join(ROOT, "content", "classics", "bulk-2026-11")
sys.path.insert(0, HERE)
from patch_rows import as_stored, md5  # noqa: E402
PACKS = {
    "decsixbooksfix": {"en-dec-war-and-peace": {"fold": [26, 283, 291]}, "fr-les-miserables": {"insert_after": {85: "fr-les-miserables/Tome 2/Livre 1/15"}}},
    "decsixbooksfixb": {"en-dec-the-brothers-karamazov": {"fold": [40, 56]}},
}
LIVE = {json.loads(l)["id"]: json.loads(l) for l in gzip.open(sys.argv[1], "rt", encoding="utf-8")}
MISSING = json.load(open(sys.argv[2], encoding="utf-8"))   # {"<id>/<source page>": {"title": ..., "body": ...}}
words = lambda s: re.sub(r"\s+", " ", s).split()
os.makedirs(sys.argv[3], exist_ok=True)
for pack, books in PACKS.items():
    rows, before = [], []
    for i, rule in books.items():
        row = LIVE[i]; ch = row["chapters"]; before.append(row); new = []
        for k, c in enumerate(ch, 1):
            if k in rule.get("fold", []):
                t, b = new[-1]; new[-1] = (t, b.rstrip() + "\n\n" + c["title"].strip() + "\n\n" + c["body"].lstrip())
            else:
                new.append((c["title"], c["body"]))
            if k in rule.get("insert_after", {}):
                m = MISSING[rule["insert_after"][k]]; new.append((m["title"], m["body"]))
        # proof: all words of the old row (titles of folded pieces included) in the same order, plus the added chapters
        old_w = [w for k, c in enumerate(ch, 1) for w in (words(c["title"]) if k in rule.get("fold", []) else []) + words(c["body"])]
        added = {MISSING[v]["title"] for v in rule.get("insert_after", {}).values()}
        new_w = [w for t, b in new if not (t in added and b in [MISSING[v]["body"] for v in rule.get("insert_after", {}).values()]) for w in words(b)]
        assert new_w == old_w, (i, len(new_w), len(old_w))
        assert len(new) == len(ch) - len(rule.get("fold", [])) + len(rule.get("insert_after", {}))
        out = dict(row); out.pop("hidden_in_countries", None)  # countries stay as they are: a whole row that repairs the text carries no country list (Quinn, 1 Jan 2027)
        out["chapters"] = [dict(title=t, body=b) for t, b in new]
        # the first chapter whose text changes: the chapter before the first fold, or the first one put in
        out["moves_from"] = min([k - 1 for k in rule.get("fold", [])] + [k + 1 for k in rule.get("insert_after", {})])
        # the new text of that chapter, so the loader can tell a book half moved between two parts
        out["moves_md5"] = md5(as_stored(new[out["moves_from"] - 1][1], row.get("language")))
        rows.append(out)
        print(pack, i, len(ch), "->", len(new), "chapters; longest", max(len(b) for t, b in new))
    with gzip.open(os.path.join(B, f"works-{pack}.jsonl.gz"), "wt", encoding="utf-8") as f:
        for r in rows: f.write(json.dumps(r, ensure_ascii=False) + "\n")
    with gzip.open(os.path.join(sys.argv[3], f"{pack}-before.jsonl.gz"), "wt", encoding="utf-8") as f:
        for r in before: f.write(json.dumps(r, ensure_ascii=False) + "\n")
