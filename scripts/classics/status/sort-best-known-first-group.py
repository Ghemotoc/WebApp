"""Sort the 534 'Waiting to load' rows of the best-known writers' first group (coordinator, 31 Dec 2026 16:10 UTC)."""
import csv, gzip, json, os, re, unicodedata, collections, glob
R = os.path.expanduser("~/Ghemotoc/classics-bulk-dec"); P = f"{R}/content/classics/bulk-2026-11"; B = os.path.expanduser("~/Ghemotoc/dec-raw/bignames"); W = f"{B}/work/works/decbignames"
def strip(t): return re.sub(r"\s*\((in \d+ parts|\d+ pieces, one book|[^()]*)\)\s*$", "", t or "")
def key(s):
    s = unicodedata.normalize("NFKD", s or ""); return re.sub(r"[\W_]+", "", "".join(c for c in s if not unicodedata.combining(c)).lower())
st = list(csv.DictReader(open(f"{R}/scripts/classics/status/classics-status.csv", encoding="utf-8")))
wait = [r for r in st if r["status"] == "Waiting to load" and "best-known writers' first group" in r["note"]]
live = {r["classic_id"]: r for r in st if r["classic_id"] and not r["status"].startswith(("Waiting", "Not loaded", "Deleted", "Withdrawn", "To be removed"))}
ids = open(f"{B}/books-ids.txt").read().strip().split(",") + open(f"{B}/coll-ids.txt").read().strip().split(",")
meta = {}
for d in (f"{B}/backup-before-review", f"{B}/work/left-out", W):
    for f in glob.glob(d + "/*.json"):
        i = os.path.basename(f)[:-5]
        if i.startswith("_") or i not in ids: continue
        w = json.load(open(f)); meta.setdefault(i, {}).update({k: w.get(k) for k in ("title", "language", "source_url", "_left_out_reason") if w.get(k)})
fg = json.load(open(f"{B}/first-group.json"))
by_src, by_tl = collections.defaultdict(list), collections.defaultdict(list)
for i, m in meta.items():
    by_src[m.get("source_url")].append(i); by_tl[(key(strip(m.get("title"))), (m.get("language") or "")[:2])].append(i)
reasons = {}
for i, why in json.load(open(f"{B}/left-out.json")): reasons[i] = why
for x in json.load(open(f"{W}/_waiting.json")): reasons.setdefault(x[0], x[4])
for l in open(f"{B}/tools/pending-out.tsv", encoding="utf-8"):
    a = l.rstrip("\n").split("\t"); reasons.setdefault(a[0], a[1])
for i, m in meta.items():
    if m.get("_left_out_reason"): reasons.setdefault(i, m["_left_out_reason"])
rt = json.load(open(f"{W}/_readthrough.json"))
packed = {}
for p in ("decbignamesa", "decbignamesb", "decbignamesc"):
    for l in gzip.open(f"{P}/works-{p}.jsonl.gz", "rt", encoding="utf-8"): packed[json.loads(l)["id"]] = p
out, unmatched = [], []
for r in wait:
    c = by_src.get(r["source_url"], [])
    if len(c) != 1: c = by_tl.get((key(strip(r["title"])), r["language"][:2]), [])
    if len(c) != 1:
        c2 = [i for i in c if i in packed] or c
        c = c2[:1] if c2 else []
    i = c[0] if c else ""
    if i in live: out.append([r, i, "live", f"loaded by {packed.get(i, live[i]['pack'])} ({live[i]['status']})"])
    elif i in packed: out.append([r, i, "live?", f"in {packed[i]} but not live in the status list"])
    elif i in reasons: out.append([r, i, "left out", reasons[i]])
    elif i: out.append([r, i, "never loaded", "built and read through, never packed" if rt.get(i, {}).get("ok") else ("read-through flagged: " + "; ".join(rt[i]["flags"])) if i in rt else "not built"])
    else: out.append([r, "", "never loaded", "no id found for this row"])
c = collections.Counter(x[2] for x in out); print(len(wait), c)
with open(f"{R}/scripts/classics/status/best-known-first-group-sorted.tsv", "w", encoding="utf-8") as f:
    f.write("classic_id\ttitle\tauthor\tlanguage\tsource\toutcome\twhy or where\n")
    for r, i, o, why in out: f.write("\t".join([i, r["title"], r["author"], r["language"], r["source_url"], o, why]) + "\n")
for r, i, o, why in out:
    if o not in ("live", "left out"): print(o, "|", i, "|", r["author"][:22], "|", r["title"][:55], "|", why[:90])
# Romanian collections: follow each source collection through ro_collections.py and ro_join.py
JOIN = {}
for line in open(f"{B}/tools/ro_join.py", encoding="utf-8"):
    m = re.match(r"\s*'(ro-dec-[a-z0-9-]+)': \('([^']+)'", line)
    if m: cur = m.group(1)
    for s in re.findall(r"\('(ro-dec-[a-z0-9-]+)', (?:'[^']*'|None)\)", line): JOIN[s] = cur
made = collections.defaultdict(set)
for d in ("work/works/decbignames", "work/before-rojoin", "work/left-out"):
    for f in glob.glob(f"{B}/{d}/ro-*.json"):
        w = json.load(open(f))
        if w.get("_ro_from"): made[w["_ro_from"]].add(os.path.basename(f)[:-5].replace(".final", ""))
laura = {(a, s) for a, s, full, y in json.load(open(f"{B}/laura-left-out.json"))}
cids = open(f"{B}/coll-ids.txt").read().strip().split(",")
def coll_id(a, s):
    for i in cids:
        t = key(i[7:])
        if t == key(s) or t == key(a + s) or t == key(a + " " + s.replace("ă", "a")): return i
    return ""
ro = 0
for x in out:
    r = x[0]
    if not re.search(r"pieces, one book\)$", r["title"]): continue
    ro += 1; sec = strip(r["title"]); a = r["author"]; i = coll_id(a, sec); x[1] = i
    if (a, sec) in laura: x[2], x[3] = "left out", "held for Laura: first printed after the author's death and after 1930"; continue
    books = set()
    for b in made.get(i, set()) | {i}:
        books.add(JOIN.get(b, b))
    done = [b for b in books if b in packed]
    if done: x[2], x[3] = "live", "in " + ", ".join(sorted(done)) + " (" + ", ".join(sorted({packed[b] for b in done})) + ")"; continue
    lo = [b for b in books if b in reasons]
    if lo: x[2], x[3] = "left out", reasons[lo[0]]; continue
    built = [b for b in books if os.path.exists(f"{W}/{b}.json")]
    if built: x[2], x[3] = "never loaded", "built as " + ", ".join(built) + ", never packed" + ("; read-through: " + "; ".join(rt[built[0]]["flags"]) if built[0] in rt and not rt[built[0]]["ok"] else ""); continue
    x[2], x[3] = "left out", "no piece left after ro_collections.py (pieces already live, by other writers, translations or held for Laura)"
print("Romanian rows", ro)
c = collections.Counter(x[2] for x in out); print(len(out), c)
with open(f"{R}/scripts/classics/status/best-known-first-group-sorted.tsv", "w", encoding="utf-8") as f:
    f.write("classic_id\ttitle\tauthor\tlanguage\tsource\toutcome\twhy or where\n")
    for r, i, o, why in out: f.write("\t".join([i, r["title"], r["author"], r["language"], r["source_url"], o, why]) + "\n")
print("FINAL")
for r, i, o, why in out:
    if o not in ("live", "left out"): print(o, "|", i, "|", r["author"][:22], "|", r["title"][:55], "|", why[:110])
