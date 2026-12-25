"""Books that end before their source page does (25 Dec 2026, the completeness check after Fet).

Of the 396 books whose source page runs on past the pack's last words, 300 had more text than a
publisher's list or a licence box; each of those tails was read. Almost all are notes, prefaces,
chronologies, colophons, another edition or spelling of the same text, or other people's writing
on the author. Three books lack text of their own, and get it here, from the source page saved on
download day (the same revision the live book names):

- Les Misérables (fr): the last ten chapters, Tome 5 Livres 8 and 9 (the death of Jean Valjean),
  built the same way as the 355 chapters live, then Hugo's letter to Daelli (18 October 1862), the
  source's Notes page, as an appendix: it is the author's own text, printed with the book.
- Rapsodies (Pétrus Borel): the live book is its preface only. The 34 poems follow it, one chapter
  each, named as the book's own table names them; the title pages and the table stay out.
- 花間集 (四部叢刊本): the edition's supplement is live as 補卷上 only; 補卷下 follows it.

Every row is the live pack row with the chapters added after the ones it has; nothing live changes.
The rows go in their own small pack, decendings, loaded right after decreligiousb, so they don't wait
for the repairs (the coordinator, 25 Dec 2026, after a clean comments and likes check of the three pages).
Usage: build_tailfix.py <out.jsonl.gz>
"""
import gzip
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..", "..")
PACKS = os.path.join(ROOT, "content", "classics", "bulk-2026-11")
TOOLS = os.path.join(ROOT, "scripts", "classics", "eu-download", "tools")
WS_INDEX = os.path.expanduser("~/Ghemotoc/dec-raw/rechap/tools/ws-index.json")
sys.path.insert(0, TOOLS)
import build_eu  # noqa: E402
import convert_ws  # noqa: E402
from mdtools import split_long  # noqa: E402

WS = json.load(open(WS_INDEX, encoding="utf-8"))


def row(pack, wid):
    for line in gzip.open(os.path.join(PACKS, f"works-{pack}.jsonl.gz"), "rt", encoding="utf-8"):
        w = json.loads(line)
        if w.get("id") == wid:
            return w
    raise SystemExit(f"{wid} not in {pack}")


def saved(w):
    m = re.search(r"https?://([^/]+)/w/index\.php\?oldid=(\d+)", w["source_url"])
    return json.load(open(WS[f"{m.group(1)}|{m.group(2)}"], encoding="utf-8"))


def built(w, sub):
    made, _ = build_eu.chapters_of({"work_id": "w", "title": w["title"], "html": "", "subpages": [sub], "listed": True},
                                   w["title"], w["language"])
    return made


def add(w, new):
    out = json.loads(json.dumps(w))
    have = {c["body"].strip() for c in w["chapters"]}
    for title, body in new:
        assert body.strip() not in have, title
        for pt, piece in split_long(title, build_eu.safe_text(body), "partie" if w["language"] == "fr" else "部分"):
            out["chapters"].append({"title": pt[:120], "body": piece})
    return out


def miserables():
    w = row("fr", "fr-les-miserables")
    d = saved(w)
    want = [f"Les Misérables/Tome 5/Livre {b}/{n:02d}" for b, k in ((8, 4), (9, 6)) for n in range(1, k + 1)]
    subs = {s["title"]: s for s in d["subpages"]}
    # The page before them is the live book's last chapter, built the same way, word for word.
    assert built(w, subs["Les Misérables/Tome 5/Livre 7/02"])[0][1].strip() == w["chapters"][-1]["body"].strip()
    new = []
    for t in want:
        made = built(w, subs[t])
        assert len(made) == 1, t
        new.append(made[0])
    # The Notes page is Hugo's letter, kept whole (as his "NOTE." after Ruy Blas is).
    items = convert_ws.page_items(subs["Les Misérables/Tome 5/Notes"]["html"], author_notes=True)
    (t, letter), = convert_ws.chapters_from_items(items, "Notes")
    assert letter.startswith("### LETTRE À M. DAELLI") and letter.rstrip().endswith("Victor Hugo."), letter[:80]
    new.append(("Appendice : lettre à M. Daelli", letter))
    return add(w, new)


def rapsodies():
    w = row("newfrb", "fr-rhapsodies")
    assert len(w["chapters"]) == 1 and w["chapters"][0]["title"] == "Rapsodies - Préface"
    d = saved(w)
    sub = [s for s in d["subpages"] if s["title"] == "Rapsodies/Texte entier"][0]
    parts = built(w, sub)  # parts[0] is the title pages and the preface, live already; then the book's three sections
    last = parts[-1][1]
    last, table = last.split("\nFIN\n\nTABLE\n", 1)
    parts[-1] = (parts[-1][0], last)
    names = [re.sub(r"\.$", "", x.strip()) for x in table.split("\n\n") if x.strip() and x.strip() not in ("—", "FIN DE LA TABLE.")]
    assert names[0] == "Préface", names[:2]
    names = names[1:]
    # In the printed book a poem's dedication ("À E. D***, peintre.") and a section's epigraphs stand
    # above the poem's title, so on the page they end the piece before it: they go back to their poem.
    pieces = []
    for _, body in parts[1:]:
        split = re.split(r"(?m)^### .*$", body)
        carry = split[0].strip()
        for piece in split[1:]:
            paras = piece.strip().split("\n\n")
            moved = []
            if len(paras) > 2 and paras[-1].strip() == "—":
                cand = []
                for p in reversed(paras[:-1]):
                    if "\n" in p.strip() or len(p) > 60 or len(cand) == 2:
                        break
                    cand.insert(0, p)
                while cand and not (cand[0].startswith("À ") or cand[0].upper() == cand[0]):
                    cand.pop(0)
                if cand:
                    moved = cand + ["—"]
                    paras = paras[:len(paras) - len(moved)]
            pieces.append(((carry + "\n\n") if carry else "") + "\n\n".join(paras).strip())
            carry = "\n\n".join(moved)
        assert not carry, carry
    assert len(pieces) == len(names) == 34, (len(pieces), len(names))
    new = []
    for name, piece in zip(names, pieces):
        assert len(piece.split()) > 30, name
        new.append((name, piece))
    return add(w, new)


def huajian():
    w = row("decowntext", "zh-dec-744721c78e-2")
    d = saved(w)
    sub = [s for s in d["subpages"] if s["title"].endswith("/補卷下")][0]
    made = built(w, sub)
    assert len(made) == 1
    return add(w, [("補卷下", made[0][1])])


if __name__ == "__main__":
    rows = [miserables(), rapsodies(), huajian()]
    with gzip.open(sys.argv[1], "wt", encoding="utf-8") as f:
        for r in rows:
            f.write(json.dumps(r, ensure_ascii=False) + "\n")
    for r in rows:
        print(r["id"], len(r["chapters"]), "chapters", sum(len(c["body"].split()) for c in r["chapters"]), "words")
        for c in r["chapters"][-3:]:
            print(f"   {len(c['body'].split()):6d}  {c['title']}")
