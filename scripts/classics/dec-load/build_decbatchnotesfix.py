"""decbatchnotesfix (the coordinator, 1 Jan 2027): the notes of two books, each under its own mark.
- The Nicomachean Ethics (catalogue file 8438), tr. Chase: the file numbers its notes again in each Book and
  gives them Book by Book under NOTES at its end. A mark's note is the note of that number under the same Book.
  The live marks, read in order, start again at 1 where a Book starts; the Books found so must hold exactly the
  file's marks, Book by Book (Book IV has none). The notes of a chapter go at its end, in reading order, in the
  layout "\\[7\\] text"; a note of more than one paragraph keeps its paragraphs as lines.
- Românii supt Mihai-Voievod Viteazul: Libertatea națională (Wikisource): the page has a notes list after each part,
  and their numbers start again, so a mark's note is the note of its number in the first list after the mark.
- Fiske, A Century of Science, and Dewey, The Influence of Darwin: one note each whose mark the source puts on an
  essay's title; it goes under that chapter's title (see title_note).
The books then pass the two notes checks (notes_checks). argv: out.jsonl.gz [--show id]"""
import gzip, json, os, re, sys
from collections import Counter
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import build_decbatchnotes as B  # noqa: E402
import build_decbatchwsnotes as N  # noqa: E402
import notes_checks  # noqa: E402
import pg_text  # noqa: E402
from build_batchlostlines import whole  # noqa: E402
from live_now import live  # noqa: E402

ETHICS, ENUM = "en-dec-the-nicomachean-ethics-of-aristotle", 8438
LIB = "ro-dec-romanii-supt-mihai-voievod-viteazul-libertatea-nationala"
MARK = re.compile(r"\\\[(\d+)\\\]")


def table(p):
    """A table in a note (I 12, the list of opposites): each row on a line of its own, its cells with " … " between
    them; the bars between the columns go, as only lines of the table. Other paragraphs: None."""
    lines = [l for l in p.split("\n") if l.strip()]
    rows = [l for l in lines if re.search(r"\S {3,}\S", l.strip())]
    if len(rows) < 2: return None
    out = []
    for l in lines:
        cells = [c for c in re.split(r"\s{2,}\|?\s*|\s*\|\s*", l.strip()) if c]
        out.append(" … ".join(cells))
    return "\n".join(out)


def ethics_file():
    src = pg_text.strip_catalogue(open(os.path.join(B.WORK, "raw", "pg", f"{ENUM}.txt"), encoding="utf-8",
                                       errors="replace").read().replace("\r", ""))
    notes_at = src.index("\nNOTES\n")
    heads = [(m.start(), m.group(1)) for m in re.finditer(r"(?m)^BOOK ([IVX]+)\s*$", src)]
    text_heads = [h for h in heads if h[0] < notes_at]; note_heads = [h for h in heads if h[0] > notes_at]
    marks, notes = {}, {}
    for i, (a, b) in enumerate(text_heads):
        e = text_heads[i + 1][0] if i + 1 < len(text_heads) else notes_at
        ms = re.findall(r"\[(\d+)\]", src[a:e])
        if ms: marks[b] = ms
    for i, (a, b) in enumerate(note_heads):
        e = note_heads[i + 1][0] if i + 1 < len(note_heads) else len(src)
        part = src[a:e]; starts = list(re.finditer(r"(?m)(?<=\n\n)\[(\d+)\] ", part)); notes[b] = {}
        for j, m in enumerate(starts):
            body = part[m.end():starts[j + 1].start() if j + 1 < len(starts) else len(part)].strip("\n")
            paras = [table(p) or B.joined(l.strip() for l in p.split("\n") if l.strip()) for p in re.split(r"\n\s*\n", body)]
            assert m.group(1) not in notes[b], (b, m.group(1))
            notes[b][m.group(1)] = "  \n".join("  \n".join(pg_text.italics(x) for x in p.split("\n")) for p in paras if p)
    return marks, notes


def ethics(L):
    o = L[ETHICS]; ch = [dict(c) for c in o["chapters"]]
    fmarks, fnotes = ethics_file()
    seq = [(ci, m.group(1), m.start()) for ci, c in enumerate(ch) for m in MARK.finditer(c["body"])]
    books, cur, last = list(fmarks), -1, 10 ** 9
    got = {}
    for ci, n, at in seq:
        if int(n) < last and (cur < 0 or int(n) == 1): cur += 1
        last = int(n); got.setdefault(books[cur], []).append((ci, n))
    assert {b: [n for _, n in v] for b, v in got.items()} == fmarks, "the live marks don't follow the file Book by Book"
    plan, added, missing = [], [], []
    for ci, c in enumerate(ch):
        block = []
        for b, v in got.items():
            for cj, n in v:
                if cj != ci: continue
                if n not in fnotes.get(b, {}): missing.append((b, n)); continue
                block.append(f"\\[{n}\\] {fnotes[b][n]}")
        if block:
            c["body"] = c["body"].rstrip("\n") + "\n\n" + "\n\n".join(block)
            added += [w for p in block for w in B.tok(p)]; plan.append((ci, [(b, n) for b, v in got.items() for cj, n in v if cj == ci]))
    B.check(o, ch, added)
    notes_checks.stop(ETHICS, o["chapters"], ch, notes_checks.pg_source([ENUM]))
    return o, ch, plan, missing, got, fnotes


def split_lists(pages):
    """Each page cut after each of its notes lists, so that a mark finds the list that follows it."""
    out = []
    for h in pages:
        last = 0
        for m in re.finditer(r'(?s)<ol class="references">.*?</ol>(\s*</div>)?', h):
            out.append(h[last:m.end()]); last = m.end()
        out.append(h[last:])
    return [p for p in out if p.strip()]


def libertatea(L):
    o = L[LIB]
    d = json.load(open(N.cached(o["row"]["source_url"]), encoding="utf-8")); pages = split_lists(N.sub_html(d))
    new, keep, unplaced, added, total = N.build(o, pages, {"keep": "all"})
    N.check(o, new, added)
    notes_checks.stop(LIB, o["chapters"], new, notes_checks.ws_source(pages))
    return o, new, pages, keep, unplaced, total


FISKE, DEWEY = "en-dec-a-century-of-science-and-other-essays", "en-dec-the-influence-of-darwin-on-philosophy-and-other-essays-in-co"
TITLE_NOTES = {  # (chapter with the wrong mark, the words before it, mark, chapter whose title the source marks)
    FISKE: (1, "with reference to the evolution of man", "16", 5),
    DEWEY: (11, "between transcendental epistemology and an experimental theory of knowledge", "7", 8),
}


def title_note(L, rid):
    """A note whose mark the source puts on an essay's title: the mark that decnotes set after the same words in the
    text goes out, and the note goes under the title of its own chapter, opened with "\\* "."""
    o = L[rid]; ch = [dict(c) for c in o["chapters"]]
    cf, words, n, ct = TITLE_NOTES[rid]; mark = f"\\[{n}\\]"
    body = ch[cf - 1]["body"]; assert body.count(words + mark) == 1, rid
    paras = body.split("\n\n"); notes = [p for p in paras if p.startswith(mark + " ")]; assert len(notes) == 1, rid
    note = notes[0][len(mark) + 1:]
    paras.remove(notes[0]); body = "\n\n".join(paras).replace(words + mark, words)
    assert mark not in body, rid
    ch[cf - 1]["body"] = body
    ch[ct - 1]["body"] = "\\* " + note + "\n\n" + ch[ct - 1]["body"]
    a = Counter(w for c in o["chapters"] for w in B.tok(c["title"]) + B.tok(c["body"]))
    b = Counter(w for c in ch for w in B.tok(c["title"]) + B.tok(c["body"]))
    assert a - b == Counter({n: 2}) and not (b - a), (rid, a - b, b - a)
    notes_checks.stop(rid, [{"body": ""} for _ in ch], ch, notes_checks.pg_source([{FISKE: 40590, DEWEY: 51525}[rid]]), notes_checks.STRICT)
    return o, ch, note


def main():
    out_file = sys.argv[1]; L = live([ETHICS, LIB, FISKE, DEWEY]); rows = []
    o, new, plan, missing, got, fnotes = ethics(L)
    print(f"{ETHICS}: {sum(len(v) for v in got.values())} marks in Books {', '.join(got)}; "
          f"{sum(len(p) for _, p in plan) - len(missing)} notes placed in {len(plan)} chapters; marks with no note: {missing}")
    rows.append(whole(o, new))
    o, new, pages, keep, unplaced, total = libertatea(L)
    print(f"{LIB}: {total} marks, {len(keep)} notes, {len(keep) - len(unplaced)} placed, unplaced {unplaced}")
    rows.append(whole(o, new))
    for rid in (FISKE, DEWEY):
        o, new, note = title_note(L, rid)
        print(f"{rid}: mark moved to the title of chapter {TITLE_NOTES[rid][3]}: {note[:60]}")
        rows.append(whole(o, new))
    with gzip.open(out_file, "wt", encoding="utf-8") as fh:
        for r in rows: fh.write(json.dumps(r, ensure_ascii=False) + "\n")
    print(len(rows), "rows")


if __name__ == "__main__":
    main()
