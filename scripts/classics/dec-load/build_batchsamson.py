"""The Story of Samson (he, Luzzatto), for decbatchrepairs (coordinator, 1 Jan 2027): built whole again from the
Wikisource pages of the revision the row names. The live row carries the site's navigation box at the top of every
part, one act page that repeats seven parts, and the "all" page cut into thirteen pieces at speaker headings.
- The text comes from the page "מעשה שמשון/הכל", which puts the 29 part pages one after the other. It is read
  once; the part pages serve only to check it: each part's words on the "all" page must equal that part page's
  words, and every word of the part pages must stand in the new text exactly once, in order.
- Three chapters, one for each act (ראש א, ראש ב, ראש ג), as the source divides the play. The parts follow each
  other inside the act.
- The navigation box, the "from:" line and the edit links are left out; they are the site's, not the book's.
- Speakers stay plain lines, as the source prints them (in brackets, or as a line on its own).
- The printed-page marks the transcriber put in (<עמוד ו>) go (coordinator, 1 Jan 2027): they are page numbers,
  not Luzzatto's text. Each stands between words; a line that holds only a mark goes with it. The editor's
  emendation marks (<=מה'>) stay. Every other line is a paragraph, as now.
- An opening chapter holds Luzzatto's cast list from the main page ("ואלה שמות המדברים:"), in the source's words
  and order. The title, "by" and editor and publisher lines are left out. The description of the figures that
  follows it is left out too: the source does not say whether it is his or the 1927 editor's.
The row goes through the move guard (moves_from 1).
Usage: python3 -I build_batchsamson.py <source .json> <out .jsonl.gz> <before .jsonl.gz (laptop)> <counts .tsv>"""
import gzip, html as H, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from live_now import live  # noqa: E402
from build_batchlostlines import whole  # noqa: E402

ID = "he-the-story-of-samson"
BOOK = "מעשה שמשון"
LETTERS = "א ב ג ד ה ו ז ח ט י יא יב יג יד טו".split()
ACTS = {"א": 15, "ב": 7, "ג": 7}


def blocks(h):
    h = re.sub(r'<div style="float: left; position: relative;.*?</div>', "", h, flags=re.S)
    h = re.sub(r"<table.*?</table>", "", h, flags=re.S)
    h = re.sub(r"<(style|script)\b.*?</\1>", "", h, flags=re.S)
    h = re.sub(r'<span class="mw-editsection.*?</span></span>', "", h, flags=re.S)
    h = re.sub(r"<br\s*/?>", "\n", h)
    h = re.sub(r"</(p|div|h\d|dd|dt|li|tr|center)>", "\n\n", h)
    h = re.sub(r"<[^>]+>", "", h)
    t = H.unescape(h).replace("\xa0", " ")
    out = []
    for b in re.split(r"\n\s*\n", t):
        lines = [re.sub(r"[ \t]+", " ", l).strip() for l in b.split("\n")]
        lines = [l for l in lines if l]
        if lines: out.append("\n".join(lines))
    return out


MARK = re.compile(r"<עמוד [\u05d0-\u05ea\"'״׳]{1,5}>")


def unmark(paras):
    """Take out the page marks; returns the paragraphs and the number of marks taken out."""
    out, n = [], 0
    for p in paras:
        for m in MARK.finditer(p):
            a, b = p[m.start() - 1:m.start()], p[m.end():m.end() + 1]
            assert a in ("", " ", "\n") and b in ("", " ", "\n"), ("mark inside a word", p)
        n += len(MARK.findall(p))
        q = "\n".join(re.sub(r" {2,}", " ", MARK.sub("", l)).strip() for l in p.split("\n"))
        q = "\n".join(l for l in q.split("\n") if l)
        if q: out.append(q)
    return out, n


def cast(main_html):
    bl = blocks(main_html)
    k = bl.index("ואלה שמות המדברים:")
    names = []
    for b in bl[k + 1:]:
        if b.startswith("והנה אציבה"): break
        assert "\n" not in b and len(b.split()) <= 4, b
        names.append(b)
    assert len(names) == 15, names
    return names


def esc(s):
    return re.sub(r"([\\\[\]<>*_`])", r"\\\1", s)


def plain(s):
    return re.sub(r"(?m)^#+ ", "", re.sub(r"\\(.)", r"\1", s).replace("**", ""))


def main():
    src, out_file, before_file, counts_file = sys.argv[1:5]
    d = json.load(open(src, encoding="utf-8"))
    assert d["revid"] == 1103216 and not d["capped"]
    S = {x["title"]: x["html"] for x in d["subpages"]}
    allh = S[f"{BOOK}/הכל"]
    cuts = [(m.start(), m.group(1)) for m in re.finditer(r'<div style="float: left; position: relative;[^>]*>\s*<p>מתוך: <a [^>]*title="([^"]+)"', allh)]
    want = [f"{BOOK}/ראש {a} חלק {LETTERS[k]}" for a, n in ACTS.items() for k in range(n)]
    assert [t for _, t in cuts] == want, "the all page does not hold the 29 parts in order"
    assert not blocks(allh[:cuts[0][0]]), "text before the first part"
    parts = {}
    for k, (s, t) in enumerate(cuts):
        e = cuts[k + 1][0] if k + 1 < len(cuts) else len(allh)
        parts[t] = blocks(allh[s:e])
        assert " ".join(parts[t]).split() == " ".join(blocks(S[t])).split(), t
    names = cast(d["html"])
    new = [{"number": 1, "title": "ואלה שמות המדברים", "body": "\n\n".join(esc(x) for x in names)}]
    marks = 0
    for a, n in ACTS.items():
        paras, m = unmark([p for k in range(n) for p in parts[f"{BOOK}/ראש {a} חלק {LETTERS[k]}"]])
        marks += m
        new.append({"number": len(new) + 1, "title": f"ראש {a}", "body": "\n\n".join(esc(p).replace("\n", "  \n") for p in paras)})
    src_words = [w for t in want for w in " ".join(blocks(S[t])).split()]
    kept = " ".join(MARK.sub(" ", " ".join(src_words)).split()).split()
    assert len(src_words) - len(kept) == 2 * marks
    assert plain(" ".join(c["body"] for c in new[1:])).split() == kept, "words differ from the part pages"
    o = live([ID])[ID]
    ch = o["chapters"]
    # word counts per part, old against new: the old part chapter without the navigation box
    nav = re.compile(r"^(מתוך: .*|\*\*מעשה שמשון\*\*|\*\*ראש [אבג]\*\*|חלק: .*)$")
    rows = []
    for t in want:
        a, p = re.match(rf"{BOOK}/ראש (\S+) חלק (\S+)", t).groups()
        old = [c for c in ch if c["title"] == f"ראש {a} חלק {p}"]
        ow = [w for c in old for l in c["body"].split("\n\n") if not nav.match(l.strip()) for w in plain(l).split()]
        pw, pm = unmark(parts[t])
        rows.append((f"ראש {a} חלק {p}", len(old), len(ow), len(" ".join(parts[t]).split()), pm, len(" ".join(pw).split())))
    with open(counts_file, "w", encoding="utf-8") as f:
        f.write("part\told_chapters\told_words\tsource_words\tpage_marks_out\tnew_words\n")
        for r in rows: f.write("\t".join(map(str, r)) + "\n")
        f.write(f"cast list\t0\t0\t{len(names) and len(' '.join(names).split())}\t0\t{len(' '.join(names).split())}\n")
        nw = sum(len(plain(c["title"] + " " + c["body"]).split()) for c in new)
        f.write(f"all\t{len(ch)}\t{sum(len(plain(c['body']).split()) for c in ch)}\t{len(src_words)}\t{marks}\t{nw}\n")
    row = whole(o, new)
    with gzip.open(out_file, "wt", encoding="utf-8") as f: f.write(json.dumps(row, ensure_ascii=False) + "\n")
    with gzip.open(before_file, "wt", encoding="utf-8") as f: f.write(json.dumps(dict(o["row"], chapters=ch), ensure_ascii=False) + "\n")
    print(json.dumps({"id": ID, "chapters": [[c["title"], len(plain(c["body"]).split())] for c in new], "old_chapters": len(ch), "page_marks_out": marks, "moves_from": row["moves_from"]}, ensure_ascii=False))


if __name__ == "__main__":
    main()
