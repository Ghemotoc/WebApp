"""decspeakers: in 40 books the grouping step had turned speakers' names into headings ("### NAME"). A patch row
per book makes them plain lines again (coordinator, 1 Jan 2027). Acts, scenes, play titles and other real
headings stay headings. Each change takes away the four signs "### " and nothing else.
A heading counts as a speaker's name when the same name heads at least twice in the book, it is no real heading
(act, scene, chapter and the like) and not on the book's short keep list; a list of speakers
("VAUTRIN, LAFOURAILLE.") counts when every name in it does, and a name with a note mark ("CORO.[350]") when
the name without the mark does.
Names that head only once were read by hand in the plays; those followed by a speech are listed in a file on
the laptop (chapter number and heading per book) and become plain lines too.
Usage: python3 build_decspeakers.py <live rows .jsonl.gz> <ids file> [<hand list .json>] [--pack <name>]
A book whose text waits for a part of another pack goes in a pack of its own, named with --pack, to load after it."""
import collections, gzip, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
PACK = sys.argv[sys.argv.index("--pack") + 1] if "--pack" in sys.argv else "decspeakers"
if "--pack" in sys.argv: del sys.argv[sys.argv.index("--pack"):sys.argv.index("--pack") + 2]
assert PACK.isalpha(), PACK
OUT = os.path.join(ROOT, "content", "classics", "bulk-2026-11", f"works-{PACK}.jsonl.gz")
sys.path.insert(0, HERE)
from patch_rows import as_stored, md5  # noqa: E402

REAL = re.compile(r"^(?:ACT|ACTE|AKT|ATTO|ACTO|JORNADA|SCENE|SCÈNE|SCENA|ESCENA|SZENE|SCEN|KOHTAUS|TABLEAU|"
                  r"PERSONS|PERSONNAGES|LES PERSONNAGES|PERSONAGGI|PERSONAS|PERSONEN|PERSONER|DRAMATIS|CHARACTERS|"
                  r"PROLOGUE|PRÓLOGO|PROLOG|EPILOGUE|ÉPILOGUE|EPÍLOGO|CHAPTER|CHAPITRE|CAPÍTULO|CAPITULO|CHAP|BOOK|"
                  r"LIVRE|PART|PARTIE|CANTO|PREFACE|PRÉFACE|INTRODUCTION|CONTENTS|INHOUD|NOTE|NOTES|APPENDIX|"
                  r"FOOTNOTES?|FIN|THE END|END|TABLE|DIALOGUE|DEDICATORIA|LINES|[IVXLC]+\.?$|[IVXLC]+ |\d|\S+ TABLEAU\b)", re.I)
HEAD = re.compile(r"(?m)^### ([^\n]{1,80})$")
KEEP = {"es-dec-fausto-primera-parte": {"DE NOCHE"}}
# the size split made a heading of a speaker's name with "(parte 1)" after it; the name alone goes back
FIX = {"es-dec-obras-dramaticas-de-euripides-1-de-3": {"MEDEA (parte 1)": "MEDEA"},
       "es-dec-obras-dramaticas-de-euripides-2-de-3": {"LOS DIOSCUROS (parte 1)": "LOS DIOSCUROS"},
       "es-dec-obras-dramaticas-de-euripides-3-de-3": {"LA MUSA (parte 1)": "LA MUSA"}}


def key(h):
    return re.sub(r"\[\d+\]", "", h).strip().upper()


def capital(h):
    return not re.search(r"[a-zß-ÿ]", h) and re.search(r"[A-ZÀ-ÞĀ-Ž]", h)


def speakers(row):
    count = collections.Counter(key(h) for c in row["chapters"] for h in HEAD.findall(c["body"]) if capital(h))
    keep = KEEP.get(row["id"], set())
    return {k for k, n in count.items() if n >= 2 and k and not REAL.match(k) and k not in keep}


def is_speaker(h, names):
    if not capital(h) or REAL.match(h.strip("*_ ")): return False
    k = key(h)
    if k in names: return True
    parts = [key(p).rstrip(".") + "." if k.endswith(".") else key(p) for p in re.split(r",| ET | Y | E | UND | EN | OCH ", k) if p.strip()]
    return len(parts) > 1 and all(p in names for p in parts)


def apply(body, changes):
    for position, old, new in sorted(changes, key=lambda c: c[0], reverse=True):
        assert body[position:position + len(old)] == old, (position, old)
        body = body[:position] + new + body[position + len(old):]
    return body


def main():
    ids = [l.split()[0] for l in open(sys.argv[2]) if l.strip()]
    live = {json.loads(l)["id"]: json.loads(l) for l in gzip.open(sys.argv[1], "rt", encoding="utf-8")}
    extra = json.load(open(sys.argv[3], encoding="utf-8")) if len(sys.argv) > 3 else {}
    rows, total = [], 0
    for i in ids:
        row = live[i]; lang = row.get("language"); names = speakers(row)
        hand = {(n, h) for n, h in extra.get(i, [])}; used = set()
        entries, plain, kept = [], 0, collections.Counter()
        for k, c in enumerate(row["chapters"]):
            body = as_stored(c["body"], lang); changes = []
            for m in HEAD.finditer(body):
                if m.group(1) in FIX.get(i, {}):
                    changes.append([m.start(), "### " + m.group(1), FIX[i][m.group(1)]]); used.add(m.group(1)); continue
                if is_speaker(m.group(1), names): changes.append([m.start(), "### ", ""])
                elif (k + 1, m.group(1)) in hand: changes.append([m.start(), "### ", ""]); used.add((k + 1, m.group(1)))
                else: kept[m.group(1)] += 1
            if not changes: continue
            new = apply(body, changes)
            assert len(body) - len(new) == sum(len(c[1]) - len(c[2]) for c in changes) and as_stored(new, lang) == new
            entries.append({"position": k + 1, "before_md5": md5(body), "after_md5": md5(new), "changes": changes})
            plain += len(changes)
        assert used == hand | set(FIX.get(i, {})), (i, hand | set(FIX.get(i, {})) - used)
        finding = {f: row[f] for f in ("id", "title", "author", "language", "source_url", "translator_name") if row.get(f)}
        rows.append(dict(finding, patch=entries, chapters=[]))
        total += plain
        print(f"{i}\t{plain} made plain in {len(entries)} chapters\theadings kept: {sum(kept.values())}")
    with gzip.open(OUT, "wt", encoding="utf-8") as f:
        for r in rows: f.write(json.dumps(r, ensure_ascii=False) + "\n")
    print(total, "headings made plain in", len(rows), "books")


if __name__ == "__main__":
    main()
