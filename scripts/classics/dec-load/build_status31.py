"""Builds scripts/classics/status/classics-status.csv from local records only (coordinator, 24 Dec 2026
01:08 UTC): the packs, loaded-packs.txt, load-chain.log, load-batches2.txt, not-loaded.csv, the saved
run logs and decnonfictionb's parts written locally. No page reads, no database query."""
import csv, glob, gzip, json, os, re, sys, collections

REPO = os.path.expanduser("~/Ghemotoc/classics-bulk-dec")
LOGS = os.path.expanduser("~/Ghemotoc/dec-raw/logs")
PACKS = os.path.join(REPO, "content/classics/bulk-2026-11")
OUT = os.path.expanduser("~/Ghemotoc/dec-raw/status31/classics-status.csv")
SCR = "/private/tmp/claude-501/s/874525412880/scratchpad"

loaded_order = list(dict.fromkeys(p for l in open(os.path.join(LOGS, "loaded-packs.txt")) for p in l.split()))
loaded = set(loaded_order)
# The four mixed copies: hidden by mixedhide (run 51317511652), then deleted by mixeddelete
# (run 51319820903), both 23 Dec 2026. mixeddelete and mixedunhide are retired (24 Dec 2026).
DELETED_BY_ADDRESS = {s: f"mixed copy, deleted 23 Dec 2026 (run 51319820903), readers moved to /s/{k}" for s, k in (
    ("the-diary-of-a-superfluous-man-and-other-stories-p5fzhq", "the-diary-of-a-superfluous-man-and-other-stories-ya6gla"),
    ("the-iliad-mn1z6m", "the-iliad-k4mg5l"), ("the-odyssey-285o50", "the-odyssey-tw105s"),
    ("the-odyssey-of-homer-apqs17", "the-odyssey-of-homer-u64hqg"))}
LOADING = ""   # no new-book pack loading; decrating and decrepair (run 51930763711) are repairs, shown as "Live, to be repaired"
LOADING_DONE_PART = 0
LOADING_RUN_NOTE = ("", "")
REPAIR = {"decfewerchapters", "decauthorfix", "decputback", "decmakrygiannis", "deccarolfix", "deckidsrepair", "decrating", "decrepair", "decrepairb", "decrepairc", "decrepaird", "decrepaire", "decrepairf", "decrepairg", "decfrontmatter", "decnotes", "decchinaback", "decanthemfix", "decpoliticalfix", "labelfix", "decaafix", "decendings"}
HELD = {"histdocheld": "held: the English Mein Kampf waits for its own decision"}

# The date of each pack's last finished run, from load-chain.log.
done_date = {}
for line in open(os.path.join(LOGS, "load-chain.log")):
    m = re.match(r"(\S+) started (\d+)\S* (?:\S+: )?(.*?)(?: @\d+.*)?$", line.strip())
    if m:
        cur = (m.group(2), m.group(3).split(), m.group(1)[:10])
        starts = done_date.setdefault("_runs", {})
        starts[m.group(2)] = cur
    m = re.match(r"(\S+) (\d+): success", line.strip())
    if m and m.group(2) in done_date.get("_runs", {}):
        for p in done_date["_runs"][m.group(2)][1]:
            done_date[p] = m.group(1)[:10]
runs = done_date.pop("_runs", {})

# Waiting packs, in list order.
waiting = []
for line in open(os.path.join(LOGS, "load-batches2.txt")):
    for p in line.split():
        if os.path.exists(os.path.join(PACKS, f"works-{p}.jsonl.gz")) and p not in loaded and p != LOADING and p not in waiting:
            waiting.append(p)
all_packs = sorted(os.path.basename(p)[6:-9] for p in glob.glob(os.path.join(PACKS, "works-*.jsonl.gz")))
for p in all_packs:
    if p not in loaded and p != LOADING and p not in waiting:
        waiting.append(p)

# decnonfictionb: works whose every part is at or before 21 (the cancelled run's finished parts).
nfb_live_titles = set()
parts = sorted(glob.glob(os.path.join(SCR, "loading-sql/part-*.sql")))
last_part = {}
for path in parts:
    n = int(re.search(r"part-(\d+)", path).group(1))
    with open(path, encoding="utf-8") as f:
        for line in f:
            if line.startswith("-- Works: "):
                for t in line[len("-- Works: "):].rstrip("\n").split("; "):
                    last_part[t] = n
                break
nfb_live_titles = {t for t, n in last_part.items() if n <= LOADING_DONE_PART}

# NOT loaded lines from the run logs saved on this Mac.
not_loaded_runs = {}
for path in glob.glob(os.path.join(SCR, "*.log")):
    for line in open(path, encoding="utf-8", errors="replace"):
        m = re.search(r"source_guard: (.*?) \(.*?\) NOT loaded, the live page (\S+) holds another source", line)
        if m:
            not_loaded_runs[m.group(1)] = m.group(2).rstrip(":")

def read(p):
    with gzip.open(os.path.join(PACKS, f"works-{p}.jsonl.gz"), "rt", encoding="utf-8") as f:
        return [json.loads(l) for l in f if l.strip()]

order = loaded_order + [LOADING] + waiting
books = collections.OrderedDict()   # id -> dict
extra = []                          # rows by address only
pack_rows = {p: read(p) for p in order if os.path.exists(os.path.join(PACKS, f"works-{p}.jsonl.gz"))}

def base(w, p):
    return {"classic_id": w.get("id", ""), "title": w.get("title", ""), "author": w.get("author", ""),
            "language": w.get("language", ""), "translator": w.get("translator_name") or "",
            "source_url": w.get("source_url") or "", "status": "", "pack": p, "site_address": "",
            "loaded_on": "", "hidden_in_countries": " ".join(w.get("hidden_in_countries") or []), "note": ""}

key_live = {}
for p in order:
    for w in pack_rows.get(p, []):
        wid = w.get("id")
        is_loaded = p in loaded
        if w.get("chapters") and not w.get("details_only"):
            b = books.get(wid)
            if b and not is_loaded and p in REPAIR:
                if b["status"] == "Live":
                    b["status"] = "Live, to be repaired"
                if f"repair waits in {p}" not in b["note"]:
                    b["note"] = (b["note"] + "; " if b["note"] else "") + f"repair waits in {p}"   # a book still loading or waiting keeps its status
                continue
            if b and is_loaded and p in REPAIR and b["status"].startswith("Live"):
                # a loaded repair: the book keeps its first pack and date, the note says when it was repaired
                b["status"] = "Live"
                b["note"] = re.sub(r"(; )?(repair|details or labels) waits? in " + re.escape(p) + r"\b", "", b["note"]).strip("; ")
                b["note"] = (b["note"] + "; " if b["note"] else "") + f"repaired by {p}" + (f" on {done_date[p]}" if p in done_date else "")
                continue
            if b is None or is_loaded or not b["status"].startswith("Live"):
                nb = base(w, p)
                if b and b["status"].startswith("Live") and not is_loaded and p not in REPAIR:
                    continue
                if is_loaded:
                    nb["status"] = "Live"; nb["loaded_on"] = done_date.get(p, "")
                    if not nb["loaded_on"]:
                        nb["note"] = "loaded before 18 Dec 2026; the date isn't in this Mac's run log"
                elif p == LOADING:
                    if w.get("title") in nfb_live_titles:
                        nb["status"] = "Live"; nb["loaded_on"] = "2026-12-24"
                        nb["note"] = LOADING_RUN_NOTE[0]
                    else:
                        nb["status"] = "Loading now"; nb["note"] = LOADING_RUN_NOTE[1]
                elif p in HELD:
                    nb["status"] = "Not loaded (reason in note)"; nb["note"] = HELD[p]
                elif p in REPAIR:
                    nb["status"] = "Live, to be repaired"
                else:
                    nb["status"] = "Waiting to load"
                if b and b["status"].startswith("Live") and p in REPAIR and not is_loaded:
                    b["status"] = "Live, to be repaired"; b["note"] = (b["note"] + "; " if b["note"] else "") + f"repair waits in {p}"
                    continue
                books[wid] = nb
            if is_loaded:
                key_live[(w.get("title"), w.get("author"), w.get("language"), w.get("translator_name") or "")] = wid
        elif w.get("delete") or w.get("withdraw"):
            b = books.get(wid) or base(w, p)
            if is_loaded:
                b["status"] = "Not loaded (reason in note)"
                b["note"] = f"was live; {'deleted' if w.get('delete') else 'withdrawn'} by pack {p}" + (f" on {done_date[p]}" if p in done_date else "")
            else:
                b["note"] = (b["note"] + "; " if b["note"] else "") + f"{'deletion' if w.get('delete') else 'withdrawal'} waits in {p}"
                if b["status"] in ("Live", "Live, to be repaired"):
                    b["status"] = "Live, to be removed (waiting for the go)"
            books[wid] = b
        elif w.get("details_only") or w.get("labels_only"):
            b = books.get(wid)
            if p in loaded:
                if b and w.get("hidden_in_countries") is not None and (w.get("flags_only") or "hidden_in_countries" in w):
                    b["hidden_in_countries"] = " ".join(w.get("hidden_in_countries") or [])
                    b["note"] = (b["note"] + "; " if b["note"] else "") + f"countries set by {p}"
                continue
            if b and b["status"] == "Live":
                b["status"] = "Live, to be repaired"
                b["note"] = (b["note"] + "; " if b["note"] else "") + f"details or labels wait in {p}"
            elif not b:
                nb = base(w, p); nb["status"] = "Live, to be repaired"
                nb["note"] = f"details or labels change waiting in {p}; the book itself was loaded before these packs"
                books[wid] = nb
        else:
            for k in ("copy_by_address", "rating_by_address"):
                if w.get(k):
                    a = w[k]
                    slug = a.get("slug") or a.get("remove") or ""
                    step = a.get("step", "rating")
                    r = {"classic_id": "", "title": a.get("title", ""), "author": "", "language": "", "translator": "",
                         "source_url": "", "pack": p, "site_address": f"/s/{slug}" if slug else "", "loaded_on": "",
                         "hidden_in_countries": "", "note": "", "_kind": k}
                    if slug in DELETED_BY_ADDRESS:
                        r["status"] = "Deleted (reason in note)"
                        r["note"] = DELETED_BY_ADDRESS[slug]
                    elif p in loaded:
                        r["loaded_on"] = done_date.get(p, "")
                        r["status"] = {"delete": "Not loaded (reason in note)", "hide": "Hidden everywhere (reason in note)"}.get(step, "Live")
                        r["note"] = f"{step} by address, pack {p}"
                    else:
                        r["status"] = "Live, to be repaired"; r["note"] = f"{step} by address waits in {p}"
                    extra.append(r)

# Hidden everywhere: 245 or more country codes.
for b in books.values():
    if b["status"] == "Live" and len(b["hidden_in_countries"].split()) >= 245:
        b["status"] = "Hidden everywhere (reason in note)"
        b["note"] = (b["note"] + "; " if b["note"] else "") + "hidden in every country for copyright: the page and its details show, the text doesn't"
    if b["title"] in not_loaded_runs and b["status"] == "Live" and b["pack"] in loaded:
        b["status"] = "Not loaded (reason in note)"
        b["site_address"] = "/s/" + not_loaded_runs[b["title"]]
        b["note"] = f"the source guard kept the live page /s/{not_loaded_runs[b['title']]}, which holds another source"

# The eight twin copies loaded on 23 Dec (decownpage), waiting for their deletion go.
twins = {("Ja, vi ælsker dette landet", "1a0zcx"), ("棠陰比事", "story-cjswoc"), ("湛然居士文集", "story-f42xrl"), ("説文解字", "story-j33ko9")}
for b in books.values():
    if b["pack"] == "decownpage":
        for t, slug in twins:
            if b["title"].startswith(t) and b["status"] == "Live":
                b["status"] = "Live, to be removed (waiting for the go)"
                b["note"] = f"twin of an older page; the copy is /s/...{slug}, the older page stays"
extra.append({"classic_id": "", "title": "Greek New Testament (4 copies loaded 23 Dec)", "author": "", "language": "grc",
              "translator": "", "source_url": "", "status": "Live, to be removed (waiting for the go)", "pack": "decownpage",
              "site_address": "gaekg2 36lwwl 0fm0dk 609n83 (address endings)", "loaded_on": "2026-12-23", "hidden_in_countries": "",
              "note": "twins of 8wnn8i 2ufl1a x7boui iv4x58; the older pages stay"})
extra.append({"classic_id": "", "title": "Ja, vi elsker dette landet", "author": "", "language": "nb", "translator": "",
              "source_url": "", "status": "Live, to be removed (waiting for the go)", "pack": "", "site_address": "ending lp8o3y",
              "loaded_on": "", "hidden_in_countries": "", "note": "third Norwegian anthem page; removal only on the go"})

# Books left out before loading (not-loaded.csv).
for r in csv.DictReader(open(os.path.join(PACKS, "not-loaded.csv"), encoding="utf-8")):
    if r["id"] in books:
        continue
    books[r["id"]] = {"classic_id": r["id"], "title": r["title"], "author": "", "language": r["id"].split("-")[0],
                      "translator": "", "source_url": "", "status": "Not loaded (reason in note)", "pack": "",
                      "site_address": "", "loaded_on": "", "hidden_in_countries": "", "note": r["why"]}

# The first classics list (G5, 16 Dec plan): only rows with no match in a pack.
have = {(b["title"].lower(), b["language"]) for b in books.values()}
# A first-list book a pack builds under another title or source has that pack's row instead
# (coordinator, 25 Dec 2026 12:04 UTC): by source and language, or by the pack ids named here.
have_source = {(b["source_url"], b["language"]) for b in books.values() if b.get("source_url")}
have_ids = {b.get("classic_id") for b in books.values()}
FIRST_LIST_BUILT = {
    ("Salomé (English translation)", "en"): ["en-dec-salome"],
    ("Peter Pan, or The Boy Who Would Not Grow Up (play)", "en"): ["en-dec-peter-pan-or-the-boy-who-would-not-grow-up"],
    ("Poezii", "ro"): ["ro-dec-poesii-1884"],
    ("Cerșetorii; Pe cine a iubit Alicia? (short texts)", "ro"): ["ro-dec-cersetorii", "ro-dec-pe-cine-a-iubit-alicia"],
}
for name in ("G5_english-classics.csv", "G5_romanian-classics.csv"):
    for r in csv.DictReader(open(os.path.join(REPO, "content/classics", name), encoding="utf-8")):
        if (r["title"].lower(), r["language"]) in have or (r["source_url"], r["language"]) in have_source:
            continue
        built = FIRST_LIST_BUILT.get((r["title"], r["language"]))
        if built and all(i in have_ids for i in built):
            continue
        extra.append({"classic_id": "", "title": r["title"], "author": r["author"], "language": r["language"],
                      "translator": "", "source_url": r["source_url"], "status": "Not known", "pack": name,
                      "site_address": "", "loaded_on": "", "hidden_in_countries": "",
                      "note": "on the first classics list; no pack or finished run on this Mac records it"})

# The first-list books looked up on the site by address (coordinator, 25 Dec 2026): first-list-lookup.csv.
look = {(r["title"], r["language"]): r for r in csv.DictReader(open(os.path.join(REPO, "content/classics/plan-2026-12/first-list-lookup.csv"), encoding="utf-8"))}
for r in extra:
    l = look.get((r["title"], r["language"]))
    if r.get("status") == "Not known" and l:
        r["status"], r["site_address"], r["note"] = l["status"], l["site_address"], l["note"]

# One row per book: a rating change by address is a note on the book's own row (coordinator, 24 Dec 2026).
by_title = collections.defaultdict(list)
for b in books.values():
    by_title[b["title"]].append(b)
kept = []
for r in extra:
    m = [b for b in by_title.get(r["title"], []) if b["status"].startswith("Live")]
    if r.get("_kind") == "rating_by_address" and len(m) == 1:
        b = m[0]
        b["site_address"] = b["site_address"] or r["site_address"]
        b["note"] = (b["note"] + "; " if b["note"] else "") + r["note"]
        if r["status"] == "Live, to be repaired" and b["status"] == "Live":
            b["status"] = "Live, to be repaired"
    else:
        kept.append(r)
extra = kept

# Children's books found on 24 Dec 2026 and ruled out (or set aside to read), with the reason.
KIDS_OUT = os.path.expanduser("~/Ghemotoc/dec-raw/kids/main/out-with-address.tsv")
packed_keys = {(b["source_url"], b["language"]) for b in books.values() if b["source_url"]}
KIDS_BACK_IN = {"Fábulas", "Fábulas literarias"}   # coordinator, 24 Dec 2026: books of their own
# The search for a proofread text of the 105 unproofread books (24 Dec 2026), and the coordinator's
# decisions on it: the reason each one stays out, or where it waits instead.
PROOF_FILE = os.path.expanduser("~/Ghemotoc/dec-raw/kids/main/proofread-found.tsv")
PROOF = {}
if os.path.exists(PROOF_FILE):
    for r in csv.DictReader(open(PROOF_FILE, encoding="utf-8"), delimiter="\t"):
        v, t = r["verdict"].strip(), r["title"]
        if t == "三字經":
            why = "stays out: its later history lines have an unknown writer and can't be proved free; waits for a dated old edition (coordinator, 24 Dec 2026)"
        elif v == "repair-ready" or (v == "maybe" and (r["author"].startswith("Hans Christian Andersen") or t == "弟子規")):
            why = "a proofread text waits in deckidsh (" + r["source found (URL)"] + ")"
        elif v == "maybe":
            why = "stays out: the proofread text found is not the whole book or not a proofread edition (coordinator, 24 Dec 2026)"
        else:
            why = "stays out: no proofread full text found in the free sources used (24 Dec 2026)"
        if "1932" in r["copyright note"]:
            why = "stays out: published 1932, after the 1931 limit for US rules (coordinator, 24 Dec 2026)"
        PROOF[(t, r["language"])] = why
if os.path.exists(KIDS_OUT):
    for r in csv.DictReader(open(KIDS_OUT, encoding="utf-8"), delimiter="\t"):
        if r["title"] in KIDS_BACK_IN or (r["address"], r["language"]) in packed_keys:
            continue
        why = "set aside to read before packing" if r["reason_kind"] == "skipped" else r["reason"]
        found = PROOF.get((r["title"], r["language"]))
        if found:
            why += "; " + found
        extra.append({"classic_id": "", "title": r["title"], "author": r["author"], "language": r["language"],
                      "translator": "", "source_url": r["address"], "status": "Not loaded (reason in note)",
                      "pack": "", "site_address": "", "loaded_on": "", "hidden_in_countries": "",
                      "note": "children's books, 24 Dec 2026: " + why})

KIDS_LEFT = os.path.expanduser("~/Ghemotoc/dec-raw/kids/main/left-out.tsv")
if os.path.exists(KIDS_LEFT):
    for r in csv.DictReader(open(KIDS_LEFT, encoding="utf-8"), delimiter="\t"):
        extra.append({"classic_id": r["id"], "title": r["title"], "author": "", "language": r["language"],
                      "translator": "", "source_url": "", "status": "Not loaded (reason in note)",
                      "pack": "", "site_address": "", "loaded_on": "", "hidden_in_countries": "",
                      "note": "children's books, left out when packing on 24 Dec 2026: " + r["reason"]})
# The coordinator, 25 Dec 2026: the build brings pre-1918 Russian spelling to modern spelling
# (build_eu.modern_russian, S1-E11-16); the books it touched are named in their note.
RU_MODERN = os.path.join(REPO, "scripts/classics/status/russian-modern-spelling.tsv")
ru_modern = {r["classic_id"] for r in csv.DictReader(open(RU_MODERN, encoding="utf-8"), delimiter="\t") if r.get("classic_id")}
for b in books.values():
    if b.get("classic_id") in ru_modern:
        b["note"] = (b["note"] + "; " if b.get("note") else "") + "pre-1918 Russian spelling brought to modern spelling by the build (S1-E11-16)"
print(len(ru_modern), "Russian books with modern spelling,", sum(1 for b in books.values() if b.get("classic_id") in ru_modern), "of them on the list")
# The 474 books by the best-known writers and the 60 Romanian collections (Robert, 26 Dec 2026 23:55 UTC:
# "load them when you have time if it doesn't disturb anything"): on the list after the repairs.
BIG = os.path.join(REPO, "scripts/classics/status/missing-big-names-first-group.tsv")
for r in csv.DictReader(open(BIG, encoding="utf-8"), delimiter="\t"):
    extra.append({"classic_id": "", "title": r["work"], "author": r["author"], "language": r["language"], "translator": "",
                  "source_url": r["source"], "status": "Waiting to load", "pack": "",
                  "note": "best-known writers' first group (" + r["group"] + "), on the list after the repairs and double pages (Robert, 26 Dec 2026); rights: " + r["rights"]})
# The 52 books hidden everywhere because the translator's rights are not clear: being checked again
# (Robert, 26 Dec 2026 23:57 UTC). The new column "Translation" is at the end.
HIDE = os.path.join(PACKS, "works-dectranslatorhide.jsonl.gz")
unclear = {json.loads(l)["id"] for l in gzip.open(HIDE, "rt", encoding="utf-8") if len(json.loads(l).get("hidden_in_countries") or []) >= 245}
for b in books.values():
    b["translation"] = "Being checked" if b.get("classic_id") in unclear else ""
print(len(unclear), "unclear-translator books,", sum(1 for b in books.values() if b.get("translation")), "of them on the list")
rows = list(books.values()) + extra
cols = ["classic_id", "title", "author", "language", "translator", "source_url", "status", "pack",
        "site_address", "loaded_on", "hidden_in_countries", "note", "translation"]
os.makedirs(os.path.dirname(OUT), exist_ok=True)
with open(OUT, "w", encoding="utf-8", newline="") as f:
    wr = csv.DictWriter(f, fieldnames=cols); wr.writeheader()
    for r in rows:
        wr.writerow({c: r.get(c, "") for c in cols})
c = collections.Counter(r["status"] for r in rows)
for k, v in c.most_common(): print(f"{v}\t{k}")
print(len(rows), "rows")
dup = collections.Counter((r["source_url"], r["language"]) for r in rows if r["source_url"])
d = {k: v for k, v in dup.items() if v > 1}
print(len(d), "source_url+language pairs on more than one row,", sum(d.values()), "rows")
json.dump([[k[0], k[1], v] for k, v in d.items()], open(os.path.join(SCR, "status-dups.json"), "w"))
