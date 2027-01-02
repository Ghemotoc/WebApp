"""decbatchtabletextc (the coordinator, 2 Jan 2027): tables of the book's own text that the live book lacks, for the
books checked by hand one by one (hand checks of 2 Jan). Each book is measured against its own part of the page,
never against the whole page: only the subpages whose paragraphs stand in the live book are read.
A table the live book lacks goes where the page has it: after the nearest words before it on the page that stand
once in the book (a table added just before it included); where nothing stands before it, before the nearest words
after it. A missing section heading just before the table goes in with it, as "### heading". A table of two-part rows
of verse goes as one paragraph a couplet, its halves on two lines; any other table as one paragraph with a line for
each row, its cells joined by " … "; brace cells ("{", "}") and page numbers ("[594]") are layout and stay out. Where the
live book has part of a table, only its missing rows go in, each as a paragraph of its own. The site's own matter
stays out (licences, notices, navigation, contents, captions, imprints, errata, notes). A book that another waiting
file changes is built on that file's text. argv: out.jsonl.gz [show.txt]"""
import gzip, json, os, re, sys, unicodedata
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import build_decbatchnotes as B  # noqa: E402
import build_decbatchwsnotes as N  # noqa: E402
from build_batchlostlines import whole  # noqa: E402
from live_now import live  # noqa: E402
import lxml.html  # noqa: E402

PACKS = os.path.join(HERE, "..", "..", "..", "content", "classics", "bulk-2026-11")
BOOKS = {  # id: (tables expected, the waiting file it builds on or None)
    "ml-dec-ad43a1f3a3": (78, None), "ml-dec-096d71a14f": (25, None), "ml-dec-d74f8927e3": (23, None),
    "ml-dec-selected-works-2-ae024522": (5, None), "zh-dec-878b922403": (12, None), "zh-dec-4f6522df08": (15, None),
    "zh-dec-b14e11f636": (1, None), "zh-dec-16234e31a5": (3, None), "zh-dec-selected-works-438": (1, None),
    "es-dec-vida-y-escritos-del-dr-jose-rizal": (None, "decbatchretana"), "te-dec-ce7270eae8": (6, None),
    "es-dec-sobre-los-animales-introducidos-en-chile-desde-su-conquista": (3, None),
    "ru-the-government-inspector": (None, None), "ar-dec-mustafa-lutfi-al-manfaluti-selected-works-32d1d5f3": (1, None),
    "ar-daughter-of-thought": (1, None), "sv-dec-alfred-nobels-testamente": (1, None), "en-dec-nihon-shoki": (None, None),
    "ro-dec-raspuns-domnului-ioan-pop-florantin": (1, None), "te-dec-c15f1a050e": (1, None),
    "pl-dec-spiewnik-koscielny-gory-syonskie-domie-wiecznej-chway": (1, None),
    "pl-dec-spiewnik-koscielny-z-gebiny-wiekow-pierwszy-january": (1, None),
    "pl-dec-spiewnik-koscielny-zrodo-istnosci-zwierciado-przeczyste": (1, None),
    "pl-dec-spiewnik-koscielny-sodka-nowina-dzis-bog-dla-syna": (1, None),
}
SITE = re.compile(r"public domain|domaine public|dominio público|domeni|eigedom|общественное достояние|Wikipedi|licen[cs]|"
                  r"Problems playing|copyright|Dane tekstu|Textdaten|\[edytuj\]", re.I)
LIMIT, CHECK = 100000, True  # decbatchtabletextd reads the tables of longer parts and re-cuts them itself
DOTS = re.compile(r"(\. ?){6,}|(·\s*){3,}|(…\s*){2,}")


def norm(s):
    s = re.sub(r"\\?\[[^\]]{1,8}\\?\]|〈[^〉]*〉", "", s)
    return re.sub(r"[\W_\d۰-۹০-৯౦-౯൦-൯\u064b-\u065f\u0670\u200c\u200d\u0d4d\u0d57]", "", unicodedata.normalize("NFKC", s)).lower()


def normmap(body):
    out, at = [], []
    for i, ch in enumerate(body):
        for x in (norm(ch) if ch not in "\\[]〈〉" else ""): out.append(x); at.append(i + 1)
    return "".join(out), at


def cell(el):
    for br in el.iter("br"): br.tail = "\n" + (br.tail or "")
    t = "\n".join(l for l in (re.sub(r"[ \t\u00a0\u2060]+", " ", x).strip() for x in el.text_content().split("\n")) if l)
    t = re.sub(r"^\[\d+\]\s*", "", t)  # a page number
    t = re.sub(r"右?文字由「直排」改「橫排」，?(「右」當作「上」看。)?", "", t).strip()  # the transcriber's note on the layout
    return re.sub(r"^[{}]\s*|\s*[{}]$", "", t)  # a brace is layout


SEP = ", "  # between the names of rows that share a merged cell ("、" in Chinese)
LAYOUT = ("{", "}", "|", "")


def grid(table):
    """The table's rows, with cells merged over several rows (rowspan) written once: the rows a merged cell covers
    become one line, the other cells of those rows joined column by column with SEP, so that no word is repeated or
    lost and no name stands apart from what is said of it. Brace and empty cells are layout."""
    trs = [tr for tr in table.iter("tr") if next((a for a in tr.iterancestors() if a.tag == "table"), None) is table]
    occ = {}; cells = []  # (r, c) -> cell id
    for r, tr in enumerate(trs):
        c = 0
        for x in tr:
            if x.tag not in ("td", "th"): continue
            while (r, c) in occ: c += 1
            rs = max(1, int(re.sub(r"\D", "", x.get("rowspan") or "1") or 1)); cs = max(1, int(re.sub(r"\D", "", x.get("colspan") or "1") or 1))
            i = len(cells); cells.append((cell(x), rs, c, r))
            for dr in range(rs):
                for dc in range(cs): occ[(r + dr, c + dc)] = i
            c += cs
    n = len(trs); ncol = max((c for _, c in occ), default=-1) + 1
    # groups of rows tied together by a merged cell with text in it (not in the first column)
    groups, r = [], 0
    while r < n:
        end = r
        k = r
        while k <= end:
            for c in range(ncol):
                i = occ.get((k, c))
                if i is not None and 1 < cells[i][1] <= 4 and cells[i][2] > 0 and cells[i][0] not in LAYOUT:
                    # a merged cell after the first column says one thing of several rows; one in the first column
                    # is a label over the rows below it and stays at the first of them, as does one over more than four
                    end = max(end, cells[i][3] + cells[i][1] - 1)
            k += 1
        g = range(r, min(end, n - 1) + 1)
        # only a group whose rows differ in one column (the names beside a brace or a shared value) is written as one
        # line; where they differ in more columns, the rows stay apart and a merged cell stands at the first of them
        differ = sum(1 for c in range(ncol) if len({occ.get((k, c)) for k in g if occ.get((k, c)) is not None
                                                     and cells[occ[(k, c)]][0] not in LAYOUT}) > 1)
        groups += [g] if differ <= 1 else [range(k, k + 1) for k in g]
        r = end + 1
    out, used = [], set()  # each cell is written once, at the first row it covers
    for g in groups:
        row = []
        for c in range(ncol):
            ids = []
            for k in g:
                i = occ.get((k, c))
                if i is not None and i not in used and i not in ids: ids.append(i)
            used.update(ids)
            t = ""
            for x in (cells[i][0] for i in ids if cells[i][0] not in LAYOUT):
                # a cell that already ends with a punctuation mark is joined to the next with a space only
                t = x if not t else t + (" " if unicodedata.category(t[-1]).startswith("P") else SEP) + x
            if t: row.append(t)
        if row: out.append(row)
    # a cell mark "|" left in a cell's text is a cell break when the row then has as many cells as the others
    if out:
        width = max(set(len(x) for x in out), key=[len(x) for x in out].count)
        for j, row in enumerate(out):
            if any("|" in c for c in row):
                split = [y for c in row for y in c.split("|")]
                if len(split) == width: out[j] = [y.strip() for y in split]
    return out


def units(html):
    """The page in its order: ("h", text), ("p", text) and ("t", rows)."""
    return [u[:2] for u in units_full(html)]


def units_full(html):
    """As units, a table as ("t", rows, the page's own rows before merged cells are joined)."""
    html = re.sub(r"(?is)<(style|script)\b.*?</\1>", " ", html)
    root = lxml.html.fromstring(html); out = []
    for el in root.iter("h1", "h2", "h3", "h4", "h5", "p", "table", "dd", "div"):
        anc = list(el.iterancestors())
        if any(a.tag in ("table", "li") for a in anc) or any(a.tag in ("p", "dd") for a in anc): continue
        cls = (el.get("class") or "") + " " + (el.get("id") or "")
        if re.search(r"ws-noexport|header|licen|navbox|metadata|ambox|reference|mw-editsection|toc", cls, re.I): continue
        if el.tag == "table":
            rows = grid(el)
            rows = [r for r in rows if not (len(r) > 2 and all(c in ("-", "—", "–") for c in r[1:]))]  # a row of pictures
            plain = [[cell(x) for x in tr if x.tag in ("td", "th")] for tr in el.iter("tr")]
            plain = [[c for c in r if c not in LAYOUT] for r in plain]; plain = [r for r in plain if r]
            # a publisher's price list (title … Rs. … As. … P.): not the book's text
            priced = [r for r in rows if len(r) >= 3 and all(re.fullmatch(r"[\d൦-൯]+", c) for c in r[-3:])]
            if rows and (any(r[-3:] == ["Rs.", "As.", "P."] for r in rows) or len(priced) * 2 >= len(rows)): continue
            # a printer's list of errata by page and line (ലക്കം … വരി … അബദ്ധം … സുബദ്ധം): not the book's text
            if rows and rows[0][:2] == ["ലക്കം", "വരി"]: continue
            if rows: out.append(("t", rows, plain)); continue
            rows = [r for r in rows if not (len(r) > 2 and all(c in ("-", "—", "–") for c in r[1:]))]  # a row of pictures
            if rows: out.append(("t", rows))
        elif el.tag == "div":
            if el.findall(".//p") or el.findall(".//table") or el.findall(".//div"): continue
            t = re.sub(r"\s+", " ", el.text_content()).strip()
            if t: out.append(("p", t))
        else:
            t = re.sub(r"\s+", " ", el.text_content()).strip()
            t = re.sub(r"\[(编辑|編輯|edit|sunting|править|modifier|editar|edytuj)\]$", "", t).strip()
            if t: out.append(("h" if el.tag[0] == "h" else "p", t))
    return out


def own(o, pages):
    live_t = norm(" ".join(c["body"] for c in o["chapters"])); out = []
    for h in pages:
        us = units(h); ps = [norm(t) for k, t in us if k == "p"]; ps = [p for p in ps if len(p) >= 30]
        if not ps:  # a page set all in tables (a hymn, a poem) is judged by the lines of its tables
            ps = [norm(l) for k, v in us if k == "t" for r in v for c in r for l in c.split("\n")]; ps = [p for p in ps if len(p) >= 20]
        if ps and sum(p[:25] in live_t for p in ps) / len(ps) >= 0.3: out.append(h)
    return out


def present(x, live_t, w=12):
    """A row stands in the book when it stands there whole, or when most of its 12-sign runs do (the book may
    set its cells with other signs between them)."""
    if len(x) < 4 or x in live_t: return True
    if len(x) < w: return False
    runs = [x[i:i + w] for i in range(0, len(x) - w + 1, 4)]
    return sum(r in live_t for r in runs) / len(runs) >= 0.6


def render(rows):
    if all(len(r) == 2 and min(map(len, r)) >= 8 and max(map(len, r)) <= 2 * min(map(len, r)) and max(map(len, r)) < 70
           for r in rows):  # half lines of verse, two to a row
        return ["  \n".join(r) for r in rows]  # verse: a couplet a paragraph
    return ["  \n".join(" … ".join(c.replace("\n", "  \n") for c in r) for r in rows)]


def rows_in(ch, rows, rn, real, lo=None):
    """Each lost row of a table the book has in part goes after the row before it that the book has, as a line of
    the same paragraph when that row is a line in one, else as a paragraph of its own; rows before the first kept row
    go before it. A short row that stands just after the place already is not added again."""
    def at(x, lo):
        out = []
        for ci, c in enumerate(ch):
            t, am = normmap(c["body"])
            b = c["body"]
            for m in re.finditer(re.escape(x), t):
                s_, e_ = am[m.start()] - 1, am[m.end() - 1]
                # a row the book has is a line of its own: nothing of another sentence on its line before or after
                l0 = b.rfind("\n", 0, max(s_, 0)) + 1; l1 = b.find("\n", e_); l1 = len(b) if l1 < 0 else l1
                if norm(b[l0:max(s_, 0)]) or norm(b[e_:l1]): continue
                out.append((ci, s_, e_))
        out = [h for h in out if (h[0], h[1]) > lo]
        return out
    line = lambda r: " … ".join(c.replace("\n", " ") for c in r)
    first = next(i for i, x in enumerate(real) if x)
    # the kept rows must stand together, in the table's order: rows that stand only here and there in the prose
    # are the same words by chance, and the table counts as lost whole
    span = 3 * sum(map(len, rn)) + 500; last = None
    for i, x in enumerate(rn):
        if not real[i]: continue
        h = at(x, last[:2] if last else ((lo[0], lo[1]) if lo else (-1, -1)))
        if not h or (last and (h[0][0] != last[0] or h[0][1] - last[2] > span)): return None, []
        last = h[0]
    h = at(rn[first], (-1, -1))
    if len(h) != 1 and lo:  # it stands more than once: the first place after the sure place before the table, if near
        h = [x for x in h if (x[0], x[1]) > lo[:2] and x[0] == lo[0] and x[1] - lo[1] <= span][:1]
        if not h: return None, []  # not near the table's place: the same words elsewhere, the table is lost whole
    if len(h) != 1: return False, []
    ci0, s0, _ = h[0]; cur = None; pieces = []; before = []
    for i, (r, x) in enumerate(zip(rows, rn)):
        if i < first:
            before.append(line(r)); continue
        if real[i]:
            h = at(x, cur[:2] if cur else (ci0, s0 - 1))
            if not h: return False, []
            cur = h[0]; continue
        ci, _, e = cur; b = ch[ci]["body"]
        if x and x in norm(b[e:e + 3 * len(x) + 40]): continue  # a short row the book has just here
        j = b.find("\n", e)
        if j >= 0 and not b.startswith("\n\n", j):
            pos = j  # a line of the same paragraph
            ins = ("\n" + line(r) + "  ") if b[j - 2:j] == "  " else ("  \n" + line(r))
        else:
            pos = len(b) if j < 0 else j; ins = "\n\n" + line(r)
        ch[ci]["body"] = b[:pos] + ins + b[pos:]; pieces.append(line(r))
        cur = (ci, pos, pos + len(ins))
    if before:
        b = ch[ci0]["body"]; ps = b.rfind("\n\n", 0, s0 + 1); ps = 0 if ps < 0 else ps + 2
        ln = b.rfind("\n", 0, s0 + 1)
        if ln >= ps:  # the first kept row is a line inside a paragraph
            ins = "  \n".join(before) + "  \n"; pos = ln + 1
        else:
            ins = "\n\n".join(before) + "\n\n"; pos = ps
        ch[ci0]["body"] = b[:pos] + ins + b[pos:]; pieces = before + pieces
    return True, pieces


def find(ch, key, after=True):
    hits = []
    for ci, c in enumerate(ch):
        t, at = normmap(c["body"])
        for m in re.finditer(re.escape(key), t):
            b = c["body"]
            if after:
                e = at[m.end() - 1]; j = b.find("\n\n", e); hits.append((ci, len(b) if j < 0 else j))
            else:
                s0 = at[m.start()] - 1; j = b.rfind("\n\n", 0, s0); hits.append((ci, 0 if j < 0 else j + 2))
    return hits


def heads_at(ch, t, after=True):
    """Each line of the book that is this short heading or line, and nothing else: the place after it or before it."""
    hits = []
    for ci, c in enumerate(ch):
        b = c["body"]; at = 0
        for p in b.split("\n\n"):
            if norm(p[4:] if p.startswith("### ") else p) == t: hits.append((ci, at + len(p) if after else at))
            at += len(p) + 2
    return hits


def book(rid, o, base_rows, expect, show):
    ch = [dict(c) for c in (base_rows or o["chapters"])]
    d = json.load(open(N.cached(o["row"]["source_url"]), encoding="utf-8"))
    pages = own({"chapters": ch}, N.sub_html(d))
    added, n_tables = [], 0
    for h in pages:
        uf = units_full(h); us = [u[:2] for u in uf]
        for k, u in enumerate(uf):
            kind, rows = u[0], u[1]
            if kind != "t": continue
            text = " ".join(" ".join(r) for r in rows)
            if any(c in ("←", "→") for r in rows for c in r) or "作者：" in text: continue  # the site's navigation and header
            if SITE.search(text) or sum(1 for r in rows if DOTS.search(" ".join(r))) >= max(1, len(rows) // 2): continue
            live_t = norm(" ".join(c["body"] for c in ch))
            rn = [norm(" ".join(r)) for r in rows]
            def row_here(r):  # each line of 4 signs or more stands in the book; a row of short cells stands there whole
                ls = [norm(l) for c in r for l in c.split("\n") if len(norm(l)) >= 4]
                whole_r = norm(" ".join(r))
                if not all(present(l, live_t) for l in ls): return False
                return sum(map(len, ls)) >= 0.8 * len(whole_r) or present(whole_r, live_t)
            here = [row_here(r) for r in rows]
            # each row stands somewhere in the book; the table stands there when its rows stand together
            # a twin: the same rows stand in the book word for word under another head (one table of a pair the page
            # sets with the same figures), but not under this head
            blk = norm(" ".join(" ".join(r) for r in rows[1:5]))
            together = len(rows) < 3 or len(blk) < 12 or norm(" ".join(rows[0] + rows[1])) in live_t or not any(
                " … " in p_ and blk in norm(p_) for c in ch for p_ in c["body"].split("\n\n"))
            if all(here) and together: continue
            # the table as the page's own rows, before merged cells are joined: a book that has each of those rows has it
            pl = [row_here(r) for r in u[2]] if len(u) > 2 else []
            if pl and all(pl) and together: continue
            if len(norm(text)) < 6: continue
            if len(rows) == 1 and len(rows[0]) == 1 and any(present(norm(l), live_t) for l in rows[0][0].split("\n") if len(norm(l)) >= 4):
                # a heading block of lines, some of them in the book: each missing line goes after the line before it
                ls = [l for l in rows[0][0].split("\n") if l.strip()]; prev = None
                for l in ls:
                    if len(norm(l)) < 4 or present(norm(l), live_t): prev = l; continue
                    assert prev, (rid, l)
                    hits = find(ch, norm(prev)[-30:]); assert len(hits) == 1, (rid, prev, len(hits))
                    (ci, i) = hits[0]; b = ch[ci]["body"]; piece = "\n\n" + l
                    ch[ci]["body"] = b[:i] + piece + b[i:]; added.append(l); prev = l
                    show.write(f"--- {rid} ch {ci + 1}: …{b[max(0, i - 80):i]!r}\n    + {piece!r}\n    → {b[i:i + 80]!r}\n")
                n_tables += 1; continue
            # a row the book has whole, long enough not to stand there by chance: such a table is only partly lost, and
            # each lost row goes in beside its neighbours (after the row before it, or before the first row kept)
            real = [len(x) >= 12 and x in live_t for x in rn]
            if any(real):
                keep = [c["body"] for c in ch]
                lo = None  # the nearest unit before the table that stands in the book once
                for kd, v in reversed(us[:k]):
                    t_ = norm(v if kd != "t" else " ".join(" ".join(r) for r in v))
                    if len(t_) < 12: continue
                    hs_ = find(ch, t_[-60:])
                    if len(hs_) == 1:
                        ci_, e_ = hs_[0]; lo = (ci_, e_, e_)
                        break
                    if hs_: break
                ok, pieces = rows_in(ch, rows, rn, real, lo)
                if not ok:
                    for c, b_ in zip(ch, keep): c["body"] = b_  # nothing of a table that cannot go in whole
                if ok is None: real = [False] * len(rows)  # lost whole
                elif not ok:
                    print("PARTLY, left out:", rid, rows[0][:2], file=sys.stderr); continue
                if ok:
                    for p_ in pieces: show.write(f"--- {rid} row: {p_!r}\n")
                    added += pieces; n_tables += 1; continue
            missing = rows
            paras = render(rows)
            head = us[k - 1][1] if k and us[k - 1][0] == "h" and norm(us[k - 1][1]) not in live_t else None
            if head: paras = ["### " + head] + paras
            # place: the nearest unit before it that stands in the book, by a key that stands there once (longer
            # keys where a short one stands more than once); a unit the book lacks is passed over. Else the same after it.
            def hits_of(kd, v, after):
                t = norm(v if kd != "t" else " ".join(" ".join(r) for r in v))
                if kd != "t" and 0 < len(t) < 6: return heads_at(ch, t, after)  # a short heading or line: the book's own line
                if len(t) < 6: return []
                hits = []
                for n in (30, 60, 120, 240):
                    hits = find(ch, t[-n:] if after else t[:n], after)
                    if len(hits) <= 1 or n >= len(t): break
                return hits

            def bound(seq, after):  # the nearest unit in the book that stands there once
                for kd, v in seq:
                    h = hits_of(kd, v, after)
                    if len(h) == 1: return h[0]
                return None

            skipped = {True: 0, False: 0}  # short units passed over on the way to a place (too short to find)

            def anchor(idx, after):
                seq = range(k - 1 - (1 if head else 0), -1, -1) if after else range(k + 1, len(us))
                for j in seq:
                    kd, v = us[j]; h = hits_of(kd, v, after)
                    if not h:  # a unit the book lacks, or one too short to find
                        t_ = norm(v if kd != "t" else " ".join(" ".join(r) for r in v))
                        if kd != "t" and 0 < len(t_) < 6: skipped[after] += 1
                        continue
                    if len(h) == 1: return h[0]
                    # it stands more than once: take the one place between the nearest sure places around it
                    lo = bound((us[x] for x in range(j - 1, -1, -1)), True) or (-1, -1)
                    hi = bound((us[x] for x in range(k + 1, len(us))), False) or (10 ** 9, 0)
                    h = [x for x in h if lo < x < hi]
                    return h[0] if len(h) == 1 else None
                return None
            where = anchor(k, True)
            where = (where, True) if where else None
            if where and skipped[True]:  # short lines of the book stand between: the place after the table, if none do there
                w = anchor(k, False)
                if w and not skipped[False]: where = (w, False)
            if not where:
                w = anchor(k, False); where = (w, False) if w else None
            if not where:
                dbg = []
                for kd, v in us[max(0, k - 3):k] + us[k + 1:k + 3]:
                    t = norm(v if kd != "t" else " ".join(v[-1]))
                    dbg.append((kd, str(v)[:60], [len(find(ch, t[-n:])) for n in (30, 60, 120, 240)]))
                raise SystemExit(f"no place: {rid} {rows[:2]} {dbg}")
            (ci, i), after = where; b = ch[ci]["body"]
            if after:  # tables put at this place before stay before it: the page's order
                got = set(added)
                while i < len(b):
                    j = b.find("\n\n", i + 2); j = len(b) if j < 0 else j
                    if b[i + 2:j] not in got: break
                    i = j
            piece = ("\n\n" + "\n\n".join(paras)) if after else ("\n\n".join(paras) + "\n\n")
            ch[ci]["body"] = b[:i] + piece + b[i:]
            added += paras; n_tables += 1
            show.write(f"--- {rid} ch {ci + 1}: …{b[max(0, i - 80):i]!r}\n    + {piece[:300]!r}\n    → {b[i:i + 80]!r}\n")
    big = [(c["title"], len(c["body"])) for c in ch if len(c["body"]) > LIMIT]
    if big:
        print("TOO LONG, left out:", rid, big, [len(c["body"]) for c in (base_rows or o["chapters"])], file=sys.stderr); return None, 0
    if expect and n_tables != expect: print("COUNT", rid, n_tables, "of", expect, file=sys.stderr)
    if CHECK: B.check({"chapters": base_rows or o["chapters"], "row": o["row"]} if base_rows else o, ch, [w for p in added for w in B.tok(p)])
    return ch, n_tables


def main():
    out_file = sys.argv[1]; show = open(sys.argv[2], "w", encoding="utf-8") if len(sys.argv) > 2 else sys.stdout
    L = live(list(BOOKS)); out = []
    for rid, (expect, pack) in BOOKS.items():
        o = L[rid]; assert not o["gone"], rid; assert not o["row"].get("hidden_in_countries"), rid
        global SEP; SEP = "、" if o["row"].get("language") in ("zh", "lzh", "ja", "yue", "wuu") else ", "
        base = None
        if pack:
            for l in gzip.open(os.path.join(PACKS, f"works-{pack}.jsonl.gz"), "rt", encoding="utf-8"):
                r = json.loads(l)
                if r.get("id") == rid: base = r["chapters"]
            assert base, (rid, pack)
        ch, n = book(rid, o, base, expect, show)
        if ch and n: out.append(whole({**o, "chapters": base} if base else o, ch))
        print(rid, n, "tables", file=sys.stderr)
    with gzip.open(out_file, "wt", encoding="utf-8") as fh:
        for r in out: fh.write(json.dumps(r, ensure_ascii=False) + "\n")
    print(len(out), "rows", file=sys.stderr)


if __name__ == "__main__":
    main()
