"""Download the translations that pass the rule and have a Wikisource page (Job 3, 1 Dec 2026).

What it does: for each work in work/plan_tr.json with no rule failure and a page, runs the same fetcher
as the Arabic and Persian job (tools/fetch_ws.py: subpages in contents order, linked contents pages,
editions pages, at most 2,000 parts, 2 s between requests). Raw records go to raw/ws/tr-<lang>/<id>.json.

Who calls it: a person, after tools/plan_tr.py (and tools/search_tr.py --accept):
    python3 tools/fetch_tr.py
What comes next: tools/repair_ws.py tr-en tr-de ... (parts that did not render), then tools/build_tr.py.
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import fetch_ws  # noqa: E402

HERE = Path(__file__).resolve().parents[1]


def main():
    for work in json.load(open(HERE / "work" / "plan_tr.json")):
        if work["rule_fails"] or not work.get("title"):
            continue
        out_dir = HERE / "raw" / "ws" / f"tr-{work['language']}"
        out_dir.mkdir(parents=True, exist_ok=True)
        # fetch_ws reads the row's original title only to pick a work on an author's page.
        work = dict(work, row=dict(work["row"], title_original=work["row"]["translated_title"]))
        try:
            summary = fetch_ws.fetch(work, out_dir)
            if summary:
                print(summary, flush=True)
        except Exception as error:  # one bad page must not stop the run; it is listed in the log
            print(f"{work['id']}: ERROR {error}", flush=True)


if __name__ == "__main__":
    main()
