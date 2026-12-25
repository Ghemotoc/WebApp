"""Turn the classics tag list into SQL parts that give every loaded classic its genres and tags.

What it is for: CLASSICS-TAGS (Robert, 12 Dec 2026: "add tags to every classic book that we
currently have"). The list is content/classics/tags/classic-tags.jsonl, one work per line:
{id, author, title, genres: [slug, ...], tags: [name, ...], language?, and for a translation
translator_name? and source_url?; was_title? and was_author? after a label fix (LABELS-1)}. The rules are in
content/classics/tags/README.md. Each work also gets up to two moods, worked out from its genres and
tags by content/classics/tags/mood-rules.tsv (CLASSICMOODS-1), never chosen by hand or by AI.
Who calls it: the "Load classics" GitHub workflow when its mode is "tags"
(.github/workflows/load-classics.yml), or a person by hand:
python3 scripts/classics/build-tags-sql.py <out_dir> [<tag list .jsonl>].
What it calls next: nothing; it writes part-001.sql, part-002.sql, ... into <out_dir>. Each part is
one transaction: it defines the functions in scripts/classics/tag-classic.sql, calls
pg_temp.name_classic_tags once (every tag with its English and Romanian names, from vocabulary.txt)
and pg_temp.tag_classic once per work. It never writes chapter text: the SQL it builds only touches genres, moods and tags.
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
# CLASSICMOODS-1: which genre or tag gives which mood (one rule a line).
MOOD_RULES = os.path.join(ROOT, "content", "classics", "tags", "mood-rules.tsv")
# The twelve moods MOODS-1 seeds (public.moods); a rule naming any other mood stops the build.
MOOD_SLUGS = {"feel_good", "sad", "scary", "raw", "twisty", "dark", "hopeful", "cosy", "funny",
              "romantic", "tense", "nostalgic"}
# A story carries at most two moods (MOODS-1).
MAXIMUM_MOODS = 2
# The migration that seeds public.genres (S1-E3-01, Robert 26 Nov 2026).
GENRES_MIGRATION = os.path.join(ROOT, "supabase", "migrations", "20270205100814_s1_e3_01_genres.sql")
# Genres only an 18+ story may carry (rule 18; the stories_keep_genres_within_rating trigger).
ADULT_GENRES = {"erotic_romance", "erotica", "erotic_poetry"}
# The period tags; a work carries at most one (README: at most 5 themes plus 1 period tag).
PERIOD_TAGS = {"ancient world", "middle ages", "16th century", "17th century", "18th century",
               "19th century", "20th century"}
# The song kinds (Robert, 25 Dec 2026); a work with one of them may carry 7 tags instead of 6.
KIND_TAGS = {"hymn", "anthem", "carol"}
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


def read_mood_rules(vocabulary, genre_slugs):
    """The mood rules, from mood-rules.tsv.

    Each line is "kind<TAB>key<TAB>mood" ("genre", "elegies", "sad"); lines starting with "#" are notes.
    Returns: {"genre": {slug: mood}, "tag": {key: mood}}.
    Raises: ValueError naming a line with the wrong shape, an unknown genre, tag or mood, or a key
    listed twice.
    """
    rules = {"genre": {}, "tag": {}}
    with open(MOOD_RULES, encoding="utf-8") as lines:
        for number, line in enumerate(lines, 1):
            if not line.strip() or line.startswith("#"):
                continue
            columns = line.rstrip("\n").split("\t")
            known = genre_slugs if columns[0] == "genre" else vocabulary
            if (len(columns) != 3 or columns[0] not in rules or columns[1] not in known
                    or columns[2] not in MOOD_SLUGS or columns[1] in rules[columns[0]]):
                raise ValueError(f"{MOOD_RULES} line {number}: needs genre or tag, a known key once, and a mood")
            rules[columns[0]][columns[1]] = columns[2]
    return rules


def moods_for(work, mood_rules):
    """A work's moods: its genres' first, then its tags', in its own order, each once, at most two.

    Returns: a list of mood slugs, possibly empty (no rule fits).
    """
    moods = []
    found = [mood_rules["genre"].get(genre) for genre in work.get("genres") or []]
    found += [mood_rules["tag"].get(tag) for tag in work.get("tags") or []]
    for mood in found:
        if mood is not None and mood not in moods and len(moods) < MAXIMUM_MOODS:
            moods.append(mood)
    return moods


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
    # A hymn, anthem or carol may carry a 7th tag, so the kind is added without dropping one
    # (Robert, 25 Dec 2026: hymns, anthems and carols get a tag of their own).
    limit = 7 if KIND_TAGS & set(tags) else 6
    if not 1 <= len(tags) <= limit or len(set(tags)) != len(tags):
        found.append(f"needs 1 to {limit} different tags")
    found += [f"tag '{tag}' is not in vocabulary.txt" for tag in tags if tag not in vocabulary]
    if sum(1 for tag in tags if tag in PERIOD_TAGS) > 1:
        found.append("has more than one period tag")
    return found


def read_list(path, vocabulary, genre_slugs):
    """The tag list, checked line by line. Returns: a list of work dicts.

    Raises: ValueError naming the first line that breaks a rule, or a work id listed twice.
    """
    works, seen, names, pairs = [], set(), set(), set()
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
            # Works with the same title and author need a language each, or one takes the other's tags;
            # in one language, a translator each (LABELS-1, 23 Dec 2026: four English Iliads).
            name = (work["author"], work["title"], work.get("language"), work.get("translator_name"))
            if name in names or (name[2] and (*name[:2], None, None) in names) or (not name[2] and name[:2] in pairs):
                raise ValueError(f"{path} line {number} ({work['id']}): shares its title and author with another "
                                 "work; give both a different language, or a title of their own")
            names.add(name)
            pairs.add(name[:2])
            seen.add(work["id"])
            works.append(work)
    return works


def part_limits():
    """The lines right after "begin" in every part: the part's own time limit (PART_MINUTES x 60 - 10
    seconds, the runner's PART_MINUTES, default 5) and a 60-second limit on waiting for a lock. Both
    are "set local", so they end with the part's transaction and never stay on a pooled session
    (SECURITY and the CTO, 24 Dec 2026)."""
    minutes = os.environ.get("PART_MINUTES", "5")
    if not re.fullmatch(r"[1-9][0-9]{0,4}", minutes):
        raise SystemExit("PART_MINUTES must be a whole number, 1 or more.")
    return f"set local statement_timeout = '{int(minutes) * 60 - 10}s';\nset local lock_timeout = '60s';\n"


def part_text(number, total, works, tagger, vocabulary, mood_rules):
    """The full SQL of one part: a header comment, the functions, the tag names and one call per work."""
    head = (
        f"-- Classics tags: part {number} of {total} ({len(works)} works).\n"
        "-- Run the parts in order. Each part is safe to run twice; no chapter text is touched.\n\n"
        "begin;\n" + part_limits() + "\n"
    )
    calls = "".join(
        "select pg_temp.tag_classic("
        + dollar_quote(json.dumps({**{key: work[key] for key in ("author", "title", "genres", "tags")},
                                   # Two works may share a title and author; the language tells them apart.
                                   **({"language": work["language"]} if work.get("language") else {}),
                                   # ... and one language, the translator; the source tells a story
                                   # with no translator saved apart (LABELS-1). "was_title" and
                                   # "was_author" find a book whose label was corrected.
                                   **{key: work[key] for key in ("translator_name", "was_translator_name", "source_url", "was_title", "was_author")
                                      if work.get(key)},
                                   "moods": moods_for(work, mood_rules)},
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
        genre_slugs = read_genre_slugs()
        works = read_list(path, vocabulary, genre_slugs)
        mood_rules = read_mood_rules(vocabulary, genre_slugs)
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
            out.write(part_text(number, len(groups), group, tagger, vocabulary, mood_rules))
    print(f"{len(works)} works in {len(groups)} parts, written to {out_dir}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
