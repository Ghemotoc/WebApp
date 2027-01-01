"""decbatchwikicode: left-over wiki code in eight places of six books, each written as the source page means to
show it (a patch, one book in each part; no text in the pack).
- zh-dec-selected-works-27: the variant note in small type, "一無「觀」字。", stands inline like the book's other
  variant notes ("一作「析」。"); the other edition of the page (四部叢刊本) has no 觀 there.
- zh-dec-selected-works-75: "{{yw}" is a template name with nothing to show; the other edition has nothing there.
- tr-fr-henry-vi-troisieme-partie: a stage direction, in italics like the book's other stage directions.
- tr-en-the-poem-of-hareth: "{{nop{{" only starts a new paragraph.
- es-dec-granada-poema-oriental: small capitals of a name; the name stays.
- fr-dec-les-formes-elementaires-de-la-vie-religieuse: a title in italics closed with its star, a stray "}}"
  after a page number, a name in small capitals.
Usage: python3 -I build_decbatchwikicode.py <out .jsonl.gz> <before-after .txt>"""
import gzip, json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from live_now import live  # noqa: E402
from patch_rows import as_stored, patch_row  # noqa: E402

FIXES = {  # id: [(old, new)]; each old stands exactly once in the book
    "zh-dec-selected-works-27": [("觀{{\\*|一無「觀」字。}其", "觀一無「觀」字。其")],
    "zh-dec-selected-works-75": [("行必遵道。){{yw}口無擇言", "行必遵道。)口無擇言")],
    "tr-fr-henry-vi-troisieme-partie": [("{{HhakD|Fanfare d’alarme et retraite. Entrent Édouard, George, Richard, Montague, Warwick et des soldats.}",
                                         "*Fanfare d’alarme et retraite. Entrent Édouard, George, Richard, Montague, Warwick et des soldats.*")],
    "tr-en-the-poem-of-hareth": [("irritated even to fury. {{nop{{ This poem", "irritated even to fury.\n\nThis poem")],
    "es-dec-granada-poema-oriental": [("De {{may|Aly-Macer} el nombre", "De Aly-Macer el nombre")],
    "fr-dec-les-formes-elementaires-de-la-vie-religieuse": [("(Taplin in *Curr}}, II,", "(Taplin in *Curr*, II,"),
                                                           ("*Ibid.*, p. 138, 144.}}", "*Ibid.*, p. 138, 144."),
                                                           ("\\[20\\] {sc|Meyer}}, *Manners", "\\[20\\] Meyer, *Manners")],
}


def main(out, report):
    L = live(list(FIXES)); rows = []; rep = open(report, "w", encoding="utf-8")
    for i, fixes in FIXES.items():
        o = L[i]; assert not o["gone"], i
        row = dict(o["row"], chapters=o["chapters"]); lang = row.get("language")
        bodies = {}
        for old, new in fixes:
            where = [n for n, c in enumerate(o["chapters"]) if old in c["body"]]
            assert len(where) == 1 and o["chapters"][where[0]]["body"].count(old) == 1, (i, old, where)
            pos = where[0] + 1
            body = bodies.get(pos, as_stored(o["chapters"][pos - 1]["body"], lang))
            k = body.index(old)
            bodies[pos] = body.replace(old, new)
            rep.write(f"===== {i} | chapter {pos}\nBEFORE: {body[max(0, k - 60):k + len(old) + 60]!r}\n"
                      f"AFTER:  {bodies[pos][max(0, k - 60):k + len(new) + 60]!r}\n\n")
        patch = patch_row(row, bodies)
        for e in patch["patch"]:
            for ch in e["changes"]: assert len(ch[1]) <= 30 and len(ch[2]) <= 30, (i, ch)
        print(i, [(e["position"], e["changes"]) for e in patch["patch"]])
        rows.append(patch)
    with gzip.open(out, "wt", encoding="utf-8") as fh:
        for r in rows: fh.write(json.dumps(r, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main(*sys.argv[1:3])
