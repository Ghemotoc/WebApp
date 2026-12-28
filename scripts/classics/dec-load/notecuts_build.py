"""decnotecuts (coordinator 28 Dec 2026, 18:55 UTC): chapters titled Footnotes, Contents and the like that hold the
book's own text. They are cut at the source's own headings; every paragraph stays letter for letter and in order,
only chapter breaks and titles are new. Chapters outside the given range are not touched."""
import sys, os, re, json, gzip, collections
sys.path.insert(0, os.path.expanduser("~/Ghemotoc/dec-raw/ddrun")); import notecut
R = os.path.expanduser("~/Ghemotoc/dec-raw/repairs/")
BOOKS = [("en-dec-apology-crito-and-phaedo-of-socrates", (3, 4)),
         ("en-dec-curious-myths-of-the-middle-ages", (2, 7)),
         ("de-dec-drei-gaugottinnen", (3, 7)),
         ("fi-dec-suomen-suvun-pakanallinen-jumalanpalvelus", (1, 12)),
         ("fi-dec-satuja-ja-runoja-lapsille", (1, 2)),
         ("fi-dec-venalaista-rakkautta", (1, 2)),
         ("fi-dec-suomen-kansan-peikkosatuja-ynna-legendoja-ja-kertomussatuja", (1, 1))]
SKIP_CH = {"de-dec-drei-gaugottinnen": {4}}          # "II." is a real chapter: its sections stay inside it
PREFIX = {"de-dec-drei-gaugottinnen": {3: "I. ", 5: "II. ", 6: "II. "}}   # the part each section belongs to
SUB = re.compile(r"(?i)^(I+\. )?(\w+ )?(luku|abschnitt|chapter|kapitel|esittely)\b")
def plan(i, rng):
    w, cands = notecut.candidates(i, rng)
    at = collections.OrderedDict()
    subat = {(k, j) for k, j, h, nx in cands if SUB.match(h)}
    for k, j, h, nx in cands:
        if j == 0 or k in SKIP_CH.get(i, ()): continue
        if not re.search(r"[^\W\d_]", h) or h.startswith("FIRST ECHECRATES"): continue
        if len(h.split()) > 10 and not h.isupper() and ((k, j) not in subat or len(h.split()) > 20): continue
        at.setdefault((k, j), []).append(PREFIX.get(i, {}).get(k, "") + h if SUB.match(h) and not h.startswith(("Dritter Abschnitt. ", "Vierter Abschnitt. ")) else h)
    cuts = {}; parent = None
    for (k, j), hs in sorted(at.items()):
        hs = list(dict.fromkeys(hs))
        if len(hs) > 1 and (SUB.match(hs[1]) or re.match(r"^[IVX]+\. ", hs[0])) and not SUB.match(hs[0]):
            t = f"{hs[0].rstrip()}: {hs[1]}"; parent = hs[0] if SUB.match(hs[1]) else hs[1]
        elif SUB.match(hs[0]) and parent and i == "fi-dec-satuja-ja-runoja-lapsille":
            t = f"{parent.rstrip()}: {hs[0]}"
        else:
            t = hs[0]; parent = None if SUB.match(t) else t
        cuts[(k, j)] = re.sub(r"_([^_]+)_", r"\1", t)[:120]
    return w, cuts
def recut(oldc, rng, cuts):
    a, b = rng; out = []; title = None; count = collections.Counter(); pending = []
    for k, c in enumerate(oldc, 1):
        if not a <= k <= b:
            out.append(dict(c)); title = None; continue
        ps = c["body"].split("\n\n"); start = 0
        marks = sorted(j for (kk, j) in cuts if kk == k)
        bounds = [0] + marks + [len(ps)]
        for x in range(len(bounds) - 1):
            s, e = bounds[x], bounds[x + 1]
            if s == e: continue
            if s in marks: title = cuts[(k, s)]; key = (k, s)
            t = c["title"] if title is None else title
            out.append({**{y: v for y, v in c.items() if y not in ("title", "body")}, "title": t, "body": "\n\n".join(ps[s:e]), "_cut": key if title else None})
    # a title that now runs over several pieces gets "(part n)"
    seen = collections.Counter(o.get("_cut") for o in out if o.get("_cut")); n = collections.Counter()
    for o in out:
        key = o.pop("_cut", None)
        if key and seen[key] > 1:
            n[key] += 1; o["title"] = f"{o['title']} (part {n[key]})"[:120]
    return out
flat = lambda chs: [p for c in chs for p in c["body"].split("\n\n")]
rows, origs, log = [], [], {}
for i, rng in BOOKS:
    w, cuts = plan(i, rng); oldc = w["chapters"]; new = recut(oldc, rng, cuts)
    assert flat(new) == flat(oldc), i
    outside = [c for k, c in enumerate(oldc, 1) if not rng[0] <= k <= rng[1]]
    assert all(c in new for c in outside), i
    log[i] = {"chapters": [len(oldc), len(new)], "cuts": len(cuts), "new titles": list(dict.fromkeys(c["title"] for c in new))}
    rows.append({**w["row"], "chapters": new, "chapter_total": len(new)}); origs.append({**w["row"], "chapters": oldc})
    print(f"{i[:60]:60s} {len(oldc):3d} -> {len(new):3d} chapters, {len(cuts)} cuts")
for nm, rs in (("notecuts", rows), ("notecuts-orig", origs)):
    with gzip.open(R + f"works-{nm}.jsonl.gz", "wt", encoding="utf-8") as f:
        for r in rs: f.write(json.dumps(r, ensure_ascii=False) + "\n")
json.dump(log, open(R + "notecuts-log.json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)
