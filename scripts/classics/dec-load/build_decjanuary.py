"""works-decjanuary: details-only rows for 1 January 2027, the day the books of authors who died in
1956 come free where the term is 70 years after death (the coordinator, 25 Dec 2026: Winnie-the-Pooh
first, then every other live book by an author who died in 1956, each through the country table with
co-authors and translators included; nothing loads before 1 January).

Each row carries only the hidden countries and free_from as firstlist_countries.py works them out
for 1 January 2027 (hidden only where still protected). Books whose US copyright was not renewed
(the catalogue's own note, checked in each text) are free in the US whatever their date.

Usage: python3 -I build_decjanuary.py
Writes content/classics/bulk-2026-11/works-decjanuary.jsonl.gz and prints one line a book.
"""
import datetime
import glob
import gzip
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import firstlist_countries as fc  # noqa: E402

ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
PACKS = os.path.join(ROOT, "content", "classics", "bulk-2026-11")
DAY = datetime.date(2027, 1, 1)

# id: (death years that count, first publication, US free by non-renewal, why)
BOOKS = {
    "en-dec-winnie-the-pooh": ([1956], 1926, False, "A. A. Milne (died 1956); 1926, free in the US by date"),
    "en-dec-expedition-to-pluto": ([1956, 1972], 1939, True,
                                   "Fletcher Pratt (1956) with Laurence Manning (1972); Planet Stories, winter 1939; US renewal not found"),
    "en-dec-potemkin-village": ([1956], 1953, True, "Fletcher Pratt (1956); 1953; US renewal not found"),
    "en-dec-the-blue-star": ([1956], 1952, True, "Fletcher Pratt (1956); Twayne, 1952; US renewal not found"),
    "en-dec-the-onslaught-from-rigel": ([1956], 1932, True, "Fletcher Pratt (1956); 1932; US renewal not found"),
    "en-dec-lola": ([1956], 1915, False, "Owen Davis (1956); 1915, free in the US by date"),
    "en-dec-rhythm-rides-the-rocket": ([1956], 1940, True,
                                       "Bob Olsen (1956); Future Fiction, 1940 (the text carries no date; taken as before 1948); "
                                       "no illustrations in our text, so Frank R. Paul (1963) does not count; US renewal not found"),
    "en-dec-wanted7-fearless-engineers": ([1956], 1939, True,
                                          "Frederick Orlin Tremaine (1956); Amazing Stories, February 1939; US renewal not found"),
}


def latest_records():
    found = {}
    for path in sorted(glob.glob(os.path.join(PACKS, "works-*.jsonl.gz"))):
        if path.endswith("works-decjanuary.jsonl.gz"):
            continue
        for line in gzip.open(path, "rt", encoding="utf-8"):
            if any(f'"{work_id}"' in line for work_id in BOOKS):
                work = json.loads(line)
                if work.get("id") in BOOKS and work.get("title"):
                    found.setdefault(work["id"], work)
    return found


def main():
    records = latest_records()
    rows = []
    for work_id, (deaths, published, us_free, why) in BOOKS.items():
        work = records[work_id]
        hidden, _ = fc.countries(deaths, published, False, DAY)
        if us_free:
            hidden = [code for code in hidden if code not in fc.US_AND_TERRITORIES]
        years = {}
        for death in deaths:
            for code, year in fc.free_years(death, published).items():
                years[code] = max(years.get(code, 0), year)
        by_year = {}
        for code in hidden:
            by_year.setdefault(years[code], []).append(code)
        free_from = "; ".join(f"{year}: {' '.join(sorted(c))}" for year, c in sorted(by_year.items()))
        row = {key: work[key] for key in ("id", "title", "author", "author_died", "language", "source_url")}
        row.update(details_only=True, flags_only=True, chapters=[], hidden_in_countries=hidden, free_from=free_from)
        rows.append(row)
        print(f"{work_id}: {len(work.get('hidden_in_countries', []))} hidden now, {len(hidden)} from 1 Jan 2027; {free_from}; {why}")
    with gzip.open(os.path.join(PACKS, "works-decjanuary.jsonl.gz"), "wt", encoding="utf-8") as out:
        for row in rows:
            out.write(json.dumps(row, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
