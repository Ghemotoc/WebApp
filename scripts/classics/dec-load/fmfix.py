"""Put back the front-matter and summary paragraphs the edge cuts lost, in the books the coordinator approved
(28 Dec 2026, 17:40 UTC). Each paragraph goes where the source prints it: just before the text that follows it there.
The old text stays letter for letter."""
import re, sys, os, csv, glob, json, gzip, collections
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D)
sys.path.insert(0, os.path.expanduser("~/Ghemotoc/classics-bulk-dec/scripts/classics/dec-load"))
import merged, pg_text
st = {r["classic_id"]: r for r in csv.DictReader(open(os.path.expanduser("~/Ghemotoc/classics-bulk-dec/scripts/classics/status/classics-status.csv"), encoding="utf-8"))}
APPROVED = {
 "argument": ["en-dec-the-odysseys-of-homer-together-with-the-shorter-poems", "en-dec-four-plays-of-aeschylus",
              "fr-dec-principes-de-la-philosophie-de-lhistoire", "en-dec-institutes-of-the-christian-religion", "en-dec-the-philoctetes-of-sophocles"],
 "dedication": ["en-dec-four-plays-of-aeschylus", "en-dec-eugenics-and-other-evils",
                "en-dec-the-valley-of-eyes-unseen", "en-dec-senecas-morals-of-a-happy-life-benefits-anger-and-clemency"],
 "synopsis": ["en-dec-the-consolation-of-philosophy"],
 "persons": ["en-dec-boris-godunov-a-drama-in-verse"],
 "after a heading": ["en-dec-the-first-four-books-of-xenophons-anabasis", "en-dec-the-iliad-2", "en-dec-the-iliad", "en-dec-the-odyssey-of-homer",
                     "en-dec-the-odyssey", "en-dec-bulfinchs-mythology", "en-dec-elements-of-morals", "en-dec-the-philoctetes-of-sophocles",
                     "en-dec-the-temple-of-nature-or-the-origin-of-society-a-poem-with-ph", "en-dec-the-story-of-the-odyssey"]}
ex = json.load(open(os.path.join(D, "fmscan-ex.json")))
# approved after the table (coordinator 28 Dec 2026, 18:10 UTC): L'Estrange's two pieces, Sheridan's dedication letter
EXTRA = [("dedication", "en-dec-senecas-morals-of-a-happy-life-benefits-anger-and-clemency", "OF SENECA’S WRITINGS.", "It appears that our author had among the ancients"),
         ("dedication", "en-dec-senecas-morals-of-a-happy-life-benefits-anger-and-clemency", "SENECA’S LIFE AND DEATH.", "It has been an ancient custom to record the actions"),
         ("after a heading", "en-dec-the-philoctetes-of-sophocles", "Madam,", "With great Submission I present and dedicate")]
for kind, i, h, p in EXTRA: ex[kind].append([i, h, p])
ids = sorted({i for v in APPROVED.values() for i in v})
m = merged.merged(ids)
import unicodedata
def N(s):
    s = s.lower().replace("æ", "ae").replace("œ", "oe").replace("[footnote", "[")
    s = re.sub(r"\[[^\]]{0,80}\]", "", s)
    s = "".join(ch for ch in unicodedata.normalize("NFKD", s) if not unicodedata.combining(ch))
    return re.sub(r"[\W_\d]+", "", s)
rows, origs, log, INS = [], [], {}, {}
# a new section's heading ends the lost one ("OF SENECA'S WRITINGS."); a name under a quoted verse does not
STOPHEAD = re.compile(r"^[^a-z\n]{3,60}$")
for i in ids:
    n = re.search(r"(\d+)\D*$", st[i]["source_url"]).group(1)
    t = open(glob.glob(os.path.expanduser(f"~/Ghemotoc/dec-raw/*/pg/{n}.txt"))[0], encoding="utf-8", errors="replace").read().replace("\r\n", "\n").replace("\r", "\n")
    t = t[t.find("*** START"):]
    raw = [p for p in re.split(r"\n\s*\n", t) if p.strip()]
    chs = [dict(c) for c in m[i]["chapters"]]; orig = [dict(c) for c in chs]
    L = log[i] = []
    OLDTEXT = N(" ".join(c["title"] + " " + c["body"] for c in orig)); DONE = set()
    ALLBODY = "\n".join(c["body"] for c in orig); BODYTEXT = N(ALLBODY); TITLES = "\n".join(c["title"] for c in orig)
    want = [(k, h, p) for k, v in APPROVED.items() if i in v for (j, h, p) in ex[k] if j == i]
    def srcpos(e):
        key0 = N(e[2])[:40]
        return next((k for k in range(1, len(raw)) if N(raw[k]).startswith(key0)), 10**9)
    want.sort(key=srcpos)
    for kind, h, p0 in want:
        key0 = N(p0)[:40]
        ks = [k for k in range(1, len(raw) - 1) if N(raw[k]).startswith(key0) and raw[k - 1].strip()[:30] == h.strip()[:30]]
        if not ks: L.append(("source place not found", h, p0[:40])); continue
        for k in ks:
            if k in DONE or N(raw[k])[:80] in OLDTEXT: continue
            # the lost section: its paragraphs up to the first one our text has (a heading such as BOOK I. counts)
            run, j = [], k
            while j < len(raw) and j < k + 40:
                p = raw[j]; n_ = N(p)
                if p.strip().startswith(("[Illustration", "*The list of Dramatis Personae")) or set(p.strip()) <= set("-*= "): j += 1; continue
                if j > k and n_ and (n_[:50] in OLDTEXT if len(n_) >= 25 else re.search(r"(?m)^(#+ )?" + re.escape(pg_text.block_markdown([p.strip()]).strip()) + r"\s*$", ALLBODY + "\n" + TITLES)):
                    break
                if j > k and STOPHEAD.match(p.strip()) and p.strip() not in ("ROSCOMMON.", "THOMAS SHERIDAN."): break
                run.append(j); j += 1
            # the first long paragraph after it that our text has, once, is the anchor
            anc = next((q for q in range(j, min(len(raw), j + 60)) if len(N(raw[q])) >= 40 and N(raw[q])[:50] in BODYTEXT), None)
            if anc is None: L.append(("no text after", raw[k][:50])); continue
            key = N(raw[anc])[:50]
            hit = [x for x, c in enumerate(orig) if key in N(c["body"])]
            if len(hit) != 1: L.append(("not placed (contents or twice)", len(hit), raw[k][:50].replace("\n", " "))); continue
            x = hit[0]; c = chs[x]; b = c["body"]
            first = re.sub(r"\s+", " ", re.sub(r"[_*\[\]]", " ", raw[anc])).split()[:4]
            mm = re.search(r"[\s\\_*\[\]]+".join(map(re.escape, first)), b)
            if not mm and key in N(b[:600]): mm = re.match(r"", b)
            if not mm: L.append(("no exact start", raw[k][:50])); continue
            pos = mm.start()
            # a mark that opens the anchor paragraph ("\\1." or "*") belongs to it
            while pos > 0 and b[pos - 1] in "\\*_" and (pos == 1 or b[pos - 2] == "\n"): pos -= 1
            if pos and b[pos - 1] != "\n": L.append(("anchor inside a paragraph", raw[k][:50])); continue
            # step back over the paragraphs that stand just before the anchor in our text as they do in the source
            q = anc - 1
            while q >= j:
                st_ = b.rfind("\n\n", 0, max(0, pos - 2)); st_ = st_ + 2 if st_ >= 0 else 0
                bp = b[st_:pos].strip()
                ok = N(bp) == N(raw[q]) or (bp.startswith("#") and N(raw[q]) and N(bp).endswith(N(raw[q])))
                if pos == 0 or not ok or not N(raw[q]): break
                pos = st_; q -= 1
            # a chapter summary is prose set in from the margin: one flowing paragraph, not verse lines
            def lay(p):
                ls = [l for l in p.split("\n") if l.strip()]
                prose = len(ls) > 1 and sum(len(l.strip()) for l in ls) / len(ls) >= 50
                return pg_text.block_markdown([" ".join(l.strip() for l in ls)] if kind in ("after a heading", "synopsis") and prose else ls)
            text = "\n\n".join(lay(raw[q]) for q in run)
            ins = text + "\n\n"
            if kind != "after a heading":
                head = pg_text.block_markdown([raw[k - 1].strip().rstrip("*")])
                if not re.search(r"(?:^|\n)(#+ )?" + re.escape(head.strip()) + r"\s*$", b[:pos]): ins = head + "\n\n" + ins
            # Chapman: the chapter was titled by its second argument; it takes the book's own heading and the
            # second argument's heading goes back into the text, where the source prints it
            if c["title"].strip() == "ANOTHER ARGUMENT" and kind == "argument" and re.search(r"BOOK OF HOMER", raw[k - 2]):
                ins += "ANOTHER ARGUMENT\n\n"; L.append(("retitled", x + 1, c["title"], raw[k - 2].strip())); c["title"] = raw[k - 2].strip()
            c["body"] = b[:pos] + ins + b[pos:]
            DONE.update(run)
            for qq in INS.get((i, x), []):
                if qq[0] >= pos: qq[0] += len(ins)
            INS.setdefault((i, x), []).append([pos, ins])
            L.append(("put back", kind, x + 1, c["title"][:30], pos, len(run), raw[k][:60].replace("\n", " ")))
    if chs != orig:
        r = dict(m[i]["row"]); r["chapters"] = chs; rows.append(r)
        o = dict(m[i]["row"]); o["chapters"] = orig; origs.append(o)
R = os.path.expanduser("~/Ghemotoc/dec-raw/repairs/")
# letter for letter: each new chapter with the insertions taken out is the old one
def check(new, old):
    a, b = 0, 0; s = difflib.SequenceMatcher(None, old, new, autojunk=False)
    return all(tag == "insert" or tag == "equal" for tag, *_ in s.get_opcodes())
import difflib
for r, o in zip(rows, origs):
    for x, (c, oc) in enumerate(zip(r["chapters"], o["chapters"])):
        assert c["title"] == oc["title"] or oc["title"] == "ANOTHER ARGUMENT"
        b = c["body"]
        for p, t in sorted(INS.get((r["id"], x), []), reverse=True):
            assert b[p:p + len(t)] == t; b = b[:p] + b[p + len(t):]
        assert b == oc["body"], (r["id"], c["title"])
# Calvin's own preface of 1559 (coordinator 28 Dec 2026, 18:27 UTC): a chapter of its own before the Dedication
CALVIN = "en-dec-institutes-of-the-christian-religion"
for r, o in zip(rows, origs):
    if r["id"] != CALVIN: continue
    t = open(os.path.expanduser("~/Ghemotoc/dec-raw/raw/pg/45001.txt"), encoding="utf-8").read().replace("\r\n", "\n")
    a = t.index("THE AUTHOR’S PREFACE TO AN EDITION PUBLISHED IN THE YEAR 1559"); a = t.index("\n\n", a) + 2
    b = t.index("GENEVA, _1st August, 1559_.", a) + len("GENEVA, _1st August, 1559_.")
    body = "\n\n".join(pg_text.block_markdown([l for l in p.split("\n") if l.strip()]) for p in re.split(r"\n\s*\n", t[a:b]) if p.strip())
    assert r["chapters"][0]["title"].startswith("DEDICATION"), r["chapters"][0]["title"]
    extra = {k: v for k, v in r["chapters"][0].items() if k not in ("title", "body", "kind")}
    r["chapters"] = [{**extra, "title": "The Author’s Preface to an Edition Published in the Year 1559", "body": body}] + r["chapters"]
    r["chapter_total"] = len(r["chapters"]); CALVIN_WORDS = len(body.split())
    log[CALVIN].append(("put back", "author's preface", 0, "new chapter before DEDICATION", 0, body.count("\n\n") + 1, body[:60]))
for name, rr in (("works-fmfix.jsonl.gz", rows), ("works-fmfix-orig.jsonl.gz", origs)):
    with gzip.open(R + name, "wt", encoding="utf-8") as f: f.write("".join(json.dumps(r, ensure_ascii=False) + "\n" for r in rr))
json.dump(log, open(R + "fmfix-log.json", "w"), ensure_ascii=False, indent=1)
tot = 0
for i, L in log.items():
    c = collections.Counter(x[0] for x in L); tot += sum(x[5] for x in L if x[0] == "put back"); print(f"{i[7:55]:48s} {dict(c)}")
print("paragraphs put back", tot, "in", len(rows), "books; old text kept letter for letter")
