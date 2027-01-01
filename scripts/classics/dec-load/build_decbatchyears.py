"""decbatchyears: first-publication years set by address, where the source page shows the first printing.

One first_published_by_address line for each book: the live book's address (from the site map on the laptop,
the one address whose name is the book's title), id, title and language, "was" = the year it has now, "to" =
the year of the first printing. It prints, for each line, whether the US answer of classic_free_markets changes
(year + 95 before this year), so that list can be read before a load. The site map names a book with a title in
another script only "story-" and a code: those addresses were read from the public site (ADDRESSES).
Usage: python3 -I build_decbatchyears.py <out .jsonl.gz> <slugs.txt>"""
import datetime, gzip, json, os, re, sys, unicodedata
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from live_now import live  # noqa: E402

REASON = "first printing shown on the source page"
YEARS = {  # id: first printing
    "af-dec-kampstories": 1924,
    "en-dec-the-st-gregory-hymnal-and-catholic-choir-book": 1920,
    "en-dec-thy-sea-is-great-our-boats-are-small-and-other-hymns-of-to-d": 1922,
    "en-dec-the-transvaal-from-within-a-private-record-of-public-affairs": 1899,
    "en-dec-book-of-hymns-for-public-and-private-devotion": 1848,
    "en-dec-the-christian-year": 1827,
    "en-dec-the-interesting-narrative-of-the-life-of-olaudah-equiano-or": 1789,
    "en-dec-hesiod-the-homeric-hymns-and-homerica": 1914,
    "af-dec-iets-oor-die-boesmankultuur": 1920,
    "as-dec-45b6478cad": 1915,
    "as-dec-88cbb16a4c": 1861,
    "en-dec-hymns-from-the-morningland": 1911,
    "en-dec-the-otterbein-hymnal": 1892,
    "en-dec-sumerian-liturgies-and-psalms-2": 1919,
    "sv-dec-jubelklangen": 1896,
    "af-dec-boesman-stories-deel-1-mitologie-en-legendes": 1919,
    "af-dec-boesman-stories-deel-3-die-boesman-self-sy-sedes-gewoontes-e": 1921,
    "af-dec-boesman-stories-deel-4-gemengde-vertellings-mees-van-n-awont": 1921,
    "en-dec-the-outspan-tales-of-south-africa": 1897,
    "en-dec-cousin-hattys-hymns-and-twilight-stories": 1851,
    "en-dec-hymns-of-the-early-church": 1896,
    "en-dec-indian-methodist-hymn-book": 1898,
    "en-dec-sacred-hymns-from-the-german": 1841,
    "en-dec-paul-gerhardts-spiritual-songs": 1867,
}

ADDRESSES = {"as-dec-45b6478cad": "story-u1xszj", "as-dec-88cbb16a4c": "story-z4gycu"}


def slugify(t):
    t = unicodedata.normalize("NFKD", t.lower())
    t = "".join(c for c in t if not unicodedata.combining(c))
    return re.sub(r"[^a-z0-9\u0980-\u0fff]+", "-", t).strip("-")


def main(out, slugs_file):
    slugs = [s.strip() for s in open(slugs_file, encoding="utf-8") if s.strip() and "/" not in s]
    L = live(list(YEARS)); rows = []; this_year = datetime.date.today().year; problems = []
    for i, year_to in YEARS.items():
        o = L[i]; r = o["row"]
        if o["gone"] or not o["chapters"]: problems.append((i, "not live")); continue
        was = r.get("first_published")
        base = slugify(r["title"])
        hits = [ADDRESSES[i]] if i in ADDRESSES else [s for s in slugs if re.fullmatch(re.escape(base[:60].rstrip("-")) + r"-[a-z0-9]{6}", s)]
        if len(hits) != 1 or not isinstance(was, int): problems.append((i, f"address {hits} year {was}")); continue
        us_before, us_after = was + 95 < this_year, year_to + 95 < this_year
        print(f"{hits[0]} | {r['title'][:45]} | {was} -> {year_to} | US free {us_before} -> {us_after}")
        rows.append({"first_published_by_address": {"slug": hits[0], "id": i, "title": r["title"],
                     "language": r["language"], "was": was, "to": year_to, "reason": REASON}})
    for p in problems: print("PROBLEM", *p)
    assert not problems
    with gzip.open(out, "wt", encoding="utf-8") as fh:
        for row in rows: fh.write(json.dumps(row, ensure_ascii=False) + "\n")
    print(len(rows), "rows")


if __name__ == "__main__":
    main(*sys.argv[1:3])
