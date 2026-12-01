"""Find Wikisource pages for translation rows that have no address (Job 3, 1 Dec 2026).

What it does: for each row of work/plan_tr.json that passes the translations rule and has no page,
asks that language's Wikisource (the language of the translation: en, de, fr, es, it) for the exact
translated title, titles that start with it and pages with it in their name (the same three steps as
tools/search_ws.py), and records each candidate's length, header author links and subpage count.
Nothing is accepted automatically: a person lists only sure matches (same work, same translator, a whole
text) in work/search_tr_accepted.tsv, then runs this with --accept.

Who calls it: a person.
    python3 tools/search_tr.py            # writes work/search_tr_candidates.json
    python3 tools/search_tr.py --accept   # copies the accepted pages into work/plan_tr.json
What comes next: tools/fetch_tr.py.
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import search_ws  # noqa: E402  (candidates_for and describe: the ar/fa search, same rules)

HERE = Path(__file__).resolve().parents[1]
WORK = HERE / "work"


def search():
    plan = json.load(open(WORK / "plan_tr.json"))
    out_path = WORK / "search_tr_candidates.json"
    results = json.load(open(out_path)) if out_path.exists() else {}
    for work in plan:
        if work["rule_fails"] or work.get("title") or work["id"] in results:
            continue
        row = work["row"]
        titles = search_ws.candidates_for(work["host"], row["translated_title"].strip())
        # Header author links on other wikis live in their own namespace numbers; describe() asks for
        # namespace 102 (ar/fa "author"), so on these wikis the author column may be empty.
        results[work["id"]] = {"title": row["translated_title"], "translator": row["translator"],
                               "author": row["author"], "candidates": search_ws.describe(work["host"], titles)}
        json.dump(results, open(out_path, "w"), ensure_ascii=False, indent=1)
        print(work["id"], len(titles), flush=True)


def accept():
    plan = json.load(open(WORK / "plan_tr.json"))
    accepted = {}
    for line in open(WORK / "search_tr_accepted.tsv", encoding="utf-8"):
        if line.strip() and not line.startswith("#"):
            work_id, title, why = line.rstrip("\n").split("\t")[:3]
            accepted[work_id] = (title, why)
    for work in plan:
        if work["id"] in accepted:
            work["title"], work["found"] = accepted[work["id"]]
    json.dump(plan, open(WORK / "plan_tr.json", "w"), ensure_ascii=False, indent=1)
    print("accepted", len(accepted))


if __name__ == "__main__":
    accept() if "--accept" in sys.argv else search()
