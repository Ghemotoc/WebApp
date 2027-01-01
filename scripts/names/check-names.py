"""Check the files of names for characters before anything reaches the database (S1-E3-28, last
names S1-E3-34).

What it is for: the workflow "Load names" adds these files to the live database, so a damaged file
has to stop here, with a message a person understands (Quinn, 31 Dec 2026).
Who calls it: .github/workflows/load-names.yml, scripts/names/check-names.test.ts, or a person:
python3 scripts/names/check-names.py [<folder>]. The folder is content/names when none is given.
What it calls next: nothing. scripts/names/load-names.sql does the loading.
What can go wrong: any problem ends the run with exit code 1 and one line for each problem, at most
twenty. Nothing is ever written.

The files, described in content/names/README.md: first-names.csv, last-names.csv,
removed-last-names.csv, languages.jsonl, first-name-meanings.csv, meaning-words.jsonl,
search-words.csv and wrong-languages.csv.
"""
import csv
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_FOLDER = os.path.join(HERE, "..", "..", "content", "names")
# The languages of the website, as in src/schemas/interfaceLanguages.ts.
SITE_LANGUAGES = {"en", "ro", "sv", "nb", "da", "de", "fr", "es", "it", "pt"}
# What LANGUAGES writes for each language of names, in each language of the website.
LANGUAGE_WORDS = {"label", "names", "first_one", "first_many", "last_one", "last_many"}
# The longest name in the list of 1 January 2027 has 21 letters; the table takes 60.
LONGEST_NAME = 60
LONGEST_MEANING_WORD = 60
# Fewer names than this means that the file was cut off on its way.
FEWEST_NAMES = 50_000
FEWEST_LAST_NAMES = 100_000
NAME_COLUMNS = ["name", "languages", "never_random"]
MOST_MESSAGES = 20


def read_table(folder, file_name, columns, problems):
    """Read a CSV file and check its columns. Returns its rows, or none when the columns are wrong."""
    with open(os.path.join(folder, file_name), encoding="utf-8", newline="") as file:
        reader = csv.DictReader(file)
        if reader.fieldnames != columns:
            problems.append(f"{file_name}: the columns must be {', '.join(columns)}.")
            return []
        return list(reader)


def read_lines(folder, file_name, problems):
    """Read a file with one JSON object a line. Returns the objects that could be read."""
    objects = []
    with open(os.path.join(folder, file_name), encoding="utf-8") as file:
        for number, line in enumerate(file, 1):
            try:
                objects.append(json.loads(line))
            except json.JSONDecodeError:
                problems.append(f"{file_name}, line {number}: not a JSON object.")
    return objects


def check_names(file_name, rows, fewest, problems):
    """Check every name: one row each, not too long, no spaces around it, no unknown mark."""
    if len(rows) < fewest:
        problems.append(f"{file_name}: {len(rows)} names, expected at least {fewest}.")
    seen = set()
    for number, row in enumerate(rows, 2):
        name = row["name"]
        if not name or name != name.strip() or len(name) > LONGEST_NAME:
            problems.append(f"{file_name}, line {number}: a name has 1 to {LONGEST_NAME} signs and no space around it.")
        if name in seen:
            problems.append(f"{file_name}, line {number}: {name} is in the list twice.")
        if row["never_random"] not in ("", "yes"):
            problems.append(f"{file_name}, line {number}: never_random is empty or yes.")
        seen.add(name)
    return seen


def check_first_names(rows, problems):
    """Check that no word and no last name stands among the first names (Sasha, 1 Jan 2027)."""
    for number, row in enumerate(rows, 2):
        name = row["name"]
        # Python calls Georgian letters small, but that alphabet has no capitals.
        starts_small = name[:1].islower() and not "\u10d0" <= name[:1] <= "\u10ff"
        if starts_small or re.search(r"s(dotter|datter|dóttir)$", name):
            problems.append(f"first-names.csv, line {number}: {name} is no first name.")


def check_removed(removed, problems):
    """Check the list of removed names: one name a line, so that the loader finds each of them (S1-E3-40)."""
    seen = set()
    for number, row in enumerate(removed, 2):
        name = row["name"] or ""
        if not name or name != name.strip() or len(name) > LONGEST_NAME or None in row:
            problems.append(f"removed-last-names.csv, line {number}: write one name, without a space around it.")
        if name.casefold() in seen:
            problems.append(f"removed-last-names.csv, line {number}: {name} is in the list twice.")
        seen.add(name.casefold())


def check_last_names(rows, removed, problems):
    """Check that a last name that was taken out didn't come back, in capitals or small letters."""
    gone = {row["name"].casefold() for row in removed}
    for number, row in enumerate(rows, 2):
        if row["name"].casefold() in gone:
            problems.append(f"last-names.csv, line {number}: {row['name']} was taken out (removed-last-names.csv).")


def check_wrong_languages(rows, wrong, problems):
    """Check that a language that we found to be wrong didn't come back with a newer list."""
    used = {row["name"]: row["languages"].split(";") for row in rows}
    for row in wrong:
        if row["language"] in used.get(row["name"], []):
            problems.append(f"first-names.csv: {row['name']} is not {row['language']} (wrong-languages.csv).")


def check_languages(languages, problems):
    """Check every language: an address of its own and its words in every language of the website."""
    slugs = set()
    for language in languages:
        label = language.get("label", "?")
        if not re.fullmatch(r"[a-z]+(-[a-z]+)*", language.get("slug", "")) or language["slug"] in slugs:
            problems.append(f"languages.jsonl, {label}: the slug is missing, wrong or used twice.")
        slugs.add(language.get("slug"))
        words = language.get("words", {})
        complete = set(words) == SITE_LANGUAGES and all(
            set(texts) == LANGUAGE_WORDS and all(texts.values()) for texts in words.values())
        if not complete:
            problems.append(f"languages.jsonl, {label}: the words of a language of the website are missing.")
        if not set(language.get("own_letters", {}).values()) <= set(language.get("alphabet", [])):
            problems.append(f"languages.jsonl, {label}: a letter of its own is missing from the alphabet.")


def check_meanings(rows, words, names, problems):
    """Check every meaning: a name on the list, known words and one source, or 'uncertain'."""
    known = {word.get("en") for word in words}
    if len(known) < len(words) or None in known:
        problems.append("meaning-words.jsonl: an English word is missing or there twice.")
    if any(len(text) > LONGEST_MEANING_WORD for word in words for text in word.values()):
        problems.append(f"meaning-words.jsonl: a text is longer than {LONGEST_MEANING_WORD} signs.")
    seen = set()
    for number, row in enumerate(rows, 2):
        where = f"first-name-meanings.csv, line {number}"
        parts = [part for part in row["meaning"].split(";") if part]
        if row["name"] not in names or row["name"] in seen:
            problems.append(f"{where}: {row['name']} is not in the list of names, or is here twice.")
        if not set(parts) <= known:
            problems.append(f"{where}: a word is missing from meaning-words.jsonl.")
        # Sources that disagree give no meaning, and a meaning always has its source (Laura).
        if row["is_uncertain"] not in ("", "yes") or (row["is_uncertain"] == "yes") == bool(parts):
            problems.append(f"{where}: give a meaning, or yes under is_uncertain, never both.")
        if not row["source"].startswith("https://"):
            problems.append(f"{where}: the source must be a link that starts with https://.")
        seen.add(row["name"])


def check_search_words(rows, words, problems):
    """Check the other words that find a meaning: a known meaning, a language and one row for both."""
    known = {word.get("en") for word in words}
    seen = set()
    for number, row in enumerate(rows, 2):
        where = f"search-words.csv, line {number}"
        if row["meaning"] not in known or row["language"] not in SITE_LANGUAGES:
            problems.append(f"{where}: the meaning is not in meaning-words.jsonl, or the language is unknown.")
        if (row["meaning"], row["language"]) in seen:
            problems.append(f"{where}: {row['meaning']} has two rows in {row['language']}.")
        # The loader splits at single spaces, so a comma would become a part of a word.
        if not row["words"] or " ".join(row["words"].split()) != row["words"] or "," in row["words"]:
            problems.append(f"{where}: write the words with one space between them, without commas.")
        seen.add((row["meaning"], row["language"]))


def main():
    """Check the files and say what is wrong, or how many names are ready."""
    folder = sys.argv[1] if len(sys.argv) > 1 else DEFAULT_FOLDER
    # A test gives one number for both lists.
    fewest_first = int(sys.argv[2]) if len(sys.argv) > 2 else FEWEST_NAMES
    fewest_last = int(sys.argv[2]) if len(sys.argv) > 2 else FEWEST_LAST_NAMES
    problems = []
    rows = read_table(folder, "first-names.csv", NAME_COLUMNS, problems)
    names = check_names("first-names.csv", rows, fewest_first, problems)
    check_first_names(rows, problems)
    last_rows = read_table(folder, "last-names.csv", NAME_COLUMNS, problems)
    last_names = check_names("last-names.csv", last_rows, fewest_last, problems)
    removed = read_table(folder, "removed-last-names.csv", ["name"], problems)
    check_removed(removed, problems)
    check_last_names(last_rows, removed, problems)
    wrong = read_table(folder, "wrong-languages.csv", ["name", "language"], problems)
    check_wrong_languages(rows, wrong, problems)
    languages = read_lines(folder, "languages.jsonl", problems)
    check_languages(languages, problems)
    words = read_lines(folder, "meaning-words.jsonl", problems)
    meanings = read_table(folder, "first-name-meanings.csv",
                          ["name", "meaning", "is_uncertain", "source"], problems)
    check_meanings(meanings, words, names, problems)
    search_words = read_table(folder, "search-words.csv", ["meaning", "language", "words"], problems)
    check_search_words(search_words, words, problems)
    if problems:
        print("\n".join(problems[:MOST_MESSAGES]), file=sys.stderr)
        print(f"{len(problems)} problems. Nothing was loaded.", file=sys.stderr)
        sys.exit(1)
    print(f"{len(names)} first names, {len(last_names)} last names, {len(languages)} languages and {len(meanings)} meanings are ready.")


if __name__ == "__main__":
    main()
