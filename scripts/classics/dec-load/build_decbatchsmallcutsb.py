"""decbatchsmallcutsb (the coordinator, 2 Jan 2027): lines of the Wikisource page that are not book text.
- The back-link lines "<قصائد امرؤ القيس" (three poems of Imru' al-Qais) and "<صحيح مسلم" (Sahih Muslim, at the
  head of 22 chapters): a link back to the work's index page, opened by "<".
- A lone "<" in four books (ca, pl, it, gu): on each page it is a stray "&lt;" in the page markup, just before a
  div, a line break or a page number, and no sentence of the book starts there. In the gu book it opens a verse
  paragraph, so only the "<" and its line break go.
- Ellen Olestjerne (de): the list of the characters at the start ("Die folgende Tabelle …" down to the last row,
  "Bel-Ami … 688") is Wikisource's: it stands in the section "Personen" of the page's own introduction, which
  calls the author "FR", and gives page numbers of the collected works; the novel starts at "Erster Teil".
Each cut is checked: only the paragraphs named go, every other paragraph stays sign for sign and in its order,
and no chapter becomes empty. Usage: python3 -I build_decbatchsmallcutsb.py <out .jsonl.gz> <before-after .txt>"""
import gzip, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from live_now import live  # noqa: E402
from build_batchlostlines import whole  # noqa: E402

BACK = {  # id: the back-link paragraphs that go, as a pattern, and how many
    "ar-ala-im-sabahan-good-morning-ruined-abode": (r"\\<قصائد امرؤ القيس", 1),
    "ar-qifa-nabki-min-dhikra-habibin-wa-irfani": (r"\\<قصائد امرؤ القيس", 1),
    "ar-o-neighbour-the-grave-is-near": (r"\\<قصائد امرؤ القيس", 1),
    "ar-dec-sahih-muslim": (r"\\< ?صحيح مسلم( ديماالوداد الرياضي)?", 22),
    "ca-the-piper-of-the-llobregat": (r"\\<", 1),
    "pl-fables-and-little-tales": (r"\\<", 1),
    "it-dec-favole-fedro": (r"\\<", 1),
}
GU = "gu-dec-94f42a1c44"; GU_LEAD = "\\<  \n"; GU_NEXT = "**અં-**લોક કહે લંકપતિ"
DE = "de-ellen-olestjerne"; DE_FIRST = "Die folgende Tabelle führt die Romanfiguren"; DE_LAST = "688"; DE_KEEP = "**Erster Teil**"


def main(out, report):
    L = live(list(BACK) + [GU, DE]); rows = []; rep = open(report, "w", encoding="utf-8")
    for i in list(BACK) + [GU, DE]:
        o = L[i]; assert not o["gone"], i
        ch = [dict(c) for c in o["chapters"]]; gone = []
        for ci, c in enumerate(ch):
            ps = c["body"].split("\n\n")
            if i in BACK:
                keep = [p for p in ps if not re.fullmatch(BACK[i][0], p)]
                gone += [(ci, p) for p in ps if re.fullmatch(BACK[i][0], p)]
            elif i == GU:
                keep = []
                for p in ps:
                    if p.startswith(GU_LEAD):
                        assert p[len(GU_LEAD):].startswith(GU_NEXT), p[:40]
                        gone.append((ci, GU_LEAD)); p = p[len(GU_LEAD):]
                    keep.append(p)
            else:
                keep = ps
                if ci == 0:
                    a = ps.index(next(p for p in ps if p.startswith(DE_FIRST))); z = ps.index(DE_KEEP)
                    assert a == 0 and ps[z - 1] == DE_LAST and ps[z - 2].startswith("Bekannter aus"), ps[z - 3:z + 1]
                    gone += [(ci, p) for p in ps[:z]]; keep = ps[z:]
            assert keep and "".join(keep).strip(), (i, ci)
            new = "\n\n".join(keep)
            if new != c["body"]:
                rep.write(f"===== {i} | {o['row']['title']} | chapter {ci + 1} {c['title'][:40]!r}\n")
                k = next(n for n in range(len(new) + 1) if n == len(new) or new[n] != c["body"][n])
                rep.write(f"BEFORE: {c['body'][max(0, k - 120):k + 200]!r}\nAFTER:  {new[max(0, k - 120):k + 120]!r}\n\n")
            ch[ci]["body"] = new
        n = BACK[i][1] if i in BACK else (1 if i == GU else None)
        assert n is None or len(gone) == n, (i, len(gone))
        # only what is named goes: the live text, with the cut paragraphs taken away, is the new text
        rows.append(whole(o, ch))
        print(f"{i}: {len(gone)} cuts, {sum(len(p) for _, p in gone)} signs")
    with gzip.open(out, "wt", encoding="utf-8") as fh:
        for r in rows: fh.write(json.dumps(r, ensure_ascii=False) + "\n")
    print(len(rows), "rows")


if __name__ == "__main__":
    main(*sys.argv[1:3])
