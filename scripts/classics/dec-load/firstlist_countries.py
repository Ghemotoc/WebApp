"""Hidden countries for the decfirstlist books, by the same terms as the rest of the library
(the coordinator, 25 Dec 2026: "hidden only where protected"; translators count too).

The terms, as the library's free-from table (content/classics/free-from.csv) applies them to
Gibran, Barrie and Orwell, written as rules. A work is free in a country from 1 January of the
year given:
- Mexico, and Antarctica, Eritrea, Somalia and South Sudan (no term of their own, held to
  Mexico's): death + 101.  Cote d'Ivoire: death + 100.
- Spain, Colombia, Guinea and Equatorial Guinea: death + 81.  Guatemala, Honduras, Saint Vincent
  and the Grenadines and Samoa: death + 76.
- France and its overseas territories: death + 71, plus the war extensions for works published
  before them (6 years 152 days for the First World War, before 1921; 8 years 120 days for the
  Second, before 1948).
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


def free_years(death, published):
    """{country: first free year} for one death year and first publication."""
    years = {}
    for code in MEXICO_LIKE:
        years[code] = death + 101
    years["CI"] = death + 100
    for code in SPAIN_LIKE:
        years[code] = death + 81
    for code in GT_HN:
        years[code] = death + 76
    extension = (6 + 152 / 365 if published < 1921 else 0) + (8 + 120 / 365 if published < 1948 else 0)
    france = int(death + 71 + extension + 0.999)  # free from the 1 January after the extension ends
    for code in FRANCE:
        years[code] = france
    for code in US_AND_TERRITORIES:
        years[code] = published + 96 if published >= 1927 else 0
    for code in LIFE_PLUS_70:
        if code in SPECIAL:
            continue
        years[code] = death + 71
    if death <= 1967:
        years["JP"] = death + 51
    if death <= 1962:
        years["KR"] = death + 51
    years["CA"] = death + 71 if death >= 1972 else death + 51
    for code in ALL_COUNTRIES:
        years.setdefault(code, death + 51)
    return years


def countries(deaths, published, gosh, today):
    years = {}
    for death in deaths:
        for code, year in free_years(death, published).items():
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
