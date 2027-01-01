"""decbatchretana: Vida y escritos del Dr. José Rizal (Retana), the text our converter lost and its notes.

The converter dropped every table of the Wikisource page, so the play Junto al Pásig lost its speeches and the book
lost its lists (subjects, Madrid expenses, the Academy and Liga officers, the Liga abbreviations, the library).
Each table comes back where the page has it, one line for each row, the cells in order and the dot leaders as
" … "; a speaker of the play starts a new paragraph. The contents tables (the first page and the index page) stay out, and so
do the prologue by Javier Gómez de la Serna and Unamuno's epilogue with its three notes, as in the live book.
Then the notes go in (build_decbatchwsnotes), numbered as printed, 1 to 583 straight through (the text cites them
by number). Only text is added: every live word stays in order, the added words are exactly the tables' words and
the notes (checked), no chapter passes 100,000 signs. One sentence goes at the end of the blurb.
Usage: python3 -I build_decbatchretana.py <out .jsonl.gz>"""
import gzip, html as H, json, os, re, sys
from collections import Counter
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from live_now import live  # noqa: E402
from build_batchlostlines import whole  # noqa: E402
import notes_checks  # noqa: E402
import build_decbatchwsnotes as N  # noqa: E402

ID = "es-dec-vida-y-escritos-del-dr-jose-rizal"
SKIP_PAGES = {0, 31}  # the contents tables
SPEC = {"keep": "all", "number": "order", "fix": [("{{may|Rizal}", "Rizal")]}
BLURB_END = "Se omiten el prólogo de Javier Gómez de la Serna y el epílogo de Miguel de Unamuno."
REF = re.compile(r'(?s)<sup[^>]*class="[^"]*\breference\b[^"]*"[^>]*>.*?</sup>')


def cell_text(html):
    s = REF.sub("", html)
    s = re.sub(r"(?s)<(style|script)[^>]*>.*?</\1>", " ", s)
    s = re.sub(r"(?s)<sup[^>]*>(.*?)</sup>", r"\1", s)  # "1.<sup>er</sup>" stays one word
    s = re.sub(r"(?s)<(i|em)\b[^>]*>(.*?)</\1>", lambda m: "*" + m.group(2).strip() + "*" if m.group(2).strip() else " ", s)
    s = H.unescape(re.sub(r"<[^>]+>", " ", s))
    return re.sub(r"\s+", " ", s).strip()


def render(table):
    """One line for each row; a dot leader becomes " … "; a speaker opens a new paragraph."""
    out = []
    for r in re.findall(r"(?s)<tr.*?</tr>", table):
        cells = [cell_text(c) for c in re.findall(r"(?s)<t[dh][^>]*>(.*?)</t[dh]>", r)]
        lead = any(re.search(r"\.{5,}\s*$", c) for c in cells)
        parts = [(re.sub(r"\s*\.{5,}\s*$", "", c), bool(re.search(r"\.{5,}\s*$", c))) for c in cells]
        parts = [(c, d) for c, d in parts if c]
        if not parts: continue
        line = "".join(c + ((" … " if d else " ") if k < len(parts) - 1 else "") for k, (c, d) in enumerate(parts))
        speaker = not lead and len(re.findall(r"(?s)<t[dh]", r)) > 1 and cell_text(re.findall(r"(?s)<t[dh][^>]*>(.*?)</t[dh]>", r)[0])
        out.append(("\n\n" if speaker and out else "  \n" if out else "") + line)
    return "".join(out)


def tables(pages):
    """(page, start, end, lines) for each table outside the contents pages."""
    for pi, h in enumerate(pages):
        if pi in SKIP_PAGES: continue
        refs = [(m.start(), m.end()) for m in re.finditer(r'(?s)<ol class="references">.*?</ol>', h)]
        for m in re.finditer(r"(?s)<table.*?</table>", h):
            if any(x <= m.start() < y for x, y in refs): continue  # a table inside a note goes with its note
            if re.search(r"(?s)<tr.*?</tr>", m.group(0)): yield pi, m.start(), m.end(), render(m.group(0))


def words(s): return [w.lower() for w in N.WORD.findall(re.sub(N.TOK + r"\d+" + N.TOK, " ", s))]


def restore(chapters, pages):
    ch = [dict(c) for c in chapters]; added = []; report = []
    for pi, a, b, block in tables(pages):
        bw = words(block)
        live_all = [(m.group(0).lower(), ci, m.end()) for ci, c in enumerate(ch) for m in N.WORD.finditer(c["body"])]
        lw = [w for w, _, _ in live_all]
        joined = " " + " ".join(lw) + " "
        if not bw: continue
        before = words(N.one_page(pages[pi][:a], pi, []))
        after = words(N.one_page(pages[pi][b:], pi, []))
        at = None
        for n in (8, 12, 16, 24):
            g = before[-n:]
            hits = [k for k in range(len(lw) - n + 1) if lw[k:k + n] == g]
            if len(hits) == 1: at = hits[0] + n - 1; break
        if at is not None and lw[at + 1:at + 1 + len(bw)] == bw:
            report.append((pi, bw[:6], "live already, in its place")); continue
        if at is None:
            report.append((pi, bw[:6], f"NO PLACE, {len(bw)} words, before: {' '.join(before[-8:])}")); continue
        warn = "" if lw[at + 1:at + 4] == after[:3] else f" (after it: live {lw[at + 1:at + 4]}, page {after[:3]})"
        _, ci, end = live_all[at]; body = ch[ci]["body"]; pos = end
        while pos < len(body) and body[pos] != "\n" and not N.WORD.match(body[pos]): pos += 1
        ins = "\n\n" + block + ("\n" if body[pos:pos + 1] == "\n" else "\n\n")
        ch[ci]["body"] = body[:pos] + ins + body[pos:].lstrip(" ") if body[pos:pos + 1] != "\n" else body[:pos] + ins + body[pos:]
        added += N.WORD.findall(block); report.append((pi, bw[:6], f"chapter {ci + 1}, {len(bw)} words{warn}"))
    return ch, added, report


def main(out):
    o = live([ID])[ID]; assert not o["gone"]
    pages = N.sub_html(json.load(open(N.cached(o["row"]["source_url"]), encoding="utf-8")))
    ch, added_t, report = restore(o["chapters"], pages)
    for r in report: print(*r)
    if os.environ.get("DRY"): return
    o2 = dict(o); o2["chapters"] = ch
    new, keep, unplaced, added_n, total = N.build(o2, pages, SPEC)
    print(f"{total} marks, {len(keep)} notes kept, {len(keep) - len(unplaced)} placed, unplaced (1-based) {[k + 1 for k in unplaced]}")
    N.check(o, new, added_t + added_n)
    for c in new: assert len(c["body"]) <= 100000, (c["title"], len(c["body"]))
    notes_checks.stop(ID, o["chapters"], new, notes_checks.ws_source(pages))
    row = whole(o, new)
    blurb = (row.get("blurb") or "").rstrip()
    assert BLURB_END not in blurb
    row["blurb"] = (blurb + " " + BLURB_END).strip()
    print("longest chapter", max(len(c["body"]) for c in new), "| blurb:", row["blurb"][-200:])
    with gzip.open(out, "wt", encoding="utf-8") as fh: fh.write(json.dumps(row, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main(sys.argv[1])
