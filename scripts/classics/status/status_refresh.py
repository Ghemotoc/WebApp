"""31 Dec 2026 (coordinator 15:52 UTC): classics-status.csv and load-order.txt as live now. Runs build_status31.py's
output through: deleted pages marked Deleted, titles changed by address, and the Translation column with the outcome."""
import csv, gzip, json, os, re, collections
REPO = os.path.expanduser("~/Ghemotoc/classics-bulk-dec"); S = f"{REPO}/scripts/classics/status"; P = f"{REPO}/content/classics/bulk-2026-11"
LOG = os.path.expanduser("~/Ghemotoc/dec-raw/logs")
rows = list(csv.DictReader(open(os.path.expanduser("~/Ghemotoc/dec-raw/status31/classics-status.csv"), encoding="utf-8")))
cols = list(rows[0].keys())
order = [p for l in open(f"{LOG}/loaded-packs.txt") for p in l.split()]
# 1. pages deleted by a loaded pack
for r in rows:
    m = re.search(r"was live; (deleted|withdrawn) by pack (\S+)", r["note"])
    if m and m.group(2) in order: r["status"] = "Deleted (reason in note)" if m.group(1) == "deleted" else "Withdrawn (reason in note)"
# unclear-translator deletions (loaded dectranslatordelete a to c)
deleted_ut = {}
for p in order:
    f = f"{P}/works-{p}.jsonl.gz"
    if p.startswith("dectranslatordelete") and os.path.exists(f):
        for l in gzip.open(f, "rt", encoding="utf-8"):
            o = json.loads(l)["unclear_translator"]; deleted_ut[o["id"]] = (p, o.get("reason", ""))
# 2. titles changed by address, in load order
retitle = 0
key = collections.defaultdict(list)
for r in rows:
    if r["status"].startswith("Live") or r["status"].startswith("Hidden") or r["status"].startswith("Shown"): key[(r["title"], r["author"], r["language"])].append(r)
for p in order:
    f = f"{P}/works-{p}.jsonl.gz"
    if not os.path.exists(f): continue
    for l in gzip.open(f, "rt", encoding="utf-8"):
        if '"title_by_address"' not in l[:40]: continue
        o = json.loads(l)["title_by_address"]
        for r in key.get((o["title"], o["author"], o["language"]), []):
            if r["site_address"] in ("", o["slug"], "/s/" + o["slug"]) and len(key[(o["title"], o["author"], o["language"])]) == 1 or r["site_address"].endswith(o["slug"]):
                r["note"] = (r["note"] + "; " if r["note"] else "") + f"title was {r['title']} (changed by {p})"; r["title"] = o["to"]; retitle += 1
# 3. translation outcome
ut = {x["classic_id"]: x for x in csv.DictReader(open(f"{S}/unclear-translator-52.tsv", encoding="utf-8"), delimiter="\t")}
for r in rows:
    i = r["classic_id"]
    if i in deleted_ut:
        r["status"] = "Deleted (reason in note)"; why = deleted_ut[i][1].split("; ", 1)[-1]
        r["translation"] = "Translator unknown, " + ("original kept" if "original" in why and "no free original" not in why else "no free original")
        r["note"] = (r["note"] + "; " if r["note"] else "") + f"deleted by {deleted_ut[i][0]}: {why}"
    elif i in ut:
        t = ut[i]["translation"]
        r["translation"] = "Translator named" if t.startswith(("Shown", "Shown with")) else ("Translator unknown, original kept" if "original kept" in t else ("Translator unknown, no free original" if "no free original" in t else t))
    elif r["translator"]:
        r["translation"] = "Translator named"
# labelfix (23 Dec) is never loaded: every change in it was made by later packs (checked 31 Dec 2026)
for r in rows:
    if "details or labels wait in labelfix" in r["note"]:
        r["note"] = re.sub(r"(; )?details or labels wait in labelfix", "", r["note"]).strip("; ")
        r["note"] = (r["note"] + "; " if r["note"] else "") + "labelfix's title and author changes made by later packs"
        if r["status"] == "Live, to be repaired" and "wait" not in r["note"]: r["status"] = "Live"
# decopenlicence (run 52112956282, 27 Dec 2026): 8 translations shown under their open licence (read signed out 31 Dec)
if "decopenlicence" in order:
    for l in gzip.open(f"{P}/works-decopenlicence.jsonl.gz", "rt", encoding="utf-8"):
        o = json.loads(l).get("open_licence_show")
        for r in rows:
            if o and r["classic_id"] == o["id"]:
                r["status"] = "Live"; r["hidden_in_countries"] = ""; r["translation"] = "Translator named (open licence)"
                if o.get("new_title"): r["title"] = o["new_title"]
                r["note"] = (r["note"] + "; " if r["note"] else "") + "shown under its open licence by decopenlicence on 2026-12-27"
for r in rows:
    if r["translation"].startswith("Being checked"): r["translation"] = "Being checked: " + ("open licence" if "open licence" in r["translation"] else "our text differs from the printed source")
# The 534 waiting rows of the best-known writers' first group, sorted on 31 Dec 2026 (best-known-first-group-sorted.tsv):
# live ones lose their waiting row, left-out ones say why, the never-loaded ones stay waiting.
SORTED = list(csv.DictReader(open(f"{S}/best-known-first-group-sorted.tsv", encoding="utf-8"), delimiter="\t"))
sk = {(x["title"], x["author"], x["language"]): x for x in SORTED}
keep = []
for r in rows:
    x = sk.get((r["title"], r["author"], r["language"])) if r["status"] == "Waiting to load" and "best-known writers' first group" in r["note"] else None
    if x and x["outcome"] == "live": continue
    if x and x["outcome"] == "left out":
        r["status"] = "Not loaded (reason in note)"; r["classic_id"] = r["classic_id"] or x["classic_id"]
        r["note"] = "best-known writers' first group, left out on purpose: " + x["why or where"]
    if x and x["outcome"] == "never loaded":
        r["classic_id"] = r["classic_id"] or x["classic_id"]; r["note"] = r["note"] + "; never loaded: " + x["why or where"]
    keep.append(r)
print("first group: removed", len(rows) - len(keep), "live waiting rows"); rows = keep
with open(f"{S}/classics-status.csv", "w", encoding="utf-8", newline="") as f:
    w = csv.DictWriter(f, fieldnames=cols); w.writeheader(); w.writerows(rows)
# load-order.txt
old = [l.strip() for l in open(f"{S}/load-order.txt") if l.strip() and not l.startswith("#")]
first = old[:old.index("ancient")] if "ancient" in old else []
seen, seq = set(), []
for p in reversed(order):
    if p not in seen and os.path.exists(f"{P}/works-{p}.jsonl.gz"): seen.add(p); seq.append(p)
seq.reverse()
with open(f"{S}/load-order.txt", "w") as f:
    f.write("# Packs in load order (from the loop's loaded-packs.txt, 2026-12-31 16:00 UTC; a pack loaded twice stands at its last place); word-check.py takes each work's last pack.\n")
    f.write("# Packs loaded before this Mac's run log, first:\n" + "".join(p + "\n" for p in first if p not in seen) + "# Then the run log:\n" + "".join(p + "\n" for p in seq))
c = collections.Counter(r["status"] for r in rows)
print("rows", len(rows), "retitled", retitle, "packs in order", len(seq)); print(c.most_common()); print(collections.Counter(r["translation"] for r in rows).most_common())
