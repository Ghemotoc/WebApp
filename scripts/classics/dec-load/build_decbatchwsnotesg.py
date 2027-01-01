"""decbatchwsnotesg (the coordinator, 2 Jan 2027): the notes of L'Isthme de Panama (Michel Chevalier, Revue des Deux
Mondes 1844, tome 5). The page holds the notes only on its 70 scan pages, so the scan pages (in the order of the
page's page numbers) are the source. With its notes, part 1 would pass 100,000 signs, so it is cut in two where the
article turns from its preliminary remarks to the canals themselves ("Après ces réflexions préliminaires, entrons
plus avant dans le sujet."); the titles become parties 1, 2 and 3. No word moves; each part's notes stand at the end
of their paragraphs, numbered from 1 in each part. argv: out.jsonl.gz"""
import glob, gzip, json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import build_decbatchwsnotes as N  # noqa: E402
import notes_checks  # noqa: E402
from build_batchlostlines import whole  # noqa: E402
from live_now import live  # noqa: E402

RID = "fr-dec-michel-chevalier-selected-works-1914e8b2"
WORK = os.path.expanduser("~/Ghemotoc/dec-raw")
CUT = "Après ces réflexions préliminaires, entrons plus avant dans le sujet."
TITLES = ["L’Isthme de Panama (partie 1)", "L’Isthme de Panama (partie 2)"]


def pages():
    order = json.load(open(os.path.join(WORK, "wsnotes", "chevalier-pages.json"), encoding="utf-8"))
    got = {}
    for f in glob.glob(os.path.join(WORK, "refetch", "chevalier", "*.json")):
        d = json.load(open(f, encoding="utf-8")); got[d["title"]] = d["html"]
    assert len(order) == 70 and set(order) == set(got), "a scan page is missing"
    return [got[t] for t in order]


def main():
    out_file = sys.argv[1]; o = live([RID])[RID]; assert not o["gone"]
    ch = o["chapters"]; assert [c["title"] for c in ch] == TITLES, [c["title"] for c in ch]
    b = ch[0]["body"]; k = b.find("\n\n" + CUT); assert k > 0 and b.count(CUT) == 1
    split = [dict(ch[0], body=b[:k]), dict(ch[0], title=TITLES[1], body=b[k + 2:]),
             dict(ch[1], title="L’Isthme de Panama (partie 3)")]
    assert "\n\n".join(c["body"] for c in split[:2]) == b
    o2 = dict(o, chapters=split)
    P = pages()
    new, keep, unplaced, added, total = N.build(o2, P, {"keep": "all"})
    assert total == 63 and len(keep) == 63 and not unplaced, (total, len(keep), unplaced)
    N.check(o2, new, added)
    notes_checks.stop(RID, o2["chapters"], new, notes_checks.ws_source(P))
    with gzip.open(out_file, "wt", encoding="utf-8") as fh:
        fh.write(json.dumps(whole(o, new), ensure_ascii=False) + "\n")
    print(RID, "63 notes;", [(c["title"], len(c["body"])) for c in new])
    print("last before the cut:", split[0]["body"].rsplit("\n\n", 1)[-1][-160:])
    print("first after the cut:", split[1]["body"][:160])


if __name__ == "__main__":
    main()
