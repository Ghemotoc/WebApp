"""Live books whose source is one volume of several: which volumes the source names and which we have. List only."""
import gzip, json, os, re, csv, glob, collections
B = os.path.expanduser("~/Ghemotoc/classics-bulk-dec/content/classics/bulk-2026-11/")
st = {r["classic_id"]: r for r in csv.DictReader(open(os.path.expanduser("~/Ghemotoc/classics-bulk-dec/scripts/classics/status/classics-status.csv"), encoding="utf-8"))}
live = {i for i, r in st.items() if r["status"].startswith("Live")}
order = [l.strip() for l in open(os.path.expanduser("~/Ghemotoc/dec-raw/logs/loaded-packs.txt")) if l.strip()]
words, srcnums = {}, {}
for p in dict.fromkeys(order):
    f = f"{B}works-{p}.jsonl.gz"
    if not os.path.exists(f): continue
    for l in gzip.open(f, "rt", encoding="utf-8"):
        m = re.search(r'"id": "([^"]+)"', l[:400])
        if not m or m.group(1) not in live or '"chapters": [{' not in l: continue
        w = json.loads(l)
        words[w["id"]] = sum(len(c["body"].split()) for c in w["chapters"])
files = {}
for d in glob.glob(os.path.expanduser("~/Ghemotoc/dec-raw/*/pg")) + glob.glob(os.path.expanduser("~/Ghemotoc/dec-raw/*/raw/pg")):
    for f in os.listdir(d): files.setdefault(f, os.path.join(d, f))
VOL = re.compile(r"(?i)\b(vol(?:ume)?s?\.?(?=\s*[ivxlc\d])|tome|tomo|band|bd\.|deel|kötet|cilt|svazek|zväzok|tom)\s*([ivxlc]+|\d+|one|two|three|first|second|third|premier|second|troisième|erster|zweiter)\b"
                 r"|\((?:vol\.?\s*)?(\d+)\s*(?:of|de|von|av|di)\s*(\d+)\)|\b(\d+)\s*(?:of|de|von|av|di|din)\s*(\d+)\b")
out = []
for i in sorted(words):
    r = st[i]; u = r["source_url"]
    m = re.search(r"gutenberg\.org/(?:ebooks|cache/epub|files)/(\d+)", u)
    srct, sw = "", None
    if m and files.get(m.group(1) + ".txt"):
        t = open(files[m.group(1) + ".txt"], encoding="utf-8", errors="replace").read()
        tl = re.search(r"(?m)^Title:\s*(.*(?:\n[ \t]+\S.*)*)", t[:3000]); srct = re.sub(r"\s+", " ", tl.group(1)).split(" Author:")[0][:200] if tl else ""
        body = t[t.find("*** START"):t.find("*** END")]; sw = len(body.split())
        first = re.sub(r"\s+", " ", body[:2500])
    else:
        first = ""
    hay = f"{r['title']} | {srct}"
    v = VOL.search(hay)
    if not v: continue
    out.append((i, r["title"], r["author"], r["language"], srct, v.group(0), sw, words[i]))
# other live pages of the same work: same author, title that shares the stem before the volume words
stem = lambda t: re.sub(r"(?i)[\s,:;.(–-]*\b(vol(ume)?\.?|tome|tomo|band|bd\.|deel|parte?|part)\b.*$|\s*\(?\d+\s*(of|de|von|av|di)\s*\d+\)?.*$", "", t).strip().lower()
by = collections.defaultdict(list)
for i in live: by[(st[i]["author"], stem(st[i]["title"]))].append(i)
with open(os.path.expanduser("~/Ghemotoc/classics-bulk-dec/scripts/classics/status/multi-volume-books.tsv"), "w", encoding="utf-8") as f:
    f.write("id\ttitle\tauthor\tlanguage\tsource title\tvolume words found\tsource words\tour words\tour/source\tother live pages of the work\n")
    for i, t, a, lg, srct, vw, sw, ow in out:
        sib = [j for j in by[(a, stem(t))] if j != i]
        f.write(f"{i}\t{t}\t{a}\t{lg}\t{srct}\t{vw}\t{sw or ''}\t{ow}\t{(ow / sw) if sw else '':.2}\t{' '.join(sib)}\n" if sw else f"{i}\t{t}\t{a}\t{lg}\t{srct}\t{vw}\t\t{ow}\t\t{' '.join(sib)}\n")
print("live books with text", len(words), "naming a volume", len(out))
