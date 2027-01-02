"""decbatchghazals: fa-saadi-ghazals without the editor's source marks.

Under each ghazal's title the book has the editor's number and his manuscript sigla on a line of its own («۱– ط»,
«۴۶ – ط، ب», «۶۳۸»). These lines go; every other paragraph stays as it is, in the same parts.
Usage: build_decbatchghazals.py OUT.jsonl.gz SHOW.txt"""
import collections, gzip, json, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_batchlostlines import whole  # noqa: E402
from live_now import live  # noqa: E402

RID = "fa-saadi-ghazals"
MARK = re.compile(r"[۰-۹0-9]+\s*[–\-]?\s*([\u0600-\u06FF](\s*[،,]\s*[\u0600-\u06FF])*)?")
WORD = re.compile(r"\w+")


def main():
    out_file, show_file = sys.argv[1:3]
    o = live([RID])[RID]; assert not o["gone"]
    new, cut, show = [], [], []
    for n, c in enumerate(o["chapters"], 1):
        ps = c["body"].split("\n\n"); keep = []
        for j, p in enumerate(ps):
            if MARK.fullmatch(p.strip()):
                assert j and ps[j - 1].startswith("### ") or ps[j - 1] == "بسم الله الرحمن الرحیم", (n, p)  # under a title
                cut.append(p); show.append(f"part {n}: {ps[j - 1][:60]!r} → {p!r}"); continue
            keep.append(p)
        new.append(dict(c, body="\n\n".join(keep)))
    assert [c["title"] for c in new] == [c["title"] for c in o["chapters"]]
    a = collections.Counter(w for c in o["chapters"] for w in WORD.findall(c["body"]))
    b = collections.Counter(w for c in new for w in WORD.findall(c["body"]))
    assert b == a - collections.Counter(w for p in cut for w in WORD.findall(p)), "words"
    for c0, c1 in zip(o["chapters"], new):  # the rest in the same order
        k = [p for p in c0["body"].split("\n\n") if not MARK.fullmatch(p.strip())]
        assert k == c1["body"].split("\n\n")
    row = whole(o, new)
    with gzip.open(out_file, "wt", encoding="utf-8") as fh: fh.write(json.dumps(row, ensure_ascii=False) + "\n")
    open(show_file, "w").write("\n".join(show) + "\n")
    print(RID, "parts", len(new), "marks out", len(cut), "moves_from", row.get("moves_from"),
          [len(c["body"]) for c in new], file=sys.stderr)


if __name__ == "__main__":
    main()
