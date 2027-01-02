"""decbatchtabletextb (the coordinator, 2 Jan 2027): tables of the book's own text that the live book lacks, for four
books checked by hand (two in the text; the list of a play's characters and an author's signed preface at the start). Each table goes at its place: after the words of the page that stand before it (or, where
those are not in the live book, before the words that follow it). A table of two-part rows of verse goes as one
paragraph per couplet, its halves on two lines; any other table as one paragraph with a line for each row, its cells
joined by " … "; a brace cell ("}") is layout and stays out. Each book is measured against its own part of the
page, never against the whole page. Books hidden in any country are written to a second file that stays on the
laptop until 22 January. argv: out.jsonl.gz held.jsonl.gz"""
import gzip, json, os, re, sys, unicodedata
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import build_decbatchnotes as B  # noqa: E402
import build_decbatchwsnotes as N  # noqa: E402
from build_batchlostlines import whole  # noqa: E402
from live_now import live  # noqa: E402
import lxml.html  # noqa: E402

BOOKS = {  # id: (kind of table, how many tables in the text)
    "te-dec-andhrula-sanghika-charitra": ("rows", 3),  # the author's three tables
    "ro-dec-cartea-dunarii": ("rows", 4),  # the author's four tables of trade and ships
}
# Front matter of the book's own that the live book lacks, from the first page: (first paragraph, last block, heading).
FRONT = {
    "te-dec-82bcea0f8e": ("కుశీలవగణము", "చింతామణి", "### కుశీలవగణము"),  # the play's characters
    "bn-dec-mohitlal-majumdar-selected-works-3471c08e": ("\ufeffমুখবন্ধ", "নীলক্ষেত, রমনা", "### মুখবন্ধ"),  # the author's preface, signed
}


def norm(s):
    s = re.sub(r"\\?\[[^\]]{1,8}\\?\]", "", s)
    return re.sub(r"[\W_\d۰-۹০-৯౦-౯\u064b-\u065f\u0670\u200c\u200d]", "", unicodedata.normalize("NFKC", s)).lower()


def normmap(body):
    out, at = [], []
    for i, ch in enumerate(body):
        for x in (norm(ch) if ch not in "\\[]" else ""): out.append(x); at.append(i)
    return "".join(out), at


def cell(el):
    for br in el.iter("br"): br.tail = "\n" + (br.tail or "")
    return "\n".join(l for l in (re.sub(r"[ \t\u00a0]+", " ", x).strip() for x in el.text_content().split("\n")) if l)


def blocks(html):
    root = lxml.html.fromstring(html); out = []
    for el in root.iter("p", "table", "div"):
        if any(a.tag == "table" for a in el.iterancestors()) or any(a.tag == "li" for a in el.iterancestors()): continue
        cls = el.get("class") or ""
        if el.tag == "table":
            if re.search(r"ws-noexport|header|licen|navbox|metadata|ambox|messagebox", cls): continue
            rows = [[cell(x) for x in tr if x.tag in ("td", "th")] for tr in el.iter("tr")]
            rows = [[c for c in r if c] for r in rows]; rows = [r for r in rows if r]
            if rows: out.append(("t", rows))
        elif el.tag == "p" or (el.tag == "div" and not el.findall(".//p") and not el.findall(".//table") and not el.findall(".//div")):
            t = re.sub(r"\s+", " ", el.text_content()).strip()
            if t: out.append(("p", t))
    return out


def render(rows, kind):
    if any("}" in r for r in rows):  # a signature: place and date, then the name
        return [c.replace("\n", "  \n") for r in rows for c in r if c != "}"]
    if kind == "verse" and all(len(r) == 2 for r in rows) and max(len(c) for r in rows for c in r) < 80:
        return ["\n".join(f"{r[0]}  \n{r[1]}" for r in rows[k:k + 1]) for k in range(len(rows))]
    return ["  \n".join(" … ".join(c.replace("\n", "  \n") for c in r) for r in rows)]


def place(ch, prev, nxt):
    """(chapter, index in its body) after the words before the table, or before the words after it."""
    for text, after in ((prev, True), (nxt, False)):
        if not text: continue
        key = norm(text)[-40:] if after else norm(text)[:40]
        if len(key) < 15: continue
        hits = []
        for ci, c in enumerate(ch):
            t, at = normmap(c["body"])
            for m in re.finditer(re.escape(key), t): hits.append((ci, at[m.end() - 1] + 1 if after else at[m.start()]))
        if len(hits) == 1:
            ci, i = hits[0]; b = ch[ci]["body"]
            if after:
                j = b.find("\n\n", i); i = len(b) if j < 0 else j
            else:
                j = b.rfind("\n\n", 0, i); i = 0 if j < 0 else j + 2
            return ci, i, after
    return None


def book(o, kind, n_tables):
    d = json.load(open(N.cached(o["row"]["source_url"]), encoding="utf-8"))
    ch = [dict(c) for c in o["chapters"]]
    live_t = norm(" ".join(c["body"] for c in ch))
    added, shown = [], []
    for html in N.sub_html(d):
        bl = blocks(html)
        for k, (kd, rows) in enumerate(bl):
            if kd != "t": continue
            words = norm(" ".join(" ".join(r) for r in rows))
            if len(words) < 12: continue
            whole_rows = [norm("".join(r)) for r in rows if len(norm("".join(r))) >= 8]
            if whole_rows and sum(r in live_t for r in whole_rows) / len(whole_rows) > 0.5: continue  # the live book has it
            prev = next((b[1] for b in reversed(bl[:k]) if b[0] == "p"), None)
            nxt = next((b[1] for b in bl[k + 1:] if b[0] == "p"), None)
            where = place(ch, prev, nxt); assert where, (o["row"]["id"], rows[0])
            ci, i, after = where; paras = render(rows, kind)
            b = ch[ci]["body"]
            piece = ("\n\n" + "\n\n".join(paras)) if after else ("\n\n".join(paras) + "\n\n")
            ch[ci]["body"] = b[:i] + piece + b[i:]
            added += paras; shown.append((ci, b[max(0, i - 100):i], paras, b[i:i + 100]))
    assert len(shown) == n_tables, (o["row"]["id"], len(shown), [s[2][0][:80] for s in shown])
    B.check(o, ch, [w for p in added for w in B.tok(p)])
    return ch, shown


def front(o, first, last, head):
    d = json.load(open(N.cached(o["row"]["source_url"]), encoding="utf-8")); bl = blocks(N.sub_html(d)[0])
    a = [k for k, b in enumerate(bl) if b[0] == "p" and b[1] == first]; assert len(a) == 1, first
    z = [k for k, b in enumerate(bl) if b[0] == "t" and b[1][0][0].startswith(last)]; assert len(z) == 1, last
    paras = [head]
    for kd, v in bl[a[0] + 1:z[0] + 1]: paras += [v] if kd == "p" else render(v, "rows")
    ch = [dict(c) for c in o["chapters"]]
    live_t = norm(" ".join(c["body"] for c in ch)); assert not any(norm(p)[:30] in live_t for p in paras[1:] if len(norm(p)) >= 30)
    b = ch[0]["body"]; lead = re.match(r"\ufeff?\s*", b).group(0)
    ch[0]["body"] = lead + "\n\n".join(paras) + "\n\n" + b[len(lead):]
    B.check(o, ch, [w for p in paras for w in B.tok(p)])
    return ch, [(0, "", paras, b[len(lead):len(lead) + 100])]


def main():
    out_file, held_file = sys.argv[1:3]; L = live(list(BOOKS) + list(FRONT)); out, held = [], []
    for rid in list(FRONT) + list(BOOKS):
        o = L[rid]; assert not o["gone"], rid
        ch, shown = front(o, *FRONT[rid]) if rid in FRONT else book(o, *BOOKS[rid])
        hidden = o["row"].get("hidden_in_countries") or []
        (held if hidden else out).append(whole(o, ch))
        print(f"===== {rid} | {o['row']['title']} | {'HELD: hidden in ' + str(len(hidden)) + ' countries' if hidden else 'to load'}")
        for ci, before, paras, after in shown:
            print(f"  ch {ci + 1} BEFORE …{before!r}\n    ADDED {[p[:140] for p in paras][:4]}{' …' if len(paras) > 4 else ''}\n    AFTER {after!r}…")
    for f, rows in ((out_file, out), (held_file, held)):
        with gzip.open(f, "wt", encoding="utf-8") as fh:
            for r in rows: fh.write(json.dumps(r, ensure_ascii=False) + "\n")
    print(len(out), "rows to load;", len(held), "rows held")


if __name__ == "__main__":
    main()
