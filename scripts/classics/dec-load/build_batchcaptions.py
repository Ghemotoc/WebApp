"""Picture captions left in the text, for decbatchrepairs (coordinator, 1 Jan 2027: whole rows only for the free
books). A caption is taken out only where the source prints it inside an [Illustration: ...] block and it repeats
lines of the text, so the reader meets the same lines twice:
- Farm Legends (PG 54003): the capital-letter quotations under the pictures, each printed again from the poem.
  Only those whose words stand in the book a second time go; a caption that is not in the text stays.
- Balzac, Théâtre (PG 77904), chapter 6: the plate with the figure names ("QUINOLA.  LE CAPITAINE.") and the
  repeated line from Quinola's speech.
Plate captions that do not repeat the text (the Amazon plates, Lectures on Landscape, Principles of Geology,
Error's Chains, the Théâtre title plates) stay. Every other word stays in order. Rows go through the move guard.
Usage: python3 -I build_batchcaptions.py <out .jsonl.gz> <before .jsonl.gz (laptop)>"""
import gzip, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from live_now import live  # noqa: E402
from build_batchlostlines import whole, all_words  # noqa: E402

al = lambda s: re.sub(r"\W+", "", re.sub(r"[*_\\]", "", s)).lower()


def drop(body, keep):
    ps = body.split("\n\n")
    return "\n\n".join(p for j, p in enumerate(ps) if keep(j, p.strip(), ps)), [p for j, p in enumerate(ps) if not keep(j, p.strip(), ps)]


def main():
    out_file, before_file = sys.argv[1:3]
    ids = ["en-dec-farm-legends", "fr-dec-theatre"]
    L = live(ids)
    rows, before, report = [], [], []
    for i in ids:
        o = L[i]; ch = o["chapters"]
        assert not o["gone"] and not (o["row"].get("hidden_in_countries") or []), i
        new, gone = [], []
        if i == "en-dec-farm-legends":
            book = al("".join(c["body"] for c in ch))
            cap = lambda q: q.endswith("\\]") and "\\[" not in q and q.startswith('"') and q == q.upper() and book.count(al(q)) >= 2
            for c in ch:
                body, g = drop(c["body"], lambda j, q, ps: not cap(q))
                new.append(dict(c, body=body)); gone += g
            assert len(gone) == 8, len(gone)
        else:
            for k, c in enumerate(ch, 1):
                if k != 6: new.append(dict(c)); continue
                def keep(j, q, ps):
                    if q.startswith("Croyez que je professe") and q.endswith("la potence.\\]"): return False
                    if re.fullmatch(r"QUINOLA\.\s+LE CAPITAINE\.", q) and j + 1 < len(ps) and ps[j + 1].strip().startswith("Croyez que je professe"): return False
                    return True
                body, g = drop(c["body"], keep)
                new.append(dict(c, body=body)); gone += g
            assert len(gone) == 2, len(gone)
        gw = [w for p in gone for w in p.split()]
        ow, nw = all_words(ch), all_words(new)
        assert len(ow) - len(nw) == len([w for w in gw if re.sub(r"[*\\_]", "", w)]), i
        rows.append(whole(o, new)); before.append(dict(o["row"], chapters=ch))
        report.append({"id": i, "paragraphs_out": len(gone), "words_out": len(ow) - len(nw), "moves_from": rows[-1]["moves_from"]})
    with gzip.open(out_file, "wt", encoding="utf-8") as f:
        for r in rows: f.write(json.dumps(r, ensure_ascii=False) + "\n")
    with gzip.open(before_file, "wt", encoding="utf-8") as f:
        for r in before: f.write(json.dumps(r, ensure_ascii=False) + "\n")
    for r in report: print(json.dumps(r))


if __name__ == "__main__":
    main()
