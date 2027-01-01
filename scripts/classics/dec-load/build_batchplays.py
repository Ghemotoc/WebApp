"""Whole rows for plays whose scene headings lost the line naming who is on stage (decbatchrepairs).
argv: source_dir out.jsonl.gz before.jsonl.gz. Built from the live state (live_now). The cast line comes from
the book's own source file, read in order scene by scene; nothing else in the text changes."""
import gzip, json, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from live_now import live  # noqa: E402
from build_batchlostlines import whole, all_words  # noqa: E402

BOOKS = {"fr-dec-mithridate": "27625.txt"}
SCENE = re.compile(r"^SCÈNE [A-ZÈ]+$")


def source_scenes(path):
    t = open(path, encoding="utf-8-sig").read()
    t = t[t.index("ACTE PREMIER"):re.search(r"\*\*\* ?END OF", t).start()]
    ps = [p.strip() for p in re.split(r"\n\s*\n", t) if p.strip()]
    return [(ps[j], ps[j + 1]) for j in range(len(ps) - 1) if SCENE.match(ps[j])]


def main():
    src, out_file, before_file = sys.argv[1:4]
    L = live(list(BOOKS))
    rows, before = [], []
    for i, f in BOOKS.items():
        o = L[i]; ch = o["chapters"]
        assert not o["gone"] and not (o["row"].get("hidden_in_countries") or []), i
        want = source_scenes(os.path.join(src, f))
        k = 0; new = []; added = 0; words = 0
        for c in ch:
            ps = c["body"].split("\n\n"); outp = []
            for j, p in enumerate(ps):
                outp.append(p)
                if SCENE.match(p.strip()):
                    head, cast = want[k]; k += 1
                    cast = " ".join(cast.split())  # a prose line, as the pack keeps prose
                    assert p.strip() == head, (i, p, head)
                    nxt = ps[j + 1].strip() if j + 1 < len(ps) else ""
                    if nxt != cast:
                        assert re.match(r"[A-ZÀ-Ý]{3,}[A-ZÀ-Ý ,]*(,|$)", cast) and len(cast) < 120, cast
                        outp.append(cast); added += 1; words += len(cast.split())
            new.append(dict(c, body="\n\n".join(outp)))
        assert k == len(want), (i, k, len(want))
        assert len(all_words(new)) - len(all_words(ch)) == words, i
        rows.append(whole(o, new)); before.append(dict(o["row"], chapters=ch))
        print(json.dumps({"id": i, "scenes": k, "cast_lines_added": added, "words_added": words,
                          "chapters": len(new), "moves_from": rows[-1]["moves_from"]}))
    with gzip.open(out_file, "wt", encoding="utf-8") as fh:
        for r in rows: fh.write(json.dumps(r, ensure_ascii=False) + "\n")
    with gzip.open(before_file, "wt", encoding="utf-8") as fh:
        for r in before: fh.write(json.dumps(r, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
