"""decbatchtabletextd (the coordinator, 2 Jan 2027): the tables of the three Malayalam grammars, read as in
decbatchtabletextc. With its tables, part 1 of each grows past the size a part may have, so the end of part 1, from a
heading or a numbered paragraph on, moves to the start of part 2: as little text as needed, so that each part keeps
about 1,000 characters to spare; where part 2 then grows too long, its end moves on to part 3 in the same way. Every
word stays, in the same order, and the number of parts stays, so each part keeps its address. argv: out.jsonl.gz [show.txt]"""
import gzip, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import build_decbatchtabletextc as T  # noqa: E402
import build_decbatchnotes as B  # noqa: E402
from build_batchlostlines import whole  # noqa: E402
from live_now import live  # noqa: E402

BOOKS = {"ml-dec-ad43a1f3a3": 78, "ml-dec-096d71a14f": 25, "ml-dec-d74f8927e3": 23}
ROOM = 99000
ML = str.maketrans("൦൧൨൩൪൫൬൭൮൯", "0123456789")


def cut_at(p):
    """A place the book itself starts something new: a heading, a section of the book's own numbering (a number over
    20, not an item of an exercise), or a short line of its own that heads what follows."""
    if p.startswith(("### ", "§")): return 2
    m = re.match(r"^([൦-൯0-9]+)(\\?[.]\s|\s+\()", p)  # «116\. …», «96 (1) …»
    if m: return 2 if int(m.group(1).translate(ML)) > 20 else 0
    if re.fullmatch(r"\((i|ii|iii|iv|v|vi|vii|viii|ix|x)\.\)\s*[^\s.]+(\s[^\s.]+)?\.", p): return 2  # «(iii.) വാക്യവിഭജനം.»
    if re.match(r"^[(൦-൯0-9\\\[]", p): return 0  # an item of a list or an exercise, a page number
    return 1 if len(p) <= 45 and not p.rstrip().endswith((",", "،", ";")) else 0


def recut(ch, show, rid):
    ch = [dict(c) for c in ch]
    for i in range(len(ch)):
        ps = ch[i]["body"].split("\n\n")
        if len(ch[i]["body"]) <= ROOM: continue
        assert i + 1 < len(ch), (rid, "the last part is too long", len(ch[i]["body"]))
        fit = [j for j in range(1, len(ps)) if len("\n\n".join(ps[:j])) <= ROOM]
        strong = [j for j in fit if cut_at(ps[j]) == 2]  # the book's own sections first; a short line only if none is near
        k = strong[-1] if strong and len("\n\n".join(ps[:strong[-1]])) >= ROOM - 20000 else max(j for j in fit if cut_at(ps[j]))
        moved = ps[k:]
        show.write(f"===== {rid}: part {i + 1} → part {i + 2}, {len(moved)} paragraphs, "
                   f"{len(chr(10).join(moved)):,} characters move\n")
        for p in ps[max(0, k - 3):k]: show.write(f"   BEFORE  {p[:160]!r}\n")
        show.write("   ---- the cut ----\n")
        for p in ps[k:k + 3]: show.write(f"   AFTER   {p[:160]!r}\n")
        show.write(f"   old start of part {i + 2}: {ch[i + 1]['body'][:160]!r}\n\n")
        ch[i]["body"] = "\n\n".join(ps[:k]); ch[i + 1]["body"] = "\n\n".join(moved) + "\n\n" + ch[i + 1]["body"]
    return ch


def main():
    out_file = sys.argv[1]; show = open(sys.argv[2], "w", encoding="utf-8") if len(sys.argv) > 2 else sys.stdout
    T.LIMIT, T.CHECK = 10 ** 9, False
    L = live(list(BOOKS)); out = []
    for rid, expect in BOOKS.items():
        o = L[rid]; assert not o["gone"] and not o["row"].get("hidden_in_countries"), rid
        T.SEP = ", "
        ch, n = T.book(rid, o, None, expect, show)
        assert ch and n, rid
        added = [w for c0, c1 in zip(o["chapters"], ch) for w in []]  # filled below
        new = recut(ch, show, rid)
        assert len(new) == len(o["chapters"]) and [c["title"] for c in new] == [c["title"] for c in o["chapters"]], rid
        assert all(len(c["body"]) <= ROOM for c in new), (rid, [len(c["body"]) for c in new])
        # the same words in the same order as the tables' build, only the places of the part breaks differ
        a = [w for c in ch for w in B.tok(c["body"])]; b = [w for c in new for w in B.tok(c["body"])]
        assert a == b, rid
        assert "\n\n".join(c["body"] for c in ch) == "\n\n".join(c["body"] for c in new), rid
        tw = [w for w in B.tok("\n\n".join(c["body"] for c in ch))]
        live_w = [w for c in o["chapters"] for w in B.tok(c["body"])]
        from collections import Counter
        assert not (Counter(live_w) - Counter(tw)), rid
        it = iter(tw); assert all(w in it for w in live_w), (rid, "a live word moved")
        out.append(whole(o, new))
        print(rid, n, "tables", [len(c["body"]) for c in o["chapters"]], "→", [len(c["body"]) for c in new], file=sys.stderr)
    with gzip.open(out_file, "wt", encoding="utf-8") as fh:
        for r in out: fh.write(json.dumps(r, ensure_ascii=False) + "\n")
    print(len(out), "rows", file=sys.stderr)


if __name__ == "__main__":
    main()
