"""Two checks for every notes file (the coordinator, 1 Jan 2027), used by the notes builders and on its own:
1. twice: an added note of 40 signs or more stands in more than one chapter of a book, more often than the source has it.
2. order: the added notes of a book, read in the book's order, don't come in the order of the source (each note's
   words are looked for in the source after the place of the note before it).
The added notes are the paragraphs of the new chapters that the live chapters don't have and that open with a note label.
Usage: python3 -I notes_checks.py <pack name> ... (the packs in content/classics/bulk-2026-11)"""
import gzip, html as H, json, os, re, sys
from collections import Counter
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)

RAW = os.path.expanduser("~/Ghemotoc/dec-raw/raw")
LABEL = re.compile(r"^\s*(\\\*\s*|\\\[\d+\\\]\s*|\[(footnote\s*)?\d+[:\]]?\s*|\(\d+\)\s*|\d+[.)]?\s+|\[[a-z]\]\s*)", re.I)
STRICT = re.compile(r"^\s*(\\\[\d+\\\]\s|\[footnote\s*\d+)", re.I)  # for a live file, where lists ("(1) ...") also stand
WORDS = re.compile(r"[^\W_]+")  # "_Palilia_" in a catalogue file is the word Palilia


def words(s): return " ".join(w.lower() for w in WORDS.findall(s))


def added(live_ch, new_ch, label=LABEL):
    """(chapter number, paragraph) for each paragraph of the new book not in the live chapter, in reading order."""
    out = []
    for ci, (a, b) in enumerate(zip(live_ch, new_ch), 1):
        have = Counter(p.strip() for p in a["body"].split("\n\n")); plain = set(have)
        for p in b["body"].split("\n\n"):
            p = p.strip()
            if have[p] > 0: have[p] -= 1; continue
            if p and re.sub(r"\\\[\d+\\\]", "", p).strip() in plain: continue  # a live paragraph that only gained marks
            if p and label.match(p): out.append((ci, p))  # a note opens with its label; marked text lines don't
    return out


def note_text(p): return words(LABEL.sub("", p, count=1))


def check(rid, live_ch, new_ch, source, label=LABEL):
    """Findings for one book: [("twice"|"order", text)], plus the count of notes not found in the source."""
    src = words(source); found = []
    notes = [(ci, p, note_text(p)) for ci, p in added(live_ch, new_ch, label)]
    by = {}
    for ci, p, t in notes:
        if len(t) >= 40: by.setdefault(t, set()).add(ci)
    for t, cs in by.items():
        if len(cs) > 1 and len(cs) > src.count(t[:200]):
            found.append(("twice", f"{rid}: chapters {sorted(cs)} have «{t[:80]}» (source has it {src.count(t[:200])} times)"))
    last, lost = -1, 0
    for ci, p, t in notes:
        key = t[:60]
        if len(t) < 30: continue  # a short note ("Cf. Plat. Crit. 44 B.") can stand anywhere in the source
        at = src.find(key, last + 1)
        if at < 0:
            back = src.find(key)
            if back < 0: lost += 1; continue
            found.append(("order", f"{rid}: ch {ci} note «{t[:70]}» stands in the source before the note above it"))
            continue
        last = at
    return found, lost, len(notes)


def pg_source(nums): return " ".join(open(f"{RAW}/pg/{n}.txt", encoding="utf-8", errors="replace").read() for n in nums)


def ws_source(pages): return " ".join(H.unescape(re.sub(r"<[^>]+>", " ", h)) for h in pages)


def stop(rid, live_ch, new_ch, source, label=LABEL):
    """For the builders: stop when a note stands twice or out of the source's order."""
    found, lost, n = check(rid, live_ch, new_ch, source, label)
    if found:
        for kind, t in found[:20]: print(f"   {kind}: {t}")
        sys.exit(f"STOP: {rid}: {len(found)} notes twice or out of order")


def sources(pack, rows, L):
    """The source text of each book of the pack, as its builder reads it."""
    out = {}
    if pack.startswith("decbatchwsnotes") or pack == "decbatchretana":
        import build_decbatchwsnotes as N
        spec = N.FILES.get(pack[len("decbatch"):], {})
        for r in rows:
            s = spec.get(r["id"], {})
            page = s.get("page") or N.cached(L[r["id"]]["row"]["source_url"])
            d = json.load(open(page, encoding="utf-8"))
            out[r["id"]] = ws_source(N.sub_html(d))
    elif pack in ("decnotes", "decnotesb", "decnotecuts"):  # older files: the source each row names
        import build_decbatchwsnotes as N
        for r in rows:
            u = r.get("source_url") or ""; m = re.search(r"gutenberg\.org/ebooks/(\d+)", u)
            try:
                if m and os.path.exists(f"{RAW}/pg/{m.group(1)}.txt"): out[r["id"]] = pg_source([m.group(1)])
                elif "oldid=" in u:
                    f = N.cached(u)
                    if not f:  # fetched for this check (1 Jan 2027)
                        h, o = re.match(r"https://([^/]+)/w/index.php\?oldid=(\d+)", u).groups()
                        f = os.path.expanduser(f"~/Ghemotoc/dec-raw/refetch/decnotes/{h}__{o}.json")
                    out[r["id"]] = ws_source(N.sub_html(json.load(open(f, encoding="utf-8"))))
            except Exception as e: print(f"{pack} {r['id']}: source not read ({type(e).__name__})")
    else:
        mod = {"decbatchnotes": "build_decbatchnotes", "decbatchnotesb": "build_decbatchnotesb",
               "decbatchnotesc": "build_decbatchnotesc", "decbatchnotesfix": "build_decbatchnotesfix"}[pack]
        books = {b[0]: b[1] for b in __import__(mod).BOOKS}
        for r in rows:
            out[r["id"]] = pg_source(books.get(r["id"], []))
    return out


def main(packs):
    from live_now import live
    root = os.path.join(HERE, "..", "..", "..", "content", "classics", "bulk-2026-11")
    total = 0
    for arg in packs:
        pack, _, path = arg.partition("=")  # name=path checks another copy of a pack
        rows = [json.loads(l) for l in gzip.open(path or os.path.join(root, f"works-{pack}.jsonl.gz"), "rt", encoding="utf-8")]
        L = live([r["id"] for r in rows]); S = sources(pack, rows, L)
        for r in rows:
            if not r.get("chapters") or not S.get(r["id"]): print(f"{pack} {r['id']}: no chapters or no source, not checked"); continue
            base = L[r["id"]]["chapters"]
            if pack in (L[r["id"]].get("packs") or []):  # already live: every note of the book is checked
                base = [{"body": ""} for _ in r["chapters"]]; label = STRICT
            else: label = LABEL
            f, lost, n = check(r["id"], base, r["chapters"], S[r["id"]], label)
            total += len(f)
            print(f"{pack} {r['id']}: {n} added paragraphs, {len(f)} findings, {lost} not found in the source", flush=True)
            for kind, t in f[:12]: print(f"   {kind}: {t}")
            if len(f) > 12: print(f"   … {len(f) - 12} more")
    print("findings", total)


if __name__ == "__main__":
    main(sys.argv[1:])
