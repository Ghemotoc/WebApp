"""Fetch again, one at a time, the parts that did not render in a batch (Job 2, 1 Dec 2026).

What it does: fetch_ws.py renders up to twenty parts in one API call. A heavy part (a long page of
quatrains with many templates) can pass the wiki's size limit inside a batch and then shows only its
own name. This script finds such parts in the saved records (raw/ws/<lang>/*.json), renders each
on its own (action=parse on the page) and saves the record again. Same pace and rules as the
fetcher (tools/wsapi_arfa.py: 2 s between requests, back off when asked).

Who calls it: a person, after tools/fetch_ws.py, before tools/build_ws.py:
    python3 tools/repair_ws.py ar fa
What comes next: tools/build_ws.py.
"""
import glob
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from wsapi_arfa import parse_page  # noqa: E402
import convert_ws  # noqa: E402
import build_eu  # noqa: E402

HERE = Path(__file__).resolve().parents[1]


def did_not_render(page):
    """True when a part shows only its own name, the sign of a page the wiki could not draw."""
    chapters = convert_ws.convert({"html": page["html"]}, "x")
    text = "\n\n".join(body for _, body in chapters)
    return not text.strip() or build_eu.page_did_not_render(text)


def main(languages):
    for language in languages:
        for path in sorted(glob.glob(str(HERE / "raw" / "ws" / language / "*.json"))):
            record = json.load(open(path))
            if record.get("missing"):
                continue
            fixed = 0
            for page in record.get("subpages", []):
                if not did_not_render(page):
                    continue
                # One part on its own: the page's own render has the full size allowance.
                rendered = parse_page(record["host"], page["title"])
                if rendered:
                    page["html"] = rendered[2]
                    fixed += 1
            if fixed:
                json.dump(record, open(path, "w"), ensure_ascii=False)
                print(f"{Path(path).stem}: {fixed} parts fetched again", flush=True)


if __name__ == "__main__":
    main(sys.argv[1:])
