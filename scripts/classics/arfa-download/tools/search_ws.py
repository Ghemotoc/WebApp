"""Find Wikisource pages for list rows that have no address (Job 2, 1 Dec 2026).

What it does: for every "unlinked" row in work/plan.json (135 Arabic, 74 Persian), asks the wiki
whether a page has the row's original title, then runs the API's full-text search on the title and
collects up to eight candidate pages. For each candidate it records the page length, the author
pages its header links to (namespace 102: "مؤلف:" on ar, "پدیدآورنده:" on fa) and how many
subpages it has. Nothing is accepted automatically: a person reads work/search_candidates.json and
lists only the sure matches (same work, same author, a whole edition) in work/search_accepted.tsv.

Who calls it: a person.
    python3 tools/search_ws.py            # search, writes work/search_candidates.json
    python3 tools/search_ws.py --accept   # copies the accepted pages into work/plan.json
What comes next: tools/fetch_ws.py downloads the accepted pages with the others.
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from wsapi_arfa import api, query_all  # noqa: E402

HERE = Path(__file__).resolve().parents[1]
WORK = HERE / "work"
AUTHOR_NAMESPACE = 102


def candidates_for(host, title):
    """Candidate page titles for one row, best first: the exact title, titles that start with it
    ("ديوان الخنساء (مطبعة التقدم، 1930)"), then pages with the title's words in their name.
    (Full-text search was tried first and returned mostly magazine articles that quote the title.)"""
    found = []

    def add(name):
        if name not in found:
            found.append(name)
    # Step 1: a page with exactly this title (following a redirect).
    exact = api(host, {"action": "query", "titles": title, "redirects": "1"})
    page = (exact.get("query", {}).get("pages") or [{}])[0]
    if page and not page.get("missing") and "title" in page:
        add(page["title"])
    # Step 2: titles that start with the row's title.
    prefixed = api(host, {"action": "query", "list": "prefixsearch", "pssearch": title, "psnamespace": "0", "pslimit": "8"})
    for hit in prefixed.get("query", {}).get("prefixsearch", []):
        if "/" not in hit["title"]:
            add(hit["title"])
    # Step 3: pages whose title holds the row's title as a phrase.
    hits = api(host, {"action": "query", "list": "search", "srsearch": f'intitle:"{title}"', "srnamespace": "0",
                      "srlimit": "8", "srprop": ""})
    for hit in hits.get("query", {}).get("search", []):
        if "/" not in hit["title"]:
            add(hit["title"])
    return found[:8]


def describe(host, titles):
    """Length, header author links and subpage count of each candidate page."""
    if not titles:
        return []
    data = api(host, {"action": "query", "titles": "|".join(titles), "prop": "info|links",
                      "plnamespace": str(AUTHOR_NAMESPACE), "pllimit": "max"})
    by_title = {p["title"]: p for p in data.get("query", {}).get("pages", [])}
    described = []
    for position, title in enumerate(titles):
        page = by_title.get(title, {})
        # Subpages only for the first four candidates, to keep the request count down.
        subpages = query_all(host, {"list": "allpages", "apprefix": title + "/", "aplimit": "max",
                                    "apnamespace": "0"}, "allpages") if position < 3 else []
        described.append({"title": title, "length": page.get("length"),
                          "authors": [link["title"] for link in page.get("links", [])],
                          "subpages": len(subpages)})
    return described


def search():
    plan = json.load(open(WORK / "plan.json"))
    out_path = WORK / "search_candidates.json"
    results = json.load(open(out_path)) if out_path.exists() else {}
    for language, works in plan.items():
        for work in works:
            # Only rows with no address, and each only once (a restart skips done rows).
            # Rows that name an author's page instead of a work are searched as well.
            unlinked = work["origin"] == "unlinked" or (work.get("title") or "").startswith(("مؤلف:", "پدیدآورنده:"))
            if not unlinked or work["id"] in results:
                continue
            row = work["row"]
            titles = candidates_for(work["host"], row["title_original"].strip())
            results[work["id"]] = {"language": language, "title": row["title_original"],
                                   "english": row["title_english"], "author": row["author"],
                                   "kind": row["kind"], "candidates": describe(work["host"], titles)}
            json.dump(results, open(out_path, "w"), ensure_ascii=False, indent=1)
            print(work["id"], len(titles), flush=True)


def accept():
    """Copy the person's accepted matches (id <TAB> page title <TAB> why) into plan.json."""
    plan = json.load(open(WORK / "plan.json"))
    accepted = {}
    for line in open(WORK / "search_accepted.tsv", encoding="utf-8"):
        if line.strip() and not line.startswith("#"):
            work_id, title, why = line.rstrip("\n").split("\t")[:3]
            accepted[work_id] = (title, why)
    for works in plan.values():
        for work in works:
            if work["id"] in accepted:
                work["title"], work["found"] = accepted[work["id"]][0], accepted[work["id"]][1]
    json.dump(plan, open(WORK / "plan.json", "w"), ensure_ascii=False, indent=1)
    print("accepted", len(accepted))


if __name__ == "__main__":
    accept() if "--accept" in sys.argv else search()
