"""Turn the classics tag list into SQL parts that give every loaded classic its genres and tags.

What it is for: CLASSICS-TAGS (Robert, 12 Dec 2026: "add tags to every classic book that we
currently have"). The list is content/classics/tags/classic-tags.jsonl, one work per line:
{id, author, title, genres: [slug, ...], tags: [name, ...]}. The rules are in
content/classics/tags/README.md.
Who calls it: the "Load classics" GitHub workflow when its mode is "tags"
(.github/workflows/load-classics.yml), or a person by hand:
python3 scripts/classics/build-tags-sql.py <out_dir> [<tag list .jsonl>].
What it calls next: nothing; it writes part-001.sql, part-002.sql, ... into <out_dir>. Each part is
one transaction: it defines the functions in scripts/classics/tag-classic.sql, calls
pg_temp.name_classic_tags once (every tag with its English and Romanian names, from vocabulary.txt)
and pg_temp.tag_classic once per work. It never writes chapter text: the SQL it builds only touches genres and tags.
Before writing anything it checks every line against vocabulary.txt and the seeded genres, and
stops with a plain message at the first problem, so a typo never reaches the database.
"""
import json
import os
import re
import secrets
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
DEFAULT_LIST = os.path.join(ROOT, "content", "classics", "tags", "classic-tags.jsonl")
VOCABULARY = os.path.join(ROOT, "content", "classics", "tags", "vocabulary.txt")
# The migration that seeds public.genres (S1-E3-01, Robert 26 Nov 2026).
GENRES_MIGRATION = os.path.join(ROOT, "supabase", "migrations", "20270205100814_s1_e3_01_genres.sql")
# Genres only an 18+ story may carry (rule 18; the stories_keep_genres_within_rating trigger).
ADULT_GENRES = {"erotic_romance", "erotica", "erotic_poetry"}
# The period tags; a work carries at most one (README: at most 5 themes plus 1 period tag).
PERIOD_TAGS = {"ancient world", "middle ages", "16th century", "17th century", "18th century",
               "19th century", "20th century"}
# About 200 works a part keeps each transaction short on the session pooler.
WORKS_PER_PART = 200


def dollar_quote(text):
    """Wrap text in a dollar-quote tag that does not appear inside it, so no escaping is needed."""
    while True:
        tag = "$t" + secrets.token_hex(4) + "$"
        if tag not in text:
            return f"{tag}{text}{tag}"


def read_vocabulary():
    """The allowed tags and their names, from vocabulary.txt.

    Each line is "key<TAB>English name<TAB>Romanian name" ("old age", "Old age", "Bătrânețe").
    Returns: a dict {key: {"en": English name, "ro": Romanian name}}, in file order.
    Raises: ValueError naming a line without three columns, or whose English name isn't its key.
    """
    names = {}
    with open(VOCABULARY, encoding="utf-8") as lines:
        for number, line in enumerate(lines, 1):
            if not line.strip():
                continue
            columns = [column.strip() for column in line.rstrip("\n").split("\t")]
            if len(columns) != 3 or not all(columns) or columns[1].lower() != columns[0]:
                raise ValueError(f"{VOCABULARY} line {number}: needs key, English name and Romanian name")
            names[columns[0]] = {"en": columns[1], "ro": columns[2]}
    return names


def read_genre_slugs():
    """The genre slugs the genres migration seeds. Returns: a set of slugs.

    Raises: ValueError when the migration lists none (its layout changed and this needs updating).
    """
    with open(GENRES_MIGRATION, encoding="utf-8") as migration:
        text = migration.read()
    # Each seeded row reads (position, 'group_key', 'slug', ...): the second quoted word is the slug.
    slugs = set(re.findall(r"\(\d+,\s*'[a-z_]+',\s*'([a-z_]{2,40})'", text))
    if not slugs:
        raise ValueError(f"No genre slugs found in {GENRES_MIGRATION}.")
    return slugs


def problems_in(work, vocabulary, genre_slugs):
    """Every rule one line breaks, as plain sentences. Returns: a list (empty when the line is fine)."""
    found = []
    genres, tags = work.get("genres") or [], work.get("tags") or []
    for field in ("id", "author", "title"):
        if not str(work.get(field) or "").strip():
            found.append(f"has no {field}")
    if not 1 <= len(genres) <= 3:
        found.append("needs 1 to 3 genres")
    found += [f"genre '{genre}' is not a seeded genre" for genre in genres if genre not in genre_slugs]
    if ADULT_GENRES & set(genres):
        found.append("an 18+ genre can't go on a classic in this list")
    if not 1 <= len(tags) <= 6 or len(set(tags)) != len(tags):
        found.append("needs 1 to 6 different tags")
    found += [f"tag '{tag}' is not in vocabulary.txt" for tag in tags if tag not in vocabulary]
    if sum(1 for tag in tags if tag in PERIOD_TAGS) > 1:
        found.append("has more than one period tag")
    return found


def read_list(path, vocabulary, genre_slugs):
    """The tag list, checked line by line. Returns: a list of work dicts.

    Raises: ValueError naming the first line that breaks a rule, or a work id listed twice.
    """
    works, seen = [], set()
    with open(path, encoding="utf-8") as lines:
        for number, line in enumerate(lines, 1):
            if not line.strip():
                continue
            work = json.loads(line)
            problems = problems_in(work, vocabulary, genre_slugs)
            if work.get("id") in seen:
                problems.append("is listed twice")
            if problems:
                raise ValueError(f"{path} line {number} ({work.get('id')}): {'; '.join(problems)}")
            seen.add(work["id"])
            works.append(work)
    return works


def part_text(number, total, works, tagger, vocabulary):
    """The full SQL of one part: a header comment, the functions, the tag names and one call per work."""
    head = (
        f"-- Classics tags: part {number} of {total} ({len(works)} works).\n"
        "-- Run the parts in order. Each part is safe to run twice; no chapter text is touched.\n\n"
        "begin;\nset local statement_timeout = 0;\n\n"
    )
    calls = "".join(
        "select pg_temp.tag_classic("
        + dollar_quote(json.dumps({key: work[key] for key in ("author", "title", "genres", "tags")},
                                  ensure_ascii=False))
        + "::jsonb);\n"
        for work in works
    )
    # Every part names the tags first, so any part can run on its own (cheap: about 70 rows).
    naming = ("select pg_temp.name_classic_tags("
              + dollar_quote(json.dumps(vocabulary, ensure_ascii=False)) + "::jsonb);\n")
    return head + tagger + "\n" + naming + calls + "\ncommit;\n"


def main(arguments):
    """Write the parts. Input: <out_dir> [<tag list>]. Returns: the process exit code."""
    if not arguments:
        print("Usage: build-tags-sql.py <out_dir> [<tag list .jsonl>]", file=sys.stderr)
        return 2
    out_dir = arguments[0]
    path = arguments[1] if len(arguments) > 1 else DEFAULT_LIST
    # Step 1: check the whole list before writing anything.
    try:
        vocabulary = read_vocabulary()
        works = read_list(path, vocabulary, read_genre_slugs())
    except (OSError, ValueError) as error:
        print(f"The tag list can't be loaded: {error}", file=sys.stderr)
        return 1
    # Step 2: read the tagger once; it goes at the top of every part.
    with open(os.path.join(HERE, "tag-classic.sql"), encoding="utf-8") as tagger_file:
        tagger = tagger_file.read()
    # Step 3: write the parts, numbered so they sort in run order.
    os.makedirs(out_dir, exist_ok=True)
    groups = [works[start:start + WORKS_PER_PART] for start in range(0, len(works), WORKS_PER_PART)]
    for number, group in enumerate(groups, 1):
        with open(os.path.join(out_dir, f"part-{number:03d}.sql"), "w", encoding="utf-8") as out:
            out.write(part_text(number, len(groups), group, tagger, vocabulary))
    print(f"{len(works)} works in {len(groups)} parts, written to {out_dir}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
