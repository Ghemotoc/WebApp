"""Hidden countries for the decfirstlist books, by the same terms as the rest of the library
(the coordinator, 25 Dec 2026: "hidden only where protected"; translators count too).

The terms, as the library's free-from table (content/classics/free-from.csv) applies them to
Gibran, Barrie and Orwell, written as rules. A work is free in a country from 1 January of the
year given:
- Mexico, and Antarctica, Eritrea, Somalia and South Sudan (no term of their own, held to
  Mexico's): death + 101.  Cote d'Ivoire: death + 100.
- Spain, Colombia, Guinea and Equatorial Guinea: death + 81.  Guatemala, Honduras, Saint Vincent
  and the Grenadines and Samoa: death + 76.
- France and its overseas territories: death + 71, without war years (Laura, 28 Dec 2026: the
  Cour de cassation, 27 Feb 2007, held them absorbed by the 70 years).
- The US and its territories: publication + 96 (95 years from publication) for works
  published 1927 or later; earlier works are free there.
- Every other life + 70 country (prepare.LIFE_PLUS_70): death + 71. Japan and South Korea
  lengthened their terms without bringing back works already free: an author who died by 1967
  is free in Japan, by 1962 in South Korea; Canada (life + 70 from 30 Dec 2022) by 1971.
- Countries with 50 years after death: death + 51, so free for every author here but Christie.
- Peter Pan: Great Ormond Street Hospital's royalty right in the UK and the Crown dependencies
  never ends (as on the live Peter and Wendy).
The hidden list is every country whose free year is after today; free_from lists the years, so
the blocks can be shortened each 1 January.
Usage: python3 -I firstlist_countries.py <work dir>   (rewrites works/decfirstlist/<id>.json)
"""
import datetime
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from prepare import ALL_COUNTRIES, LIFE_PLUS_70, US_AND_TERRITORIES  # noqa: E402

FRANCE = ["BL", "FR", "GF", "GP", "MF", "MQ", "NC", "PF", "PM", "RE", "TF", "WF", "YT"]
MEXICO_LIKE = ["AQ", "ER", "MX", "SO", "SS"]
SPAIN_LIKE = ["CO", "ES", "GN", "GQ"]
GT_HN = ["GT", "HN", "VC", "WS"]  # life + 75 (Guatemala, Honduras, Saint Vincent, Samoa)
GOSH = ["GB", "GG", "IM", "JE"]
SPECIAL = set(FRANCE + MEXICO_LIKE + SPAIN_LIKE + GT_HN + ["CI"] + US_AND_TERRITORIES)

# id: (deaths that count: author and translator, first publication, Peter Pan right)
BOOKS = {
    "en-dec-ulysses": ([1941], 1922, False),
    "en-dec-the-mysterious-affair-at-styles": ([1976], 1920, False),
    "en-dec-the-secret-adversary": ([1976], 1922, False),
    "en-dec-winnie-the-pooh": ([1956], 1926, False),
    "en-dec-verses-1889-1896": ([1936], 1896, False),
    "en-dec-poems": ([1918], 1920, False),
    "en-dec-north-of-boston": ([1963], 1914, False),
    "en-dec-the-waste-land": ([1965], 1922, False),
    "en-dec-prufrock-and-other-observations": ([1965], 1917, False),
    "en-dec-salome": ([1900, 1945], 1894, False),  # translation credited to Lord Alfred Douglas, died 1945
    "en-dec-peter-pan-or-the-boy-who-would-not-grow-up": ([1937], 1928, True),
    "ro-dec-nuvele": ([1912], 1922, False),
    "ro-dec-cersetorii": ([1955], 1919, False),
    "ro-dec-pe-cine-a-iubit-alicia": ([1955], 1919, False),
    "ro-dec-de-doua-mii-de-ani": ([1945], 1934, False),
}


RULES_CSV = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "country-rules.csv")
# Where the script's own list gave a longer term than the table for a country Laura did not name,
# the longer term hides (the coordinator, 28 Dec 2026 04:17 UTC).
LONGER_IN_SCRIPT = {"BY": 70, "DZ": 70, "EG": 70, "SA": 70, "VE": 70, "ZA": 70}


def load_rules():
    """{country: term in years} from scripts/classics/country-rules.csv (Laura, 28 Dec 2026: every
    country from the table, never a default). A country of ALL_COUNTRIES missing from the table, or
    one without a term, stops the build."""
    import csv
    terms = {}
    for row in csv.DictReader(open(RULES_CSV, encoding="utf-8")):
        if row["term_years"].strip().isdigit():
            terms[row["country_code"]] = int(row["term_years"])
    missing = [code for code in ALL_COUNTRIES if code not in terms]
    if missing:
        raise SystemExit(f"country-rules.csv has no term for {' '.join(missing)}: add them before building")
    for code, years in LONGER_IN_SCRIPT.items():
        terms[code] = max(terms[code], years)
    return terms


RULES = load_rules()


# Japan's wartime additions (Laura, 31 Dec 2026 19:05 UTC; Peace Treaty special law): a work that existed by
# 28 April 1952 whose writer or translator was, in 1941 to 1952, a national of an Allied country gets these days
# on top of the term. The term ran to 31 December of the death year + 50; if that end plus the days was still to
# come on 30 December 2018, the work got life + 70 plus the days. So, for deaths by 1967, only the years below.
JP_WAR_DAYS = {"US": 3794, "GB": 3794, "FR": 3794, "CA": 3794, "AU": 3794, "NZ": 3794, "PK": 3794, "LK": 3794, "LB": 3794,
               "BR": 3816, "NL": 3844, "NO": 3846, "BE": 3910, "ZA": 3929, "GR": 4180}
JP_WAR_DEATHS = {"GR": (1957, 1967), "LB": (1956, 1967)}  # every other country of JP_WAR_DAYS: 1958 to 1967


def jp_free_year(death, nationality=None, written=None):
    """First free year in Japan. nationality: the person's country in 1941 to 1952 (None = not an Allied
    national, as before); written: the year the work existed (None = no date: counted as existing by 1952)."""
    import datetime as _dt
    days = JP_WAR_DAYS.get(nationality or "")
    if not days or (written is not None and written > 1952):
        return death + 51 if death <= 1967 else death + RULES["JP"] + 1
    low, high = JP_WAR_DEATHS.get(nationality, (1958, 1967))
    if death <= 1967 and not low <= death <= high:
        return death + 51
    return (_dt.date(death + 70, 12, 31) + _dt.timedelta(days=days)).year + 1


def free_years(death, published, nationality=None, written=None):
    """{country: first free year} for one death year and first publication.
    The table's term for every country, with the rules Laura keeps in the script: France and its
    territories count life + 70 without war years (28 Dec 2026); the US and its territories count 95 years from a printing in
    1927 or later; Japan (1967), South Korea (1962) and Canada (1971) did not bring back works
    already free; Jamaica's 95 years cover only authors who died in 1962 or later."""
    years = {}
    for code in ALL_COUNTRIES:
        term = RULES[code]
        if code in US_AND_TERRITORIES:
            years[code] = published + 96 if published >= 1927 else 0
        elif code in FRANCE:
            # No war years (Laura, 28 Dec 2026 04:35 UTC): the Cour de cassation (27 Feb 2007) held them
            # absorbed by the 70 years, so France and its territories count life + 70 like the rest.
            years[code] = death + term + 1
        elif code == "JP":
            years[code] = jp_free_year(death, nationality, published if written is None else written)
        elif code == "KR":
            years[code] = death + 51 if death <= 1962 else death + term + 1
        elif code == "CA":
            years[code] = death + 51 if death <= 1971 else death + term + 1
        elif code == "JM":
            years[code] = death + term + 1 if death >= 1962 else 0
        else:
            years[code] = death + term + 1
    return years


def countries(deaths, published, gosh, today, nationalities=None):
    """nationalities: one country code (1941 to 1952) per death, or None: Japan's war days (jp_free_year)."""
    years = {}
    for k, death in enumerate(deaths):
        nat = (nationalities or [None] * len(deaths))[k]
        for code, year in free_years(death, published, nat).items():
            years[code] = max(years.get(code, 0), year)
    hidden = sorted(code for code, year in years.items() if year > today.year)
    hidden = sorted(set(hidden) | (set(GOSH) if gosh else set()))
    by_year = {}
    for code in hidden:
        if gosh and code in GOSH:
            continue
        by_year.setdefault(years[code], []).append(code)
    free_from = "; ".join(f"{year}: {' '.join(sorted(codes))}" for year, codes in sorted(by_year.items()))
    return hidden, free_from


# Ulysses: Adult for its explicit scenes, behind the mature gate like the other such books (the
# coordinator, 25 Dec 2026), with no note.
EXTRA = {"en-dec-ulysses": {"mature_content": True}}


def main(work_dir):
    today = datetime.date(2026, 12, 25)
    folder = os.path.join(work_dir, "works", "decfirstlist")
    for work_id, (deaths, published, gosh) in BOOKS.items():
        path = os.path.join(folder, work_id + ".json")
        work = json.load(open(path, encoding="utf-8"))
        hidden, free_from = countries(deaths, published, gosh, today)
        work["hidden_in_countries"] = hidden
        if free_from:
            work["free_from"] = free_from
        else:
            work.pop("free_from", None)
        work.update(EXTRA.get(work_id, {}))
        json.dump(work, open(path, "w", encoding="utf-8"), ensure_ascii=False)
        print(f"{work_id}: {len(hidden)} hidden; {free_from or 'free everywhere'}"
              + ("; GB GG IM JE (Peter Pan right)" if gosh else ""))


if __name__ == "__main__":
    main(sys.argv[1])
