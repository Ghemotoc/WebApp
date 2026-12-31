"""List only: live books whose chapter titles are numbers with a gap or a jump in the row.
Text from the newest pack row with chapters (as fingerprint.py). Chapter titles changed later by
chapter_title_by_address rows are not seen."""
import csv, gzip, json, os, re, sys
R = os.path.expanduser("~/Ghemotoc/classics-bulk-dec"); B = f"{R}/content/classics/bulk-2026-11"
live = {r["classic_id"]: r for r in csv.DictReader(open(f"{R}/scripts/classics/status/classics-status.csv", encoding="utf-8")) if r["status"].startswith("Live")}
order = [l.split()[0] for l in open(os.path.expanduser("~/Ghemotoc/dec-raw/logs/loaded-packs.txt")) if l.strip()]
order = [p for p in dict.fromkeys(order) if os.path.exists(f"{B}/works-{p}.jsonl.gz")]
idre = re.compile(r'"id": "([^"]+)"')
latest = {}
for p in order:
    for line in gzip.open(f"{B}/works-{p}.jsonl.gz", "rt", encoding="utf-8"):
        m = idre.search(line[:600])
        if m and m.group(1) in live and '"chapters": [{' in line: latest[m.group(1)] = p
ROM = {"i": 1, "v": 5, "x": 10, "l": 50, "c": 100, "d": 500, "m": 1000}
def roman(s):
    s = s.lower()
    if not s or any(ch not in ROM for ch in s) or not re.fullmatch(r"m{0,4}(cm|cd|d?c{0,3})(xc|xl|l?x{0,3})(ix|iv|v?i{0,3})", s): return None
    t = 0
    for a, b in zip(s, s[1:] + " "):
        v = ROM[a]; t += -v if b != " " and ROM.get(b, 0) > v else v
    return t
WORD = r"(?:chapter|chap\.?|capítulo|capitulo|cap\.|kapitel|chapitre|capitolo|hoofdstuk|kapittel|kapitola|rozdział|глава|розділ|book|part|libro|livre|buch|canto|act|acte|akt|scene|letter|lettre|brief|section|stave|psalm|sura|cuento|poem|song|tale)"
NUM = re.compile(r"^\s*(?:(" + WORD + r")\s+)?([0-9]{1,4}|[ivxlcdm]{1,9})(?:[.:)\-–—]\s*.*|\s*)$", re.I)
RANGE = re.compile(r"\s[–-]\s")
def to_roman(n):
    r = ""
    for v, sy in ((1000,"M"),(900,"CM"),(500,"D"),(400,"CD"),(100,"C"),(90,"XC"),(50,"L"),(40,"XL"),(10,"X"),(9,"IX"),(5,"V"),(4,"IV"),(1,"I")):
        while n >= v: r += sy; n -= v
    return r
def parse(t):
    t = t.strip().strip("_*#").strip()
    if re.search(r"\(part \d+\)|\bpart \d+$|^\d+\.\d+", t, re.I): return None
    if RANGE.search(t):
        a, b = RANGE.split(t, 1)
        pa, pb = parse(a), parse(b)
        if pa and pb and pa[0] == pb[0]: return pa[0], pa[1], pb[1]
        return None
    m = NUM.match(t)
    if not m: return None
    w, n = (m.group(1) or "").lower(), m.group(2)
    v = int(n) if n.isdigit() else roman(n)
    if v is None: return None
    if not n.isdigit() and not w and len(t.strip()) > len(n) + 1 and not re.match(r"^\s*[ivxlcdm]+[.:)]", t.strip(), re.I): return None
    if not n.isdigit() and len(n) == 1 and n.lower() in "cdm" and t.strip() != n: return None
    return (w, "a" if n.isdigit() else "r"), v, v
bytitle = {}
for p in order:
    for line in gzip.open(f"{B}/works-{p}.jsonl.gz", "rt", encoding="utf-8"):
        if '"chapter_title_by_address"' in line[:40]:
            r = json.loads(line)["chapter_title_by_address"]
            for c in r["chapters"]: bytitle.setdefault((r["title"], r["language"]), {})[c["number"]] = (c["from"], c["to"])
tl = {}
for k, r in live.items(): tl.setdefault((r["title"], r["language"]), []).append(k)
by_pack = {}
for k, p in latest.items(): by_pack.setdefault(p, set()).add(k)
out = []
for p, ids in by_pack.items():
    for line in gzip.open(f"{B}/works-{p}.jsonl.gz", "rt", encoding="utf-8"):
        m = idre.search(line[:600])
        if not m or m.group(1) not in ids: continue
        w = json.loads(line)
        if w.get("id") not in ids or not w.get("chapters"): continue
        ids.discard(w["id"])
        titles = [c.get("title") or "" for c in w["chapters"]]
        key = (live[w["id"]]["title"], live[w["id"]]["language"])
        if key in bytitle and len(tl.get(key, [])) == 1:
            for n, (fr, to) in bytitle[key].items():
                if 0 < n <= len(titles) and titles[n - 1].strip() == fr.strip(): titles[n - 1] = to
        ps = [parse(t) for t in titles]
        if sum(1 for x in ps if x) < 3: continue
        last = {}
        for i, x in enumerate(ps):
            if not x: continue
            style, v, end = x
            if style in last:
                pi, pv = last[style]
                if v == pv and end == v:
                    out.append([w["id"], live[w["id"]]["title"], live[w["id"]]["language"], len(titles), "repeated number", pi + 1, titles[pi][:60], i + 1, titles[i][:60], 0])
                if v > pv + 1 and v - pv <= 30:
                    miss = list(range(pv + 1, v)); body = w["chapters"][pi].get("body") or ""
                    def tok(n): return str(n) if style[1] == "a" else to_roman(n)
                    found = [n for n in miss if re.search(r"(?im)^[#*_ ]*" + (re.escape(style[0]) + r"\.?\s+" if style[0] else "") + re.escape(tok(n)) + r"\b", body)]
                    where = "all inside the chapter before" if len(found) == len(miss) else ("some inside the chapter before" if found else "not in the text")
                    out.append([w["id"], live[w["id"]]["title"], live[w["id"]]["language"], len(titles), where, pi + 1, titles[pi][:60], i + 1, titles[i][:60], v - pv - 1])
            last[style] = (i, end)
    print(p, len(out), file=sys.stderr, flush=True)
o = os.path.expanduser("~/Ghemotoc/dec-raw/gaps2/gaps-now.tsv")
with open(o, "w", encoding="utf-8") as f:
    f.write("classic_id\ttitle\tlanguage\tchapters\tmissing numbers found\tchapter\ttitle there\tnext numbered chapter\ttitle there\tnumbers missing\n")
    for r in out: f.write("\t".join(map(str, r)) + "\n")
print("done", len(out), len({r[0] for r in out}), file=sys.stderr)
