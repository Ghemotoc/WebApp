"""Plan the download of translations of Arabic and Persian classics (Job 3, 1 Dec 2026).

What it does: reads lists/translations__ar-fa.csv, keeps rows marked "Free worldwide" or "Free with
blocks", and checks the classics rule for translations on every row (coordinator for Robert, 1 Dec 2026):
  - the original author died in 1955 or earlier (an anonymous or ancient work, first published before
    1800, passes);
  - the translator died in 1955 or earlier, and the translation was first published before 1931;
  - any named editor died in 1955 or earlier (checked on the Wikisource page at build time,
    tools/build_tr.py, because the list names no editors).
Rows that fail are kept in the plan with the reason and are never downloaded. Each passing row gets an
id ("tr-<language of the translation>-" + the translated title as a slug) and its Wikisource page.

Who calls it: a person:
    python3 tools/plan_tr.py
What comes next: tools/search_tr.py (rows with no address), tools/fetch_tr.py, tools/build_tr.py.
Output: work/plan_tr.json = [{id, language, host, title, translator, rule_fails, row}, ...].
"""
import csv
import json
import re
import urllib.parse
from pathlib import Path

HERE = Path(__file__).resolve().parents[1]
LOADABLE = {"Free worldwide", "Free with blocks"}


def year(text):
    """The first three- or four-digit year in a cell, or None."""
    found = re.search(r"\d{3,4}", text or "")
    return int(found.group()) if found else None


def rule_fails(row):
    """The reasons a row breaks the translations rule (an empty list when it passes)."""
    fails = []
    author_died, first_published = year(row["author_death_year"]), year(row["original_first_published_year"])
    if author_died and author_died > 1955:
        fails.append(f"author died {author_died}")
    if not author_died and not (first_published and first_published < 1800) and row["author"].strip() != "Anonymous":
        fails.append("author's death year unknown")
    translator_died, translated = year(row["translator_death_year"]), year(row["translation_published_year"])
    if translator_died is None:
        fails.append(f"translator's death year unknown ({row['translator'].strip()})")
    elif translator_died > 1955:
        fails.append(f"translator {row['translator'].strip()} died {translator_died}")
    if translated is None:
        fails.append("year of the translation unknown")
    elif translated > 1930:
        fails.append(f"translation first published {translated}")
    return fails


# Ids given by hand at review (commit dcdb9d02, 1 Dec 2026), by the row's translated title.
ID_OVERRIDES = {
    "Рубайи (перевод Величко)": "tr-ru-rubaiyat-velichko",
    "Рустем и Зораб": "tr-ru-rustem-and-zorab",
}
CYRILLIC = dict(zip("абвгдеёжзийклмнопрстуфхцчшщъыьэюяіѣѳѵ",
                    ["a", "b", "v", "g", "d", "e", "e", "zh", "z", "i", "i", "k", "l", "m", "n", "o", "p", "r", "s",
                     "t", "u", "f", "kh", "ts", "ch", "sh", "shch", "", "y", "", "e", "iu", "ia", "i", "e", "f", "i"]))


def slug(text):
    """Latin letters and digits only, as in the other packs' ids; Cyrillic is written in Latin letters."""
    latin = "".join(CYRILLIC.get(letter, letter) for letter in text.lower())
    return re.sub(r"[^a-z0-9]+", "-", latin).strip("-")[:60].strip("-")


def main():
    plan, used = [], set()
    for number, row in enumerate(csv.DictReader(open(HERE / "lists" / "translations__ar-fa.csv", encoding="utf-8")), 2):
        if row["worldwide_status"] not in LOADABLE:
            continue
        language = row["target_language_code"]
        work_id = ID_OVERRIDES.get(row["translated_title"].strip()) or \
            f"tr-{language}-" + (slug(row["translated_title"]) or f"row-{number}")
        base, counter = work_id, 2
        while work_id in used:
            work_id, counter = f"{base}-{counter}", counter + 1
        used.add(work_id)
        url = row["wikisource_url"].strip()
        title = urllib.parse.unquote(url.split("/wiki/", 1)[1]).replace("_", " ") if "/wiki/" in url else None
        host = urllib.parse.urlparse(url).netloc if url else f"{language}.wikisource.org"
        plan.append({"id": work_id, "language": language, "host": host, "title": title,
                     "translator": row["translator"].strip(), "rule_fails": rule_fails(row),
                     "author": row["author"], "origin": "linked" if url else "unlinked", "row": row})
    (HERE / "work").mkdir(exist_ok=True)
    previous = HERE / "work" / "plan_tr.json"
    if previous.exists():  # keep pages accepted from the search
        found = {w["id"]: w for w in json.load(open(previous)) if w.get("found")}
        for work in plan:
            if work["id"] in found:
                work.update(title=found[work["id"]]["title"], host=found[work["id"]]["host"], found=found[work["id"]]["found"])
    json.dump(plan, open(previous, "w"), ensure_ascii=False, indent=1)
    passing = [w for w in plan if not w["rule_fails"]]
    print(len(plan), "rows;", len(passing), "pass the rule;", sum(1 for w in passing if w["title"]), "of them linked")


if __name__ == "__main__":
    main()
