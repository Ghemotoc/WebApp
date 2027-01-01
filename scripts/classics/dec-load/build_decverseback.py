"""decverseback: line ends that the four line-end packs (decproselinesfirst, decproselinesbfirst, decproselines,
decproselinesb) joined inside verse, lists, letters' closings and entries go back: one space becomes two spaces
and a new line again, at the very place the pack joined. A patch (load-classic.sql Step 1b3): no text in the pack, the words stay identical. It is an ordinary patch
that keeps a revision: the "line_ends" kind without a revision only joins lines, it never puts them back.
The places come from a list kept on the laptop (pack, book, chapter, place in the text the pack started from),
read one by one against the source's line width; one book's entries (a word in capitals and a colon) all go back.
The current text of each chapter is made again from the rows in load order, every later patch applied, and each
place is followed through those patches, then checked: a single space there, the words on both sides unchanged.
Usage: python3 build_decverseback.py <places .tsv> <out pack .jsonl.gz> [entry book id ...]"""
import gzip, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from patch_rows import as_stored, md5  # noqa: E402

B = os.path.join(HERE, "..", "..", "..", "content", "classics", "bulk-2026-11")
LINE_PACKS = ["decproselinesfirst", "decproselinesbfirst", "decproselines", "decproselinesb"]
ENTRY = re.compile(r"[A-ZÀ-ÖØ-ÞŒ][A-ZÀ-ÖØ-ÞŒ' \-]{1,40}(?:\s*\([^)]{0,30}\))?\s*:")


def loaded_order():
    order = [l.split()[0] for l in open(os.path.expanduser("~/Ghemotoc/dec-raw/logs/loaded-packs.txt")) if l.strip()]
    return [p for p in dict.fromkeys(order) if os.path.exists(os.path.join(B, f"works-{p}.jsonl.gz"))]


def apply(body, changes):
    for pos, old, new in sorted(changes, key=lambda x: -x[0]):
        assert body[pos:pos + len(old)] == old
        body = body[:pos] + new + body[pos + len(old):]
    return body


def follow(pos, changes):
    """Where a place in the old text sits after the changes."""
    return pos + sum(len(n) - len(o) for p, o, n in changes if p < pos)


def main():
    places_file, out_file = sys.argv[1:3]
    entry_books = set(sys.argv[3:])
    want = {}  # (id, chapter) -> [(pack, pos)]
    for line in open(places_file, encoding="utf-8"):
        pack, book, chapter, pos = line.rstrip("\n").split("\t")[:4]
        if pack == "pack": continue
        want.setdefault((book, int(chapter)), []).append((pack, int(pos)))
    ids = {b for b, _ in want} | entry_books
    order = loaded_order()
    rows, text, tracked, last_whole = {}, {}, {}, {}
    for p in order:
        for line in gzip.open(os.path.join(B, f"works-{p}.jsonl.gz"), "rt", encoding="utf-8"):
            m = re.search(r'"id": "([^"]+)"', line[:600])
            if not m or m.group(1) not in ids: continue
            w = json.loads(line)
            book = w["id"]
            for k, v in w.items():
                if k not in ("chapters", "patch"): rows.setdefault(book, {})[k] = v
            lang = rows[book].get("language")
            if w.get("chapters"):
                for n, c in enumerate(w["chapters"], 1):
                    text[(book, n)] = as_stored(c.get("body") or "", lang)
                    tracked.pop((book, n), None); last_whole[(book, n)] = p
            for q in w.get("patch") or []:
                key = (book, q["position"])
                if key not in text or md5(text[key]) != q["before_md5"]:
                    continue
                if p in LINE_PACKS and (key in want or book in entry_books):
                    joined = [c[0] for c in q["changes"] if c[1] == "  \n" and c[2] == " "]
                    mine = {pos for pk, pos in want.get(key, []) if pk == p}
                    if book in entry_books:
                        for pos in joined:
                            if ENTRY.match(text[key][pos + 3:pos + 60]): mine.add(pos)
                    tracked.setdefault(key, []).extend((pos, text[key][max(0, pos - 30):pos], text[key][pos + 3:pos + 30]) for pos in sorted(mine))
                    # follow every tracked place (old and new) through this patch
                    tracked[key] = [(follow(pos, q["changes"]), a, b) for pos, a, b in tracked[key]]
                elif key in tracked:
                    tracked[key] = [(follow(pos, q["changes"]), a, b) for pos, a, b in tracked[key]]
                text[key] = apply(text[key], q["changes"])
    if os.environ.get("DUMP"):  # laptop only: the current text of each chapter with a place, for reading
        with open(os.environ["DUMP"], "w", encoding="utf-8") as f:
            json.dump({f"{k[0]}|{k[1]}": [text[k], sorted(set(p for p, _, _ in v))] for k, v in tracked.items()}, f, ensure_ascii=False)
    pack_rows, total, missing = [], {"places": 0, "chapters": 0, "books": 0}, []
    by_book = {}
    for key, places in sorted(tracked.items()):
        body = text[key]
        changes = []
        for pos, before, after in sorted(set(places)):
            ok = body[pos:pos + 1] == " " and body[pos + 1:pos + 1 + len(after)] == after and body[max(0, pos - len(before)):pos] == before
            if not ok:
                missing.append((key, pos)); continue
            changes.append([pos, " ", "  \n"])
        if not changes: continue
        new = apply(body, changes)
        assert body.split() == new.split()
        by_book.setdefault(key[0], []).append({"position": key[1], "before_md5": md5(body), "after_md5": md5(new), "changes": changes})
        total["places"] += len(changes); total["chapters"] += 1
    asked = sum(len(v) for v in want.values())
    for book, entries in by_book.items():
        r = rows[book]
        finding = {k: r[k] for k in ("id", "title", "author", "language", "source_url", "translator_name") if r.get(k)}
        pack_rows.append(dict(finding, patch=entries, chapters=[]))  # an ordinary patch: "line_ends" only joins lines
        total["books"] += 1
    with gzip.open(out_file, "wt", encoding="utf-8") as f:
        for row in pack_rows:
            f.write(json.dumps(row, ensure_ascii=False) + "\n")
    lost = asked - sum(1 for k, v in want.items() for _ in v if k in tracked)
    print(json.dumps(dict(total, asked=asked, not_found=len(missing), chapters_replaced_later=lost)), len(pack_rows), "rows")
    for m in missing[:20]: print("not found", m, file=sys.stderr)


if __name__ == "__main__":
    main()
