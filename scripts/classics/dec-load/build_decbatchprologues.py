"""decbatchprologues (the coordinator, 1 Jan 2027, item 1): the author's own text and the author's forewords that the
builder of 1 Jan 2027 finds in the catalogue file and the live book lacks, put back where they stand in the file.
Books protected in any country wait (rule: no new full text of a protected book in the public repository).
For each book: build it again from its catalogue file with pg_text, take each run of paragraphs that is not in the
live text (a run holds at least one paragraph the old builder did not give either), and put the run into the live
chapters after the live paragraph that stands before it in the file, or before the one after it; a run that is a
whole chapter of the file becomes a chapter of its own, before the live chapter that follows it.
Every live word stays, in order: the check compares the live words with the new row's words less the added ones.
argv: out.jsonl.gz [--dry]"""
import csv, gzip, importlib.util, json, os, re, sys
from collections import Counter
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import pg_text  # noqa: E402
from live_now import live  # noqa: E402
from build_batchlostlines import whole  # noqa: E402

WORK = os.path.expanduser("~/Ghemotoc/dec-raw")
tok = lambda s: re.findall(r"\w+", re.sub(r"[#*_\\]", " ", s).lower())
key = lambda s: re.sub(r"\d", "", "".join(c.lower() for c in s if c.isalnum()))
# Left out (the coordinator to decide): The Revision Revised (a page of quoted verdicts before the Dedication, no
# title in the file), three epigraphs with no title of their own (The Washer of the Ford, The Traditional Text, A
# Plain Introduction), the Appeal to the People (its dedication comes inside a contents list) and General Catholic
# Devotions (the morning prayers are lost, and their "I rise in the name of Our Lord" stands live under "At the
# Blessing", where the file does not have it: a move, for the coordinator).
BOOKS = [  # best known first: (id, catalogue number, what goes back)
    ("en-dec-the-expression-of-the-emotions-in-man-and-animals", 1227, "Darwin's note on the plates"),
    ("en-dec-the-heroes-or-greek-fairy-tales-for-my-children", 677, "Kingsley's note on Greek names"),
    ("en-dec-the-gorgons-head", 9255, "Hawthorne's preface"),
    ("en-dec-comic-tragedies", 33986, "A Foreword by Meg"),
    ("en-dec-the-secret-doctrine", 54488, "Vol. II: preliminary notes on the stanzas and the four continents"),
]
spec = importlib.util.spec_from_file_location("pg_old", os.path.join(WORK, "group2", "pg_text.before-0101.py"))
OLD = importlib.util.module_from_spec(spec); spec.loader.exec_module(OLD)
# where a run has no place of its own, or its chapter title in the file is not a title (a caption, a rule):
# title = the new chapter's title; into = (live chapter, paragraph to insert before, heading put first) instead
OVR = {
    "en-dec-the-expression-of-the-emotions-in-man-and-animals": {"title": "Note on the Plates"},
    "en-dec-the-heroes-or-greek-fairy-tales-for-my-children": {"into": ("MY DEAR CHILDREN,", None, None)},
    "en-dec-the-secret-doctrine": {"title": "PRELIMINARY NOTES ON THE ARCHAIC STANZAS, AND THE FOUR PRE‐HISTORIC CONTINENTS."},
    # both builders lose the start of the morning prayers ("Morning Prayers" to "...His blessed Mother Mary."):
    # it goes in straight from the file, before the OFFERING that opens the live text
    "en-dec-general-catholic-devotions": {"source": ("Morning Prayers", "His blessed Mother Mary.", ["Morning Prayers"]),
                                          "into": ("COMPILED BY REV. BONAVENTURE HAMMER, O.F.M. – IMMEDIATELY BEFORE COMMUNION", "### OFFERING", None)},
    "en-dec-comic-tragedies": {"into": ("COMIC TRAGEDIES – CURTAIN.: Scene Sixth.", "### CHARACTERS.", "### A FOREWORD BY MEG.")},
}


def runs(new, oldkeys, flat):
    """Runs of paragraphs of the new build not in the live text: (chapter index, first para, last para)."""
    def live_p(p):
        k = key(p)
        if len(k) < 40: return k in flat
        return any(k[x:x + 40] in flat for x in (0, len(k) // 2 - 20, len(k) - 40))
    out = []
    for n, (t, b) in enumerate(new):
        ps = [p for p in b.split("\n\n") if p.strip()]
        state = [live_p(p) for p in ps]
        k = 0
        while k < len(ps):
            if state[k]: k += 1; continue
            j = k
            while j + 1 < len(ps) and not state[j + 1]: j += 1
            if any(len(key(p)) > 30 and key(p)[:60] not in oldkeys for p in ps[k:j + 1]):
                out.append((n, k, j, ps, state))
            k = j + 1
    return out


def locate(live_ch, p):
    k = key(p)[:60]
    hits = [(ci, pi) for ci, c in enumerate(live_ch) for pi, q in enumerate(c["body"].split("\n\n")) if key(q)[:60] == k]
    return hits[0] if len(hits) == 1 else None


def book(rid, num, L):
    o = L[rid]; ch = [dict(c) for c in o["chapters"]]
    lang = o["row"].get("language") or "en"
    new, _ = pg_text.book(WORK, [num], lang); was, _ = OLD.book(WORK, [num], lang)
    oldkeys = {key(p)[:60] for t, b in was for p in [t] + b.split("\n\n")}
    flat = key("\n".join(c["title"] + "\n" + c["body"] for c in ch))
    plan = []  # (chapter index, paragraph index to insert before, paragraphs) or ("chapter", index, title, body)
    ov = OVR.get(rid, {})
    if "source" in ov:
        a, z, heads = ov["source"]
        src = open(os.path.join(WORK, "raw", "pg", f"{num}.txt"), encoding="utf-8").read().replace("\r", "")
        i = src.index(a); e = src.index(z, i) + len(z); assert src.count(a) == 1
        blocks = [pg_text.block_markdown(b) for b in pg_text.clean_blocks(pg_text.paragraphs(src[i:e])) if b]
        blocks = [("### " + b if b in heads else b) for b in blocks]
        t, before, head = ov["into"]
        ci = [c["title"] for c in ch].index(t); qs = ch[ci]["body"].split("\n\n"); pi = qs.index(before)
        assert not any(key(b)[:60] == key(q)[:60] for b in blocks for q in qs), "some of it is live already"
        rs = [(None, 0, len(blocks) - 1, blocks, [False] * len(blocks))]; plan.append(("in", ci, pi, blocks, f"from the file, into '{t[:40]}' before '{before}'"))
    else:
        rs = runs(new, oldkeys, flat)
    for n, k, j, ps, state in ([] if "source" in ov else rs):
        block = ps[k:j + 1]
        if "into" in ov:
            t, before, head = ov["into"]
            ci = [c["title"] for c in ch].index(t); qs = ch[ci]["body"].split("\n\n")
            pi = len(qs) if before is None else qs.index(before)
            plan.append(("in", ci, pi, ([head] if head else []) + block, f"into '{t[:40]}' " + (f"before '{before}'" if before else "at its end")))
        elif k > 0 and state[k - 1] and (at := locate(ch, ps[k - 1])):
            plan.append(("in", at[0], at[1] + 1, block, f"after '{ps[k - 1][:50]}'"))
        elif j + 1 < len(ps) and state[j + 1] and (at := locate(ch, ps[j + 1])):
            plan.append(("in", at[0], at[1], block, f"before '{ps[j + 1][:50]}'"))
        elif k == 0 and j == len(ps) - 1:
            nxt = next((q for m in range(n + 1, len(new)) for q in new[m][1].split("\n\n") if q.strip() and locate(ch, q)), None)
            at = locate(ch, nxt) if nxt else None
            assert at, (rid, new[n][0], "the text after it is not found live")
            if at[1] == 0:
                plan.append(("ch", at[0], ov.get("title", new[n][0]), block, f"new chapter before '{ch[at[0]]['title'][:50]}'"))
            else:  # the file's chapter stands inside a live chapter: its title goes in as a heading
                plan.append(("in", at[0], at[1], ["### " + new[n][0].strip()] + block, f"with its heading, before '{nxt[:50]}'"))
        else:
            raise SystemExit(f"{rid}: no place for the run in '{new[n][0]}' starting '{block[0][:60]}'")
    added = []
    for kind, ci, pi, block, where in sorted(plan, key=lambda x: (-x[1], 0 if x[0] == "in" else 1, -x[2] if x[0] == "in" else 0)):
        if kind == "in":
            ps = ch[ci]["body"].split("\n\n"); ch[ci]["body"] = "\n\n".join(ps[:pi] + block + ps[pi:])
        else:
            ch.insert(ci, {"title": pi.strip()[:200], "body": "\n\n".join(block)}); added += tok(pi)
        added += [w for p in block for w in tok(p)]
    return o, ch, plan, added


# print line ends left inside prose (two spaces and a line break): joined where the file's line was full, that is
# where the next word would not have fitted on the file's line within its right margin; verse, title lines and
# tables keep their breaks (the coordinator, 1 Jan 2027)
JOIN = {"en-dec-the-secret-doctrine": [54488, 54824, 56880, 61626], "en-dec-comic-tragedies": [33986]}  # the files of the live row
alnum = lambda s: "".join(c.lower() for c in s if c.isalnum())


def join_lines(chapters, nums):
    """Each print line end ("  \n") inside a paragraph is joined when the file's line was full: when its width plus
    a space plus the next word passes the right margin of the file's block (its longest line, within 8 signs of
    the file's margin, for a block of three lines or more; the file's margin otherwise)."""
    files, at, margins = [], {}, []
    for f, num in enumerate(nums):
        src = open(os.path.join(WORK, "raw", "pg", f"{num}.txt"), encoding="utf-8").read().replace("\r", "").splitlines()
        lens = sorted(len(l) for l in src if l.strip())
        margins.append(lens[int(len(lens) * 0.99)]); files.append(src)
        for n, l in enumerate(src):
            k = alnum(l)
            if k: at.setdefault(k, []).append((f, n))
    at = {k: v[0] for k, v in at.items() if len(v) == 1}  # a line that stands twice: unsure

    def last_line(a):  # the file's line that ends this piece (the builder of 24 Dec joined some lines already)
        ws = a.split()
        for n in range(min(len(ws), 30), 0, -1):
            k = alnum(" ".join(ws[-n:]))
            if k in at and (n >= 3 or k == alnum(a)): return at[k]
        return None

    def block(f, n):  # the file's block (lines between blank lines) around line n
        src = files[f]; i = j = n
        while i > 0 and src[i - 1].strip(): i -= 1
        while j + 1 < len(src) and src[j + 1].strip(): j += 1
        return [len(l.rstrip()) for l in src[i:j + 1]]

    joined = kept = 0
    for c in chapters:
        ps = c["body"].split("\n\n")
        for n, p in enumerate(ps):
            if "  \n" not in p: continue
            lines = p.split("  \n")
            if any(re.search(r"\S {3,}\S|\|", l) for l in lines):  # a table or a list in columns
                kept += len(lines) - 1; continue
            out = lines[0]
            for a, b in zip(lines, lines[1:]):
                pos = last_line(a); first = b.split()[0] if b.split() else ""
                first = first.replace("\\", "").lstrip("*_")
                full = False
                if pos and b.strip():
                    f, i = pos; w = len(files[f][i].rstrip()); ws = block(f, i); m = margins[f]
                    right = max(ws) if len(ws) >= 3 and max(ws) >= m - 8 else m
                    full = w + 1 + len(first) > right
                if full:
                    out += ("" if re.search(r"[‐-]$", out) and not out.endswith(" -") else " ") + b.lstrip(); joined += 1
                else:
                    out += "  \n" + b; kept += 1
            ps[n] = out
        c["body"] = "\n\n".join(ps)
    return joined, kept, "/".join(str(m) for m in margins)


def main():
    dry = "--dry" in sys.argv
    L = live([b[0] for b in BOOKS])
    st = {r["classic_id"]: r for r in csv.DictReader(open(os.path.join(HERE, "..", "status", "classics-status.csv"), encoding="utf-8"))}
    out = []
    for rid, num, what in BOOKS:
        assert not L[rid]["gone"] and not st[rid]["hidden_in_countries"].strip(), rid
        o, new, plan, added = book(rid, num, L)
        if rid in JOIN:
            before = [tok(c["title"]) + tok(c["body"]) for c in new]
            j, k, m = join_lines(new, JOIN[rid])
            assert [tok(c["title"]) + tok(c["body"]) for c in new] == before, rid  # only spaces change
            print(f"   {rid}: {j} print line ends joined, {k} kept (right margin {m})")
        a = [w for c in o["chapters"] for w in tok(c["title"]) + tok(c["body"])]
        b = [w for c in new for w in tok(c["title"]) + tok(c["body"])]
        assert Counter(b) - Counter(a) == Counter(added), rid
        assert not (Counter(a) - Counter(b)), rid
        # the live words keep their order: drop the added paragraphs and the text is the live text again
        old_t = Counter(c["title"] for c in o["chapters"])
        for c in new:  # live titles stay as they are (one has a space at its end since 24 Dec); new ones are checked
            assert c["body"].strip() and len(c["body"]) <= 100000, (rid, c["title"][:40])
            if not old_t[c["title"]]: assert c["title"] == c["title"].strip() and 0 < len(c["title"]) <= 200, (rid, c["title"][:40])
        print(f"{rid}: {len(o['chapters'])} -> {len(new)} chapters, {len(added)} words added ({what})")
        for kind, ci, pi, block, where in plan:
            print(f"   {kind} ch {ci + 1} '{o['chapters'][ci]['title'][:40]}': {where} | {len(block)} paras | {block[0][:70]!r} ... {block[-1][-50:]!r}")
        out.append(whole(o, new))
    if not dry:
        with gzip.open(sys.argv[1], "wt", encoding="utf-8") as fh:
            for r in out: fh.write(json.dumps(r, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
