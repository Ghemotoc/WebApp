"""Put a newer list of writing prompts, or newer translations, into content/prompts/ (S1-E11-129).

What it is for: COMMUNITY keeps the prompts in one JSON file, and LANGUAGES sends the translations in
another. This script turns both into content/prompts/prompts.jsonl, the file that "Load prompts" reads.
Who calls it: a person, when a new file arrives:
python3 scripts/prompts/add-prompts.py <prompts.json> [<translations.json> ...]
What it calls next: nothing. Run scripts/prompts/check-prompts.py afterwards.
What can go wrong: a translation of words that changed since. It is left out and its number is printed,
so an old translation never stands under new English words.

The prompts: a list of {"number", "name_en", "prompt_en", "kinds", "topics", "ready", "first_view"}.
The translations: a list of {"number", "name_en", "prompt_en", "name_ro", "prompt_ro", ...}.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TARGET = os.path.join(HERE, "..", "..", "content", "prompts", "prompts.jsonl")
# The languages of the website, as in src/schemas/interfaceLanguages.ts.
SITE_LANGUAGES = ["en", "ro", "sv", "nb", "da", "de", "fr", "es", "it", "pt"]
# What the list calls a kind of writing, and what the database calls it.
WRITING_KINDS = {"prose": "story", "poem": "poem", "play": "play"}
# Topics whose prompts wait until the editor has a layout for them.
WAITING_TOPICS = {"film-scenes", "for-the-ear"}


def read_list(path):
    """Read a JSON file with a list of objects."""
    with open(path, encoding="utf-8") as file:
        return json.load(file)


def prompt_from(row):
    """One line of prompts.jsonl from a row of the list. The first kind is the prompt's own kind."""
    topic = row["topics"][0].replace(" ", "-")
    return {
        "number": row["number"],
        "kind": WRITING_KINDS[row["kinds"][0]],
        "topic": topic,
        "is_first_view": bool(row.get("first_view")),
        "is_listed": bool(row.get("ready")) and topic not in WAITING_TOPICS,
        "names": {"en": row["name_en"]},
        "words": {"en": row["prompt_en"]},
    }


def add_translation(prompt, row):
    """Add the other languages of one prompt. Returns False when its English words changed since."""
    if (row["name_en"], row["prompt_en"]) != (prompt["names"]["en"], prompt["words"]["en"]):
        return False
    for language in SITE_LANGUAGES[1:]:
        name, words = row.get(f"name_{language}"), row.get(f"prompt_{language}")
        if name and words:
            prompt["names"][language] = name
            prompt["words"][language] = words
    return True


def main():
    """Write the file again from the lists, and say how many prompts and translations are in it."""
    if len(sys.argv) < 2:
        sys.exit("Give the list of prompts, and then the lists of translations.")
    prompts = {row["number"]: prompt_from(row) for row in read_list(sys.argv[1])}
    translated = 0
    for path in sys.argv[2:]:
        for row in read_list(path):
            prompt = prompts.get(row["number"])
            if prompt is not None and add_translation(prompt, row):
                translated += 1
            else:
                print(f"Left out the translation of number {row['number']}: its English words changed.")
    with open(TARGET, "w", encoding="utf-8") as file:
        for number in sorted(prompts):
            file.write(json.dumps(prompts[number], ensure_ascii=False) + "\n")
    print(f"{len(prompts)} prompts, {translated} translated.")


if __name__ == "__main__":
    main()
