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
SIG = re.compile(r"^\W*(yours\b|your (affectionate|obedient|sincere|loving)|ever yours|truly yours|faithfully|sincerely|affectionately|messrs\.?|[A-Z]\.( ?[A-Z]\.)* ?[A-Z][A-Za-z'’-]+\.?\W*$|(c|e|a|g|w)\. b(ell|ront[eë])\b)", re.I)
BARE = re.compile(r"^\W*([0-9]{1,4}|[IVXLCDM]{1,9})\W*$")
out = []
for p, ids in by_pack.items():
    for line in gzip.open(f"{B}/works-{p}.jsonl.gz", "rt", encoding="utf-8"):
        m = idre.search(line[:600])
        if not m or m.group(1) not in ids: continue
        w = json.loads(line)
        if w.get("id") not in ids or not w.get("chapters"): continue
        ids.discard(w["id"])
        ch = w["chapters"]; sig = []; stz = []
        for i, c in enumerate(ch):
            t = (c.get("title") or "").strip(); n = len((c.get("body") or "").split())
            prev = (ch[i - 1].get("body") or "")[-250:] if i else ""
            closing = re.search(r"(?i)\b(yours|truly|sincerely|faithfully|affectionately|believe me|your (obedient|affectionate|loving)|ever,|adieu|farewell|respectfully|obediently|servant|votre|tout à vous|ihr ergebener|dein|vostro|suo|atentamente)\b[^\n]{0,60}\W*$", prev)
            last = prev.rstrip().split("\n")[-1].strip() if prev else ""
            strict = re.search(r"(?i)(yours|servant|truly|sincerely|faithfully|affectionately|farewell[^.]{0,20}|adieu|believe me|i remain|respectfully|obediently|dévoué|ergebener|suyo|atentamente)[\W]*$", last) and len(last) < 90
            core = re.sub(r"[\"“”‘’'«»()\[\]0-9]", "", t).strip(" .,;:-–")
            words = core.split()
            name = 1 <= len(words) <= 6 and all(re.match(r"^([A-ZÀ-ÞĀ-Ž][\w’'.-]*|[A-Z]\.|de|von|van|and|&|of|la|le|du|jun\.?|jr\.?)$", w) for w in words) and not re.match(r"(?i)^(chapter|chap|book|part|letter|canto|act|scene|preface|introduction|notes?|postscript|moral|meditation|footnotes|conclusion|appendix|index|contents|epilogue|prologue)\b", core)
            unbalanced = (t.count("“") != t.count("”")) or (t.count('"') % 2 == 1) or t.endswith("»") and "«" not in t
            if len(t) < 60 and (re.match(r"(?i)^\W*(yours|ever yours|messrs)\b", t) or (name and (strict or (unbalanced and closing)))): sig.append((i + 1, t, n))
            if BARE.match(t) and n < 40: stz.append((i + 1, t, n))
        import statistics
        med = statistics.median([len((c.get("body") or "").split()) for c in ch])
        runs, cur = [], []
        for a in stz:
            if cur and a[0] == cur[-1][0] + 1: cur.append(a)
            else:
                if len(cur) >= 3: runs.append(cur)
                cur = [a]
        if len(cur) >= 3: runs.append(cur)
        stz = [x for r in runs for x in r] if med >= 800 else []
        if sig or len(stz) >= 3:
            out.append([w["id"], live[w["id"]]["title"], live[w["id"]]["language"], len(ch), len(sig), " | ".join(f"{a} {b} ({c} w)" for a, b, c in sig[:8]), len(stz), " | ".join(f"{a} {b} ({c} w)" for a, b, c in stz[:8])])
with open("wrongcuts.tsv", "w", encoding="utf-8") as f:
    f.write("classic_id\ttitle\tlanguage\tchapters\tsignature titles\texamples\tbare-number chapters under 40 words\texamples\n")
    for r in out: f.write("\t".join(map(str, r)) + "\n")
print(len(out), "books", sum(1 for r in out if r[4]), "with signatures", sum(1 for r in out if r[6] >= 2), "with short stanza chapters", file=sys.stderr)
