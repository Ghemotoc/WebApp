"""decsplits (coordinator 28 Dec 2026 12:31 UTC and 31 Dec 15:04 UTC): numbered parts whose text sits inside the
chapter before (group 2b of chapter-number-gaps-sorted.tsv) get their own chapter. The cut is at the paragraph where
the source's heading stands; every paragraph stays letter for letter and in order. A cut is made only when the text
after the source heading is found once, between the two numbered chapters, and the numbers stay in order.
Output: ~/Ghemotoc/dec-raw/splits/works-splits.jsonl.gz, works-splits-orig.jsonl.gz, splits-plan.tsv, splits-held.tsv"""
import sys, os, re, json, gzip, csv, collections, unicodedata
sys.path.insert(0, os.path.expanduser("~/Ghemotoc/dec-raw/ddrun")); sys.path.insert(0, os.path.expanduser("~/Ghemotoc/dec-raw/gaps"))
import merged
G = os.path.expanduser("~/Ghemotoc/dec-raw/gaps/gapsort.py"); src = open(G, encoding="utf-8").read()
ns = {"__file__": G}
exec(src[:src.index("idre = re.compile")] + src[src.index("pgdirs = "):src.index("out = []; bodies = {}")], ns)
parse, to_roman, source_text = ns["parse"], ns["to_roman"], ns["source_text"]
R = os.path.expanduser("~/Ghemotoc/classics-bulk-dec"); B = f"{R}/content/classics/bulk-2026-11"; O = os.path.expanduser("~/Ghemotoc/dec-raw/splits/")
def N(s):
    s = unicodedata.normalize("NFKD", s); s = "".join(c for c in s if not unicodedata.combining(c))
    return re.sub(r"[\W_\d]+", "", s.lower())
K = ["classic_id", "title", "language", "chapters", "found", "chapter", "title there", "next numbered chapter", "title next", "numbers missing", "group", "why"]
rows = [dict(zip(K, l.rstrip("\n").split("\t"))) for l in list(open(f"{R}/scripts/classics/status/chapter-number-gaps-sorted.tsv", encoding="utf-8"))[1:]]
rows = [r for r in rows if r["group"] == "2b"]
busy = {"en-dec-book-of-hymns-for-public-and-private-devotion", "hu-dec-nepmesek-heves-es-jasz-nagykun-szolnok-megyebol-magyar-nepko", "en-dec-the-bible-of-bibles-or-twenty-seven-divine-revelations"}   # hymn numbers with metre and author on the same line: by hand
for p in ("notecuts", "january", "januaryopen"):
    f = f"{B}/works-dec{p}.jsonl.gz"
    if os.path.exists(f): busy |= {json.loads(l).get("id") for l in gzip.open(f, "rt", encoding="utf-8") if l.strip()}
ids = list(dict.fromkeys(r["classic_id"] for r in rows))
M = merged.merged(ids)
plan, held, renames = [], [], []
cuts_by = collections.defaultdict(dict)       # id -> {(k, j): title}
for r in rows:
    i = r["classic_id"]; w = M.get(i)
    def hold(why): held.append([i, r["title"], r["chapter"], r["title there"], r["next numbered chapter"], r["title next"], why])
    if i in busy: hold("in a pack not loaded yet"); continue
    if not w or not w["chapters"] or w.get("gone"): hold("book not live"); continue
    chs = w["chapters"]; pi, ni = int(r["chapter"]) - 1, int(r["next numbered chapter"]) - 1
    if ni >= len(chs) or chs[pi]["title"][:60] != r["title there"][:60] or chs[ni]["title"][:60] != r["title next"][:60]: hold("the book changed since the scan"); continue
    a = parse(chs[pi]["title"]); b = parse(chs[ni]["title"])
    if not a or not b: hold("titles not numbered"); continue
    style, word = a[0], a[0][0]
    tok = (lambda n: str(n)) if style[1] == "a" else to_roman
    kind, t = source_text(i)
    if t is None: hold("source not on disk"); continue
    t = t.replace("\r\n", "\n")
    paras = [(k, j, p) for k in range(pi, ni) for j, p in enumerate(chs[k]["body"].split("\n\n"))]
    starts, flatr = [], ""
    for k, j, p in paras: starts.append((len(flatr), k, j)); flatr += N(p)
    bare = re.fullmatch(r"\W*" + (re.escape(word) + r"\.?\s+" if word else "") + r"[0-9IVXLCDMivxlcdm]+\W*", chs[pi]["title"].strip()) and \
           re.fullmatch(r"\W*" + (re.escape(word) + r"\.?\s+" if word else "") + r"[0-9IVXLCDMivxlcdm]+\W*", chs[ni]["title"].strip())
    got, why = [], None
    for n in range(a[2] + 1, b[1]):
        pat = r"(?im)^[ \t#*_]*" + (re.escape(word) + r"\.?\s+" if word else "") + re.escape(tok(n)) + r"(?=[\s.:)\-–—,]|$)[^\n]{0,100}$"
        hits = set(); head = None
        for mm in re.finditer(pat, t):
            after = N(t[mm.end():mm.end() + 4000])
            if len(after) < 200: continue
            for o in (0, 30, 80, 160, 320):
                piece = after[o:o + 50]
                if len(piece) < 50: break
                at = [m.start() for m in re.finditer(re.escape(piece), flatr)]
                if len(at) == 1: break
            else: continue
            if len(at) != 1: continue
            P = at[0]
            # the part starts at a paragraph of ours; what the source prints before it (the heading's own
            # subtitle) may be missing from our text: up to 150 letters
            for x in range(len(starts) - 1, -1, -1):
                s0, k, j = starts[x]
                if s0 > P: continue
                d = after.find(flatr[s0:s0 + 40])
                if 0 <= d <= 150 and flatr[s0:P] == after[d:o]:
                    sub = []
                    for line in t[mm.end():mm.end() + 600].split("\n"):
                        if len("".join(N(z) for z in sub)) >= d: break
                        if line.strip(): sub.append(line.strip())
                    hits.add((k, j)); head = (mm.group(0), " ".join(sub) if d else "")
                break
        if len(hits) != 1: why = f"{tok(n)}: text after the heading found {len(hits)} times between the chapters"; break
        (k, j), = hits
        head, sub = head
        clean = re.sub(r"^[ \t#*_=]+|[ \t*_=]+$", "", head).strip()
        sub = re.sub(r"[_*]", "", sub).strip()
        if bare: sub = ""            # the book's chapters carry the number only: so does the new one
        title = re.sub(r"[0-9IVXLCDMivxlcdm]+(?=\W*$)", tok(n), chs[pi]["title"].strip(), count=1) if bare else clean
        if sub: title = f"{title} {sub}"[:120]
        title = re.sub(r"\s+", " ", title).strip()
        if len(title.split()) > 14: why = f"{tok(n)}: the line found is not a heading: {title[:50]}"; break
        if re.search(r"[→►←◄]|modifica|\[p\.|\bedit\b", title) or len(title) > 120: why = f"{tok(n)}: the source heading carries page marks: {title[:50]}"; break
        # the heading stands in our text as its own heading paragraph: the cut is there and it gives the title
        ps = chs[k]["body"].split("\n\n")
        for jj in (j, j - 1):
            if 0 <= jj < len(ps) and re.match(r"^#{1,4} ", ps[jj]) and len(ps[jj].split()) <= 16 and re.search(r"(?<![\w])" + re.escape(tok(n)) + r"(?![\w])", ps[jj]):
                j = jj; title = re.sub(r"\s+", " ", re.sub(r"[#*_\\]", "", ps[jj])).strip(); break
        got.append((k, j, title, n))
    if why: hold(why); continue
    pos = [(k, j) for k, j, _, _ in got]
    if pos != sorted(pos) or len(set(pos)) != len(pos) or pos[0] <= (pi, 0): hold("the parts are not in order in our text"); continue
    # every chapter between the two numbered ones must come before the first new part, or start at one
    first = pos[0]
    if any(not (k < first[0] or (k, 0) in pos) for k in range(pi + 1, ni)): hold("a chapter between the two sits after a new part: " + "; ".join(f"ch{k + 1} para{j}" for k, j in pos) + " | between: " + ", ".join(f"ch{k + 1} {chs[k]['title'][:30]}" for k in range(pi + 1, ni))); continue
    for k, j, title, n in got:
        if j == 0: renames.append([i, r["title"], str(k + 1), chs[k]["title"], title]); continue
        cuts_by[i][(k, j)] = title
    got = [g for g in got if g[1] > 0]
    if not got: continue
    plan.append([i, r["title"], chs[pi]["title"], chs[ni]["title"], "; ".join(f"ch{k + 1} para{j}: {title}" for k, j, title, n in got)])
def recut(oldc, cuts):
    out = []
    for k, c in enumerate(oldc):
        ps = c["body"].split("\n\n"); marks = sorted(j for (kk, j) in cuts if kk == k)
        if not marks: out.append(dict(c)); continue
        bounds = sorted(set([0] + marks + [len(ps)]))
        for x in range(len(bounds) - 1):
            s, e = bounds[x], bounds[x + 1]
            out.append({**{y: v for y, v in c.items() if y not in ("title", "body")}, "title": cuts[(k, s)] if s in marks else c["title"], "body": "\n\n".join(ps[s:e])})
    return out
flat = lambda chs: "".join(N(p) for c in chs for p in c["body"].split("\n\n"))
flatx = lambda chs: [p for c in chs for p in c["body"].split("\n\n")]
outrows, origs, n_cuts = [], [], 0
for i in ids:
    if i not in cuts_by: continue
    w = M[i]; oldc = w["chapters"]; new = recut(oldc, cuts_by[i])
    assert flatx(new) == flatx(oldc), i
    assert max(len(c["body"]) for c in new) <= 100000
    n_cuts += len(cuts_by[i])
    outrows.append({**w["row"], "chapters": new, "chapter_total": len(new)}); origs.append({**w["row"], "chapters": oldc})
for nm, rs in (("splits", outrows), ("splits-orig", origs)):
    with gzip.open(O + f"works-{nm}.jsonl.gz", "wt", encoding="utf-8") as f:
        for x in rs: f.write(json.dumps(x, ensure_ascii=False) + "\n")
with open(O + "splits-plan.tsv", "w", encoding="utf-8") as f:
    f.write("classic_id\ttitle\tchapter before\tnext numbered chapter\tnew chapters\n"); f.writelines("\t".join(x) + "\n" for x in plan)
with open(O + "splits-held.tsv", "w", encoding="utf-8") as f:
    f.write("classic_id\ttitle\tchapter\ttitle there\tnext numbered chapter\t\twhy held\n"); f.writelines("\t".join(map(str, x)) + "\n" for x in held)
with open(O + "splits-title-only.tsv", "w", encoding="utf-8") as f:
    f.write("classic_id\ttitle\tchapter\ttitle now\tprinted heading\n"); f.writelines("\t".join(x) + "\n" for x in renames)
print("title only", len(renames))
print("rows", len(rows), "cut", len(plan), "held", len(held), "books", len(outrows), "new chapters", n_cuts)
print(collections.Counter(re.sub(r"^[^:]+: ", "", x[-1]) if x[-1][:1].isupper() is False else x[-1].split(":")[-1].strip()[:40] for x in held).most_common(8))
