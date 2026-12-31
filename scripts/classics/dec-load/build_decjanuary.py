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
import csv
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
    "en-dec-leon-trotsky-selected-works-9bb3487a": ([1940, 1956], 1937, True,
                                                    "Leon Trotsky (1940), translated by Joseph Vanzler (John G. Wright, 1956); "
                                                    "Pioneer Publishers, New York, 1937; US renewal not found"),
}

# Lessons of October (the coordinator, 25 Dec 2026 09:18 UTC): opens on 1 January with the US, 18+
# and its historical note kept; Laura's extra countries for Lenin and Trotsky stay hidden on top of
# the term. Its row starts from the political pack's row, so the note, reason and translator stay.
BASE = {"en-dec-leon-trotsky-selected-works-9bb3487a": "works-decpolitical.jsonl.gz"}
EXTRA_HIDDEN = {"en-dec-leon-trotsky-selected-works-9bb3487a": ["ID", "KR", "UA"]}
RIGHTS_NOTE = {"en-dec-leon-trotsky-selected-works-9bb3487a": (
    "US renewal search, 25 Dec 2026: a 1937 book had to be renewed in 1964 or 1965. The Stanford "
    "Copyright Renewal Database answered with a bot check, so it was not used. Instead the Copyright "
    "Office's Catalog of Copyright Entries renewal lists for January-June and July-December of 1964 "
    "and 1965 (the Online Distributed Proofreading transcriptions, about 127,000 lines) were searched "
    "as text for Trotsky, Lessons of October, Pioneer Publishers, John G. Wright and Vanzler. No "
    "renewal was found; the only Trotsky entry is The Case of Leon Trotsky (the Dewey commission), "
    "another book. This was a text search of transcriptions, so an entry with a misread word could "
    "be missed: high confidence, not certainty.")}


# Rows kept as written, outside the country table (the coordinator, 28 Dec 2026 04:02 and 04:04 UTC).
# Kingdom of Promise: first printed in 1956, after the author's death (1951), so a late first printing
# on Laura's list; Russia counts from 1956 and opens on 1 January; GT and HN stay hidden until Laura answers.
FIXED_ROWS = [{
    "id": "en-dec-the-kingdom-of-promise-and-prophecy", "title": "The Kingdom of Promise and Prophecy",
    "author": "Robertson L. Whiteside", "author_died": 1951, "language": "en",
    "source_url": "https://www.gutenberg.org/ebooks/64683", "details_only": True, "flags_only": True, "chapters": [],
    "hidden_in_countries": ["AQ", "AS", "CI", "CO", "ER", "ES", "GN", "GQ", "GU", "MP", "MX", "PR", "SO", "SS", "UM", "US", "VI"],
    "free_from": "2032: CO ES GN GQ; 2051: CI; 2052: AQ AS ER GU MP MX PR SO SS UM US VI (US and territories: first printed 1956, after the author's death, so 1956 + 95 to the end of 2051 by Laura's table B)"}]
# Laura's table B (coordinator, 31 Dec 2026 16:57 UTC): US and territories hidden to the end of 2051; GT HN VC WS open on
# 1 January by their own rows in country-rules.csv (life + 75 ends in 2026; the 25-year posthumous term ended in 1981);
# Russia opens too (1956 + 70 ends in 2026).


def latest_records():
    found = {}
    for work_id, pack in BASE.items():
        for line in gzip.open(os.path.join(PACKS, pack), "rt", encoding="utf-8"):
            work = json.loads(line)
            if work.get("id") == work_id:
                found[work_id] = work
    for path in sorted(glob.glob(os.path.join(PACKS, "works-*.jsonl.gz"))):
        if path.endswith("works-decjanuary.jsonl.gz"):
            continue
        for line in gzip.open(path, "rt", encoding="utf-8"):
            if any(f'"{work_id}"' in line for work_id in BOOKS):
                work = json.loads(line)
                if work.get("id") in BOOKS and work.get("title"):
                    found.setdefault(work["id"], work)
    return found


CSV_RULES = {r['country_code']: r for r in csv.DictReader(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'country-rules.csv'), encoding='utf-8'))}


def main():
    records = latest_records()
    rows = []
    for work_id, (deaths, published, us_free, why) in BOOKS.items():
        work = records[work_id]
        hidden, _ = fc.countries(deaths, published, False, DAY)
        if us_free:
            hidden = [code for code in hidden if code not in fc.US_AND_TERRITORIES]
        hidden = sorted(set(hidden) | set(EXTRA_HIDDEN.get(work_id, [])))
        # France blocks there today stay until Laura's war-year list is answered (28 Dec 2026 04:35 UTC)
        france_kept = sorted(set(work.get("hidden_in_countries") or []) & set(fc.FRANCE) - set(hidden))
        # Laura settled the war years on 28 Dec 2026 (not added to the 70 years; only authors who died for France
        # stay hidden). The coordinator, 31 Dec 2026 18:01 UTC: open France and its territories for the 1956 books.
        if max(deaths) == 1956:
            france_kept = []
        hidden = sorted(set(hidden) | set(france_kept))
        years = {}
        for death in deaths:
            for code, year in fc.free_years(death, published).items():
                years[code] = max(years.get(code, 0), year)
        # The coordinator, 31 Dec 2026 17:02 UTC: test against country-rules.csv itself, because firstlist_countries
        # still uses 50 years for some countries (Jamaica is life + 95). A country not free there stays hidden.
        for code, rule in CSV_RULES.items():
            if code in fc.US_AND_TERRITORIES:
                continue
            until = max(deaths) + int(rule["term_years"])
            # Laura, 28 Dec 2026: Jamaica's 95 years count only for deaths in 1962 or later; earlier deaths are free there.
            if code == "JM" and max(deaths) <= 1961:
                continue
            if until >= DAY.year:
                if code not in hidden:
                    hidden = sorted(set(hidden) | {code})
                years[code] = max(years.get(code, 0), until + 1)
        by_year = {}
        for code in hidden:
            if code in EXTRA_HIDDEN.get(work_id, []) and years[code] <= DAY.year:
                continue
            if code in france_kept:
                continue
            by_year.setdefault(years[code], []).append(code)
        free_from = "; ".join(f"{year}: {' '.join(sorted(c))}" for year, c in sorted(by_year.items()))
        if work_id in BASE:
            row = dict(work)
        else:
            row = {key: work[key] for key in ("id", "title", "author", "author_died", "language", "source_url")}
        row.update(details_only=True, flags_only=True, chapters=[], hidden_in_countries=hidden, free_from=free_from)
        if france_kept:
            row["free_from"] += f"; held for Laura's war-year list: {' '.join(france_kept)}"
        if work_id in EXTRA_HIDDEN:
            row["free_from"] += f"; held by the safety lead's list: {' '.join(EXTRA_HIDDEN[work_id])}"
        if work_id in RIGHTS_NOTE:
            row["rights_note"] = RIGHTS_NOTE[work_id]
        rows.append(row)
        print(f"{work_id}: {len(work.get('hidden_in_countries', []))} hidden now, {len(hidden)} from 1 Jan 2027; {free_from}; {why}")
    rows.extend(FIXED_ROWS)
    with gzip.open(os.path.join(PACKS, "works-decjanuary.jsonl.gz"), "wt", encoding="utf-8") as out:
        for row in rows:
            out.write(json.dumps(row, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
