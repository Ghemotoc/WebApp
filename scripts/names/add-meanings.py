"""Put a list of researched meanings into the two files that the workflow "Load names" reads (S1-E3-28).

Who runs it: a person, once for each new list, before check-names.py and the pull request:
  python3 scripts/names/add-meanings.py meanings.csv meaning-words.jsonl
What it reads: a CSV file with at least the columns name, meaning and source_1, and a file with one
word a line in the ten languages of the website ({"en": "star", "ro": "stea", ...}).
What it writes: content/names/first-name-meanings.csv and content/names/meaning-words.jsonl. A name
or a word that is there already takes the new text; the others stay. Running it twice changes nothing.
What can go wrong: a wrong column stops it before anything is written; check-names.py finds the rest.
"""
import csv
import json
import os
import sys

FOLDER = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "content", "names")
MEANINGS = os.path.join(FOLDER, "first-name-meanings.csv")
WORDS = os.path.join(FOLDER, "meaning-words.jsonl")
COLUMNS = ["name", "meaning", "is_uncertain", "source"]


def read_words(path):
    """Read one JSON object a line. Returns {the English word: its texts in every language}."""
    with open(path, encoding="utf-8") as file:
        texts = [json.loads(line) for line in file if line.strip()]
    return {text["en"]: text for text in texts}


def read_rows(path):
    """Read a CSV file. Returns {the name: its row}."""
    with open(path, encoding="utf-8", newline="") as file:
        return {row["name"]: row for row in csv.DictReader(file)}


def main():
    """Join the new list with what is there and write both files, sorted, so a change is easy to read."""
    new_rows = read_rows(sys.argv[1])
    # Step 1: the words, the new ones over the old ones.
    words = read_words(WORDS) | read_words(sys.argv[2])
    # Step 2: the meanings. One good source is enough (LEGAL, 31 Dec 2026), so the first one is kept.
    added = {name: {"name": name, "meaning": row["meaning"], "is_uncertain": "", "source": row["source_1"]}
             for name, row in new_rows.items()}
    meanings = read_rows(MEANINGS) | added
    # Step 3: both files, one line for each name and each word.
    with open(MEANINGS, "w", encoding="utf-8", newline="") as file:
        writer = csv.DictWriter(file, COLUMNS, lineterminator="\n")
        writer.writeheader()
        writer.writerows(meanings[name] for name in sorted(meanings))
    with open(WORDS, "w", encoding="utf-8") as file:
        file.writelines(json.dumps(words[word], ensure_ascii=False) + "\n" for word in sorted(words))
    print(f"{len(meanings)} names with a meaning and {len(words)} words.")


if __name__ == "__main__":
    main()
