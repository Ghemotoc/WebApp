"""Add the country blocks from the worldwide research files to classics packs.

Classics load, 1 Dec 2026. The site is open worldwide, so each classic is hidden in the
countries where it is still under copyright (Robert, 30 Nov 2026: "if it should be blocked
somewhere, we block it, regardless of the lawyer"). The research thread worked the blocks out
per work in 02_research/2026-11-26_european-classics/worldwide/*.csv.

Who calls it: a person or the cloud session, after tools/clean_packs.py:
    python3 tools/add_country_blocks.py clean/*.jsonl.gz --worldwide <folder> --out ready/ \
        --rename clean/_report.json --free-from ../../../content/classics/free-from.csv
What it calls next: nothing. The packs then go to scripts/classics/build-load-sql.py, which
carries hidden_in_countries into stories.hidden_in_countries (load-classic.sql, Step 3b).

Rules (research README, steps 9 and 12):
- Only rows marked "Free worldwide" or "Free with blocks" are loaded; "Check" and "Not free"
  rows, and works with no research row, are left out and listed.
- blocked_countries (ISO codes joined by ";") becomes the pack field hidden_in_countries.
- free_from ("2035: CO ES; 2055: MX SO", 1 January of that year) is kept in the pack and in a
  repository list, so the blocks can be shortened each 1 January.
- The blocks are always read fresh from the current research files, never from older copies.
"""

import argparse
import csv
import gzip
import json
import sys
import urllib.parse
from pathlib import Path

LOADABLE = {"Free worldwide", "Free with blocks"}


def normalised_url(url):
    """Make two spellings of one Wikisource address compare equal (escapes, spaces, end slash)."""
    return urllib.parse.unquote(url or "").replace(" ", "_").strip().rstrip("/")


# From most to least restrictive: when two research rows share one address, the stricter wins.
STATUS_ORDER = ["Not free", "Check", "Free with blocks", "Free worldwide"]


def stricter(first, second):
    """Merge two research rows for one address, keeping the stricter answer.

    Inputs: two rows (dicts). Returns: a row with the stricter status, the blocks of both
    joined, and the later free_from. Strict reading throughout (research README).
    """
    rank = {status: position for position, status in enumerate(STATUS_ORDER)}
    keep = min((first, second), key=lambda row: rank.get(row["worldwide_status"], 0))
    blocks = set(filter(None, first["blocked_countries"].split(";"))) | set(
        filter(None, second["blocked_countries"].split(";")))
    merged = dict(keep)
    merged["blocked_countries"] = ";".join(sorted(blocks))
    if blocks and merged["worldwide_status"] == "Free worldwide":
        merged["worldwide_status"] = "Free with blocks"
    merged["free_from"] = max(first.get("free_from") or "", second.get("free_from") or "")
    return merged


def read_research(folder):
    """Index every research row by its Wikisource address.

    Inputs: the worldwide folder. Returns: {address: row}. When one address has two rows
    (two editions or lists), stricter() keeps the stricter answer.
    """
    rows_by_url = {}
    for csv_path in sorted(Path(folder).glob("*.csv")):
        with open(csv_path, encoding="utf-8") as handle:
            for row in csv.DictReader(handle):
                url = normalised_url(row.get("wikisource_url"))
                if not url or not row.get("worldwide_status"):
                    continue
                earlier = rows_by_url.get(url)
                rows_by_url[url] = stricter(earlier, row) if earlier else row
    return rows_by_url


def download_urls(rows_json_path, rename_report_path):
    """Map each pack id to the Wikisource address it was downloaded from.

    Inputs: eu/rows.json ({lang: [[id, host, page, author, research_row], ...]}) and the
    cleaner's report, whose "was" entries give the old id of a renamed work.
    """
    with open(rows_json_path, encoding="utf-8") as handle:
        rows = json.load(handle)
    url_by_id = {row[0]: row[4].get("wikisource_url") for rows_of_language in rows.values()
                 for row in rows_of_language}
    with open(rename_report_path, encoding="utf-8") as handle:
        for new_id, entry in json.load(handle).items():
            if "was" in entry:
                url_by_id[new_id] = url_by_id.get(entry["was"])
    return url_by_id


def main():
    """Read the packs, keep the loadable works with their blocks, list the rest."""
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("packs", nargs="+")
    parser.add_argument("--worldwide", required=True)
    parser.add_argument("--rows", default=str(Path(__file__).parents[1] / "eu" / "rows.json"))
    parser.add_argument("--rename", required=True, help="clean_packs.py report")
    parser.add_argument("--out", required=True)
    parser.add_argument("--free-from", required=True, help="CSV list of works with free_from")
    args = parser.parse_args()

    research = read_research(args.worldwide)
    url_by_id = download_urls(args.rows, args.rename)
    out_dir = Path(args.out)
    out_dir.mkdir(parents=True, exist_ok=True)
    left_out, free_from_rows, kept = [], [], 0

    for pack in args.packs:
        with gzip.open(pack, "rt", encoding="utf-8") as source, gzip.open(
                out_dir / Path(pack).name, "wt", encoding="utf-8") as sink:
            for line in source:
                work = json.loads(line)
                # Step 1: find the work's research row through its download address.
                row = research.get(normalised_url(url_by_id.get(work["id"])))
                status = row["worldwide_status"] if row else "no research row"
                if status not in LOADABLE:
                    left_out.append((work["id"], status))
                    continue
                # Step 2: copy the blocks and the dates they end.
                work["hidden_in_countries"] = [code for code in row["blocked_countries"].split(";") if code]
                if row.get("free_from"):
                    work["free_from"] = row["free_from"]
                    free_from_rows.append([work["id"], work["title"], row["free_from"],
                                           row.get("free_everywhere_from", "")])
                sink.write(json.dumps(work, ensure_ascii=False) + "\n")
                kept += 1

    # Step 3: the repository list that is read each 1 January to shorten the blocks.
    free_from_path = Path(args.free_from)
    existing = {}
    if free_from_path.exists():
        with open(free_from_path, encoding="utf-8") as handle:
            existing = {row[0]: row for row in csv.reader(handle)}
    existing.update({row[0]: row for row in free_from_rows})
    with open(free_from_path, "w", encoding="utf-8", newline="") as handle:
        writer = csv.writer(handle)
        header = existing.pop("id", ["id", "title", "free_from", "free_everywhere_from"])
        writer.writerow(header)
        writer.writerows(sorted(existing.values()))
    (out_dir / "_left_out.csv").write_text(
        "id,reason\n" + "".join(f"{work_id},{reason}\n" for work_id, reason in left_out),
        encoding="utf-8")
    print(f"kept {kept}, left out {len(left_out)}, with free_from {len(free_from_rows)}",
          file=sys.stderr)


if __name__ == "__main__":
    main()
