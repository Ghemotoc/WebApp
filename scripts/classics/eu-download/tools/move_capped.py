"""Set aside the saved works whose download stopped at the old 400-page limit, so they download again.

What it is for: until 1 Dec 2026 tools/wsfetch_eu.MAX_PAGES was 400, and a work with more subpages
(the Divan of Hafez, Heimskringla) was saved cut short without any warning. The word-for-word check
could not see it, because it compares a book with the same cut-short pages.
Who calls it: a person on the Mac that holds raw/eu/, before running tools/wsapi_eu.py again:
    python3 tools/move_capped.py            # moves the files and prints the languages to fetch again
    python3 tools/move_capped.py --list     # only lists them
What it does: moves raw/eu/<lang>/<id>.json to raw/eu/_capped_400/<lang>/ (nothing is deleted), so
wsapi_eu.py, which skips works already saved, downloads them again with the new limit.
"""
import glob
import json
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
RAW = os.path.join(HERE, "..", "raw", "eu")
OLD_LIMIT = 400


def capped_files():
    """Saved works with at least OLD_LIMIT subpages, or marked "capped" by the fetcher: (lang, path)."""
    found = []
    for path in sorted(glob.glob(os.path.join(RAW, "*", "*.json"))):
        language = os.path.basename(os.path.dirname(path))
        if language.startswith("_"):
            continue  # a folder of set-aside files, not a language
        try:
            record = json.load(open(path, encoding="utf-8"))
        except (OSError, ValueError) as error:
            print(f"could not read {path}: {error}", file=sys.stderr)
            continue
        # Scanned books are read page by page with no limit, so only linked subpages count.
        if record.get("from_scans"):
            continue
        # A file fetched since the limit was raised carries "capped"; an older one is judged by size.
        if record.get("capped") or ("capped" not in record and len(record.get("subpages", [])) >= OLD_LIMIT):
            found.append((language, path))
    return found


def main():
    """Move (or with --list only print) every capped work, then print the languages to fetch again."""
    only_list = "--list" in sys.argv[1:]
    found = capped_files()
    for language, path in found:
        print(language, os.path.basename(path))
        if not only_list:
            target = os.path.join(RAW, "_capped_400", language)
            os.makedirs(target, exist_ok=True)
            shutil.move(path, os.path.join(target, os.path.basename(path)))
    languages = sorted({language for language, _ in found})
    print(f"{len(found)} works; fetch again with: for l in {' '.join(languages)}; do python3 tools/wsapi_eu.py eu/rows.json $l; done")


if __name__ == "__main__":
    main()
