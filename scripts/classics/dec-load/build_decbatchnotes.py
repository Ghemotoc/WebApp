"""decbatchnotes (the coordinator, 1 Jan 2027, item 2): translator's notes that the live text still marks (kinds a
and b of the notes check: the marks stand in the text, and the notes are lost, all of them or some) put back from
the book's catalogue file, where the file has them; small, best-known books first, one book in each part.
Only note paragraphs go in: a paragraph of the new build not in the live text that opens with a note mark
("[Footnote 3: ...", "3 ...", "[3] ...", "(3) ..."), or a notes heading; each goes after the live paragraph that
stands before it in the file. Every live word stays, in order (checked as for decbatchprologues).
Also, as a repair of its own (the coordinator, 1 Jan 2027): General Catholic Devotions gets its lost morning prayers
back from the file, and its line "I rise in the name of Our Lord Jesus Christ ..." moves from under "At the
Blessing", where the file does not have it, to the morning prayers, where the file has it.
argv: out.jsonl.gz [--dry] [--show id]"""
import gzip, json, os, re, sys
from collections import Counter
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import pg_text  # noqa: E402
from live_now import live  # noqa: E402
from build_batchlostlines import whole  # noqa: E402
import notes_checks  # noqa: E402
from build_decbatchprologues import key, tok, WORK  # noqa: E402

BOOKS = [  # (id, catalogue numbers, the translator whose notes they are, the layout of the notes)
    ("en-dec-the-apology", [1171], "Dakyns"),
    ("en-dec-the-memorabilia", [1177], "Dakyns", "paren"),
    ("en-dec-hiero", [1175], "Dakyns", "paren"),
    ("en-dec-on-revenues", [1179], "Dakyns", "paren"),
    ("en-dec-the-polity-of-the-athenians-and-the-lacedaemonians", [1178], "Dakyns", "paren"),
    ("en-dec-the-sand-hills-of-jutland", [26491], "Bushby"),
]


STYLE = {  # the live layout of a note and its mark, and how the file gives its notes
    "bracket": (re.compile(r"^\\\[(\d+[a-z]?)\\\] (.*)$", re.S), re.compile(r"\\\[(\d+[a-z]?)\\\]"), "\\[{n}\\] {t}", "footnote"),
    "plain": (re.compile(r"^\\\[(\d+[a-z]?)\\\] (.*)$", re.S), re.compile(r"\\\[(\d+[a-z]?)\\\]"), "\\[{n}\\] {t}", "plain"),
    "list": (re.compile(r"^\\\[(\d+[a-z]?)\\\] (.*)$", re.S), re.compile(r"\\\[(\d+[a-z]?)\\\]"), "\\[{n}\\] {t}", "list"),
    "return": (re.compile(r"^\\\[(\d+[a-z]?)\\\] (.*)$", re.S), re.compile(r"\\\[(\d+[a-z]?)\\\]"), "\\[{n}\\] {t}", "return"),
    "paren": (re.compile(r"^\((\d+[a-z]?)\) (.*)$", re.S), re.compile(r"\((\d+[a-z]?)\)"), "({n}) {t}", "paren"),
}
FILE_NOTE = re.compile(r"^\\\[Footnote (\d+[a-z]?): (.*?)\\\]$", re.S)  # how the builder gives a file's note
LIVE_NOTE = re.compile(r"^\\\[(\d+[a-z]?)\\\] (.*)$", re.S)             # how the live books hold a note
MARK = re.compile(r"\\\[(\d+[a-z]?)\\\]")                                    # a note mark in the live text


KEYS = {}


def joined(lines):
    """Prose lines of a note as one line: a word broken at a hyphen at a line end is closed up (ill-proportioned)."""
    out = ""
    for l in lines:
        out = out + l if out.endswith("-") or not out else out + " " + l
    return out


def keyed(src):
    """The file as letters only, with each letter's place in the file: to find a live paragraph in it."""
    idx = [k for k, c in enumerate(src) if c.isalnum()]
    return "".join(src[k].lower() for k in idx), idx


def where(num, p):
    flat, idx = KEYS[num]; k = "".join(c.lower() for c in p if c.isalnum())[:60]
    at = flat.find(k) if len(k) >= 30 else -1
    return idx[at] if at >= 0 and flat.find(k, at + 1) < 0 else None


def file_notes(nums, kind="footnote"):
    """The file's "[Footnote 7: ...]" notes, read from the file itself (a note may hold brackets, verse and more
    than one paragraph): prose lines joined, verse lines (indented) kept as lines, paragraphs kept as lines."""
    out = {}
    for num in nums:
        src = pg_text.strip_catalogue(open(os.path.join(WORK, "raw", "pg", f"{num}.txt"), encoding="utf-8", errors="replace").read().replace("\r", ""))
        found, offs = [], {}
        KEYS[num] = keyed(src)
        if kind == "footnote":
            for m in re.finditer(r"\[Footnote (\d+[a-z]?):", src):
                depth, k = 1, m.end()
                while depth and k < len(src):
                    depth += {"[": 1, "]": -1}.get(src[k], 0); k += 1
                found.append((m.group(1), src[m.end():k - 1].strip("\n"))); offs[found[-1]] = m.start()
        elif kind == "plain":  # "[7] text" paragraphs at a line start
            for m in re.finditer(r"(?m)(?<=\n\n)\[(\d+[a-z]?)\] (.+(?:\n[ \t]*\S.*)*)", src):
                found.append((m.group(1), m.group(2))); offs[found[-1]] = m.start()
        elif kind == "list":  # "  [7] text" blocks under a FOOTNOTES heading (Cary)
            for m in re.finditer(r"(?m)(?<=\n\n)  \[(\d+[a-z]?)\] (.+(?:\n[ \t]*\S.*)*)", src):
                found.append((m.group(1), m.group(2))); offs[found[-1]] = m.start()
        elif kind == "return":  # "7 (return) [ text]" notes at the end of the book (Melmoth's Pliny)
            for m in re.finditer(r"(?<![\w\]])(\d+) \(return\) \[ ?", src):
                depth, k = 1, m.end()
                while depth and k < len(src):
                    depth += {"[": 1, "]": -1}.get(src[k], 0); k += 1
                found.append((m.group(1), src[m.end():k - 1].strip())); offs[found[-1]] = m.start()
        else:  # "(7) text" paragraphs, each to the next blank line
            for m in re.finditer(r"(?m)(?<=\n\n) \((\d+[a-z]?)\) (.+(?:\n[ \t]*\S.*)*)", src):  # a block that stands one space in
                found.append((m.group(1), m.group(2))); offs[found[-1]] = m.start()
        for n, body in found:
            paras = []
            for para in re.split(r"\n\s*\n", body):
                lines = [l for l in para.split("\n") if l.strip()]
                if not lines: continue
                verse = len(lines) > 1 and all(l.startswith("  ") for l in lines) and not all(l.startswith(" ") for l in [lines[0]] if False)
                text = "  \n".join(l.strip() for l in lines) if verse else joined(l.strip() for l in lines)
                paras.append(pg_text.italics(text) if hasattr(pg_text, "italics") else text)
            out.setdefault(n, []).append(("  \n".join(paras), num, offs[(n, body)]))
    return out


REJOINED = []
FAR = 8000  # a note stands within this many signs after its paragraph in the file, or it is not its note
DIST = []


def paren(rid, o, ch, fnotes, nums, LIVE_NOTE, MARK, FORM, num, pos_of):
    """Each note of the file goes after the live paragraph that stands last before it in the file, when that
    paragraph (or one of the two before it) marks the note's number and its live notes lack it."""
    text = []  # (place in the file, chapter, paragraph) of every live paragraph of the text
    chs = [c["body"].split("\n\n") for c in ch]
    for ci, ps in enumerate(chs):
        for k, p in enumerate(ps):
            if not LIVE_NOTE.match(p) and (q := pos_of(p)): text.append((q, ci, k))
    text.sort()
    import bisect
    add = {}  # (chapter, paragraph) -> [(number, note)]
    unplaced = []
    for n, v in fnotes.items():
        for t, f, off in v:
            at = bisect.bisect_left(text, ((nums.index(f), off), -1, -1)) - 1
            if at < 0: continue
            (q, ci, k) = text[at]
            if off - q[1] > FAR or q[0] != nums.index(f): continue
            ps = chs[ci]
            host = next((kk for kk in range(k, max(-1, k - 3), -1) if not LIVE_NOTE.match(ps[kk]) and n in MARK.findall(ps[kk])), None)
            if host is None: continue
            j = k + 1
            while j < len(ps) and LIVE_NOTE.match(ps[j]): j += 1
            held = {LIVE_NOTE.match(x).group(1) for x in ps[host + 1:j] if LIVE_NOTE.match(x)}
            if n in held or any(m == n for m, _ in add.get((ci, k), [])): continue
            add.setdefault((ci, k), []).append((n, FORM.format(n=n, t=t))); DIST.append(off - q[1])
    # the live notes that kept a print line end where the file's note is prose: the file's note, same words
    global REJOINED
    for ps in chs:
        for k, x in enumerate(ps):
            m = LIVE_NOTE.match(x)
            if not m or "  \n" not in x: continue
            same = [t for t, f, off in fnotes.get(m.group(1), []) if key(t) == key(m.group(2)) and "  \n" not in t]
            if same:
                ps[k] = FORM.format(n=m.group(1), t=same[0]); REJOINED.append(x)
    plan, added = [], []
    for (ci, k) in sorted(add, reverse=True):
        ps = chs[ci]; j = k + 1
        while j < len(ps) and LIVE_NOTE.match(ps[j]): j += 1
        notes = [(LIVE_NOTE.match(x).group(1), x) for x in ps[k + 1:j]]
        merged = sorted(notes + add[(ci, k)], key=lambda x: num(x[0]))
        ps[k + 1:j] = [x for _, x in merged]
        block = [x for _, x in add[(ci, k)]]; added += [w for x in block for w in tok(x)]
        plan.append((ci, k + 1, block))
    for ci, ps in enumerate(chs): ch[ci]["body"] = "\n\n".join(ps)
    have = {m for ps in chs for x in ps if LIVE_NOTE.match(x) for m in [LIVE_NOTE.match(x).group(1)]}
    marks = {m for ps in chs for x in ps if not LIVE_NOTE.match(x) for m in MARK.findall(x)}
    return o, ch, plan, added, sorted(marks - have, key=num)


def book(rid, nums, L, style="bracket"):
    """The notes the live text marks and lacks, from the file, in the live layout.
    "bracket" books hold their notes together ("\\[7\\] Or, ..."): a lost note goes among the live notes of the
    chapter in number order (a chapter with no live notes gets them at its end), the note of that number in the
    file's stretch of the chapter. "paren" books (Dakyns' Xenophon) hold each note right after the paragraph that
    marks it, and their numbers start again often: a lost note goes after its paragraph and that paragraph's live
    notes, in number order, and it is the first note of that number in the file after the paragraph."""
    o = L[rid]; ch = [dict(c) for c in o["chapters"]]
    LIVE_NOTE, MARK, FORM, kind = STYLE[style]
    fnotes = file_notes(nums, kind)
    num = lambda n: (int(re.match(r"\d+", n).group()), n)
    pos_of = lambda p: next(((nums.index(f), w) for f in nums if (w := where(f, p)) is not None), None)
    plan, added, unplaced = [], [], []
    if style == "paren":
        return paren(rid, o, ch, fnotes, nums, LIVE_NOTE, MARK, FORM, num, pos_of)
    for ci, c in enumerate(ch):
        ps = c["body"].split("\n\n")
        held = {LIVE_NOTE.match(p).group(1): k for k, p in enumerate(ps) if LIVE_NOTE.match(p)}
        marks = [m for p in ps if not LIVE_NOTE.match(p) for m in MARK.findall(p)]
        lost = [n for n in dict.fromkeys(marks) if n not in held and n in fnotes]
        pick = {}  # the file's note for each lost number: the only one, or where the file numbers again, the first after the mark
        for n in lost:
            if len(fnotes[n]) == 1: pick[n] = fnotes[n][0][0]; continue
            host = next(p for p in ps if not LIVE_NOTE.match(p) and n in MARK.findall(p))
            pos = pos_of(host)
            after = sorted((nums.index(f), off, t) for t, f, off in fnotes[n] if pos and (nums.index(f), off) > pos)
            if after: pick[n] = after[0][2]
            else: unplaced.append(n)
        lost = [n for n in lost if n in pick]
        if not lost: continue
        ins = {}
        for n in lost:
            before = [h for h in held if num(h) < num(n)]; after = [h for h in held if num(h) > num(n)]
            end = len(ps)
            while end > 1 and (re.fullmatch(r"\*[^*\n]{1,80}\*", ps[end - 1].strip())  # the next story's title closes some chapters
                               or re.fullmatch(r"[IVXLCDM]+ -- [^\n]{1,80}", ps[end - 1].strip())): end -= 1  # or the next letter's
            if style == "return": before = after = []  # Pliny: the few live notes stand loose in the text; the lost ones go at the end
            at = held[max(before, key=num)] + 1 if before else held[min(after, key=num)] if after else end
            ins.setdefault(at, []).append(n)
        for at in sorted(ins, reverse=True):
            block = [FORM.format(n=n, t=pick[n]) for n in sorted(ins[at], key=num)]
            ps[at:at] = block; added += [w for p in block for w in tok(p)]
            plan.append((ci, at, block))
        c["body"] = "\n\n".join(ps)
    skipped = sorted(set(unplaced + [n for c in o["chapters"] for p in c["body"].split("\n\n") if not LIVE_NOTE.match(p)
                                     for n in MARK.findall(p) if n not in fnotes]), key=num)
    return o, ch, plan, added, skipped


def check(o, new, added, moved=()):
    a = [w for c in o["chapters"] for w in tok(c["title"]) + tok(c["body"])]
    b = [w for c in new for w in tok(c["title"]) + tok(c["body"])]
    assert Counter(b) - Counter(a) == Counter(added), o["row"]["id"]
    assert not (Counter(a) - Counter(b)), o["row"]["id"]
    if not moved:
        it = iter(b); assert all(w in it for w in a), (o["row"]["id"], "a live word moved")
    for c in new: assert c["body"].strip() and len(c["body"]) <= 100000, (o["row"]["id"], c["title"][:40])


def devotions(L):
    """General Catholic Devotions: the morning prayers from the file, and the one line moved to its place."""
    rid = "en-dec-general-catholic-devotions"; o = L[rid]; ch = [dict(c) for c in o["chapters"]]
    src = open(os.path.join(WORK, "raw", "pg", "33676.txt"), encoding="utf-8").read().replace("\r", "")
    a, z = "Morning Prayers", "His blessed Mother Mary."
    i = src.index(a); e = src.index(z, i) + len(z); assert src.count("\n" + a + "\n") == 1
    blocks = [pg_text.block_markdown(b) for b in pg_text.clean_blocks(pg_text.paragraphs(src[i:e])) if b]
    blocks = [("### " + b if b == a else b) for b in blocks]
    RISE = "I rise in the name of Our Lord Jesus Christ"
    assert sum(b.startswith(RISE) for b in blocks) == 1
    # the misplaced line: under "At the Blessing", after "BLESS me, O Lord ...", before "At the Last Gospel"
    where = [(ci, pi) for ci, c in enumerate(ch) for pi, p in enumerate(c["body"].split("\n\n")) if p.startswith(RISE)]
    assert len(where) == 1, where
    ci, pi = where[0]; ps = ch[ci]["body"].split("\n\n")
    assert ps[pi - 2] == "At the Blessing" and ps[pi - 1].startswith("BLESS me, O Lord") and ps[pi + 1] == "At the Last Gospel", ps[pi - 2:pi + 2]
    line = ps.pop(pi); ch[ci]["body"] = "\n\n".join(ps)
    assert key(line) == key(next(b for b in blocks if b.startswith(RISE))), "the live line differs from the file's"
    # the morning prayers go before the OFFERING that opens the live text
    t = "COMPILED BY REV. BONAVENTURE HAMMER, O.F.M. – IMMEDIATELY BEFORE COMMUNION"
    c0 = [c["title"] for c in ch].index(t); qs = ch[c0]["body"].split("\n\n"); assert qs[0] == "### OFFERING", qs[0]
    assert not any(key(b)[:60] == key(q)[:60] for b in blocks for q in qs if not b.startswith(RISE))
    ch[c0]["body"] = "\n\n".join(blocks + qs)
    added = [w for b in blocks if not b.startswith(RISE) for w in tok(b)]
    check(o, ch, added, moved=(RISE,))
    # apart from the moved line, the live words keep their order
    rest = lambda chs: [w for c in chs for w in tok(c["title"]) + tok(c["body"].replace(line, ""))]
    it = iter(rest(ch)); assert all(w in it for w in rest(o["chapters"]))
    return o, ch, blocks, (ci, pi, line)


PROLOGUES = os.path.expanduser("~/Ghemotoc/dec-raw/wt-push/content/classics/bulk-2026-11/works-decbatchprologues.jsonl.gz")


def verses(num, first, last):
    """The file's lines from the one that starts with first to the one that ends with last, as paragraphs."""
    src = open(os.path.join(WORK, "raw", "pg", f"{num}.txt"), encoding="utf-8").read().replace("\r", "").split("\n")
    a = [k for k, l in enumerate(src) if l.startswith(first)]; assert len(a) == 1, (num, first, a)
    b = next(k for k in range(a[0], len(src)) if src[k].rstrip().endswith(last))
    out, cur = [], []
    for l in src[a[0]:b + 1] + [""]:
        if l.strip(): cur.append(l)
        elif cur:
            # a compound split at a line end stays one word (Âdi‐Nidâna), as the joined text does
            for k in range(len(cur) - 1):
                if cur[k].rstrip().endswith("‐"): cur[k + 1] = cur[k].rstrip() + cur[k + 1].lstrip(); cur[k] = ""
            out.append(pg_text.block_markdown([x for x in cur if x])); cur = []
    return out


def doctrine():
    """The Secret Doctrine (coordinator, 1 Jan 2027): two verses missing above their commentary, author's text.
    Built on the book as decbatchprologues leaves it, so this row loads after that pack."""
    rid = "en-dec-the-secret-doctrine"
    o = next(r for r in (json.loads(l) for l in gzip.open(PROLOGUES, "rt", encoding="utf-8")) if r["id"] == rid)
    o = {"row": {k: v for k, v in o.items() if k not in ("chapters", "moves_from", "moves_md5")}, "chapters": o["chapters"], "gone": False}
    ch = [dict(c) for c in o["chapters"]]
    add = [("2. LEARN WHAT WE, WHO DESCEND FROM THE PRIMORDIAL SEVEN", "III. THE “FORMLESS SQUARE”.(171)",
            "becomes the Whirlwind and sets them into rotation.*(168)", verses(54824, "5. THE OI‐HA‐HOU, WHICH IS DARKNESS", "NINE.(170)")),
           ("46. ALL HOLY SAVED, THE UNHOLY DESTROYED.", "49. ... THE SERPENTS WHO RE‐DESCENDED",
            "The nature of the first Instructors and Civilizers of mankind.", verses(54488, "47. FEW(784) REMAINED.", "FIRST DIVINE KINGS."))]
    plan = []
    for title, nxt, end, block in add:
        i = [k for k, c in enumerate(ch) if c["title"].startswith(title)]; assert len(i) == 1, (title, i); i = i[0]
        assert ch[i + 1]["title"].startswith(nxt), ch[i + 1]["title"][:60]
        assert ch[i]["body"].rstrip().endswith(end), ch[i]["body"][-80:]
        ch[i]["body"] = ch[i]["body"].rstrip() + "\n\n" + "\n\n".join(block); plan.append((i, block))
    return o, ch, plan


def main():
    dry = "--dry" in sys.argv; show = sys.argv[sys.argv.index("--show") + 1] if "--show" in sys.argv else None
    L = live([b[0] for b in BOOKS] + ["en-dec-general-catholic-devotions"])
    out = []
    for rid, nums, who, *style in BOOKS:
        assert not L[rid]["gone"], rid
        o, new, plan, added, skipped = book(rid, nums, L, *style)
        check(o, new, added)
        if REJOINED: print(f"   live notes with print line ends joined from the file: {len(REJOINED)}"); REJOINED.clear()
        if DIST: print(f"   distance paragraph to note: max {max(DIST)}, over 3000: {sum(d > 3000 for d in DIST)} of {len(DIST)}"); DIST.clear()
        print(f"{rid}: {len(added)} words of {who}'s notes in {sum(len(b) for _, _, b in plan)} paragraphs, "
              f"{len(plan)} places; " + ("numbers marked somewhere with no note anywhere: " if len(style) else "marks with no note in the file: ") + f"{skipped[:12]}")
        if show == rid:
            for ci, pi, block in plan:
                ps = o["chapters"][ci]["body"].split("\n\n")
                print(f"  -- ch {ci + 1} '{o['chapters'][ci]['title'][:40]}' after: {ps[pi - 1][-80:]!r}" if pi else f"  -- ch {ci + 1} at its start")
                for p in block: print("     +", repr(p[:160]))
        notes_checks.stop(rid, o["chapters"], new, notes_checks.pg_source(nums))
        out.append(whole(o, new))
    o, new, blocks, moved = devotions(L)
    print(f"en-dec-general-catholic-devotions: morning prayers back ({len(blocks)} paragraphs), one line moved from "
          f"chapter {moved[0] + 1} paragraph {moved[1] + 1}")
    out.append(whole(o, new))
    o, new, plan = doctrine()
    added = [w for _, b in plan for p in b for w in tok(p)]
    check(o, new, added)
    print(f"en-dec-the-secret-doctrine: {len(added)} words of two verses back, on top of decbatchprologues")
    for i, b in plan:
        print(f"  -- ch {i + 1} '{new[i]['title'][:50]}' at its end, before '{new[i + 1]['title'][:40]}'")
        for p in b: print("     +", repr(p))
    out.append(whole(o, new))
    if not dry:
        with gzip.open(sys.argv[1], "wt", encoding="utf-8") as fh:
            for r in out: fh.write(json.dumps(r, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
