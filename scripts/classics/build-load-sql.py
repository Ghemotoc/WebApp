"""Turn the bulk classics files into SQL parts that load them into a Supabase database.

What it is for: the bulk load of public-domain classics Robert asked for on 26 Nov 2026
(story S1-E11-16 made the classics tables and helpers this builds on).
Who calls it: the "Load classics" GitHub workflow (.github/workflows/load-classics.yml), or a
person by hand: python3 scripts/classics/build-load-sql.py <out_dir> [<works file> ...].
What it calls next: nothing; it writes part-001.sql, part-002.sql, ... into <out_dir>. Each part
is one transaction: it defines pg_temp.load_classic (scripts/classics/load-classic.sql) and calls
it once per piece of a work. psql or the SQL Editor runs the parts in order.

Input files are gzip-compressed JSON lines (content/classics/bulk-2026-11/works-*.jsonl.gz), one
work per line: {id, title, author, author_died, language, kind, category, rating, first_published,
blurb, source_title, source_url, chapters: [{title, body, kind?}], and for a translation
original_language, translator_name, translator_died_year, translation_rights and, for the rights
"open_licence", translation_licence_url (S1-E5-40)}. "author_died" may be
null for a living or unknown author (LIVING-1). An anthem adds "anthem_kind" (national_official,
regional, town or historic) and "flag_country" (ISO 3166); only an official national anthem
shows its flag (ANTHEM-FLAGS-1). A work may carry "cover_colour", one of the twelve new-look
cover colours ("ink" for scripture), which replaces the colour its ID gives its Label cover
(CLASSIC-COLOUR-1). A line {"author_details": {name, ...}} fills an
author page, and a line {"author_fix": {name, died_year, rename_to, merge_into}}
is not a work: it corrects an author (pg_temp.fix_classic_author). A line {"copy_by_address": {step, remove,
keep, wrong_translator, reason}} hides, unhides or deletes a wrong copy named by its address
(pg_temp.copy_by_address). A line {"unclear_translator": {slug, id, title, language, all_countries,
reason}} deletes a translation whose translator can't be told, hidden in every country and with no
member data (pg_temp.unclear_translator; at most 20 in a pack). A line {"open_licence_show": {id, source_url, title, language, translator_name,
licence_url, countries, new_title?, reason}} shows a hidden translation under its open license (pg_temp.open_licence_show). A line {"rating_by_address": {slug, title, from,
to, reason}} corrects a loaded classic's rating (pg_temp.rating_by_address). A line
{"chapter_title_by_address": {slug, title, language, chapters: [{number, from, to}], reason}} corrects
a loaded classic's chapter titles and nothing else (pg_temp.chapter_title_by_address; at most 200
books in a part). A line {"title_by_address": {slug, title, author, language, to, reason}} corrects a loaded
classic's own title by its address, for twin pages (pg_temp.title_by_address). A line {"clear_first_published": {slug, id, title, language, was, reason}} empties
a loaded classic's first-publication year while it still equals "was" (pg_temp.clear_first_published). A line
{"first_published_by_address": {slug, id, title, language, was, to, reason}} sets it to "to" while it still
equals "was" (pg_temp.first_published_by_address; at most 300 in a part). A work with
"details_only": true carries no chapters: the loader saves its details (its source, kind and year,
and a classic_works row when it has none) and leaves its text alone. A chapter's kind is
"prologue", "epilogue" or another of chapter_kinds(); "chapter" when left out (CHAPTER-KINDS).
A work with "delete": "<reason>", "address", "copy_chapters" and "keep": {address, title, author, chapters}
is a second copy that goes (found by its address, 24 Dec 2026),
once the kept book is found whole; it carries no chapters.
Works listed in keep-hidden-ids.txt (by id, source address or page address) stay hidden in every
country: for them only a row with "flags_only" and every country in "hidden_in_countries" is accepted, and
any other line naming them (a full row, details, rating, title or chapter titles) stops the build
(keep_hidden_check; used from the pack dechidemore on).
With "hidden": true in place of "keep" it is an incomplete book without a full source that goes only
while none of its chapters is live.
A collection we only partly have may also carry contents: [{title, missing}] in the work's order;
the parts marked missing are listed greyed out in their place (boards B21 and B22; Robert,
1 Dec 2026), and the chapters are the parts that aren't missing, in the same order.
"""
import datetime
import glob
import gzip
import json
import os
import re
import unicodedata
import secrets
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "dec-load"))
import chapter_titles  # noqa: E402  the chapter-title check (dec-load/chapter_titles.py)

# The Supabase SQL Editor takes about 0.5 MB per run, so each part stays under 450 KB.
PART_LIMIT_BYTES = 450_000
# A part holds at most this many patch changes (load-classic.sql Step 1b3): one chapter with 1,717
# changes took about 2.3 s, so a part stays far under the 120 s a part may take (coordinator, 1 Jan 2027).
PATCH_CHANGES_PER_PART = 10_000
PATCH_CHANGE = re.compile(r'\[\d+, "')
# Room left in a part for the loader function and the comments around the calls.
LOADER_ROOM_BYTES = 20_000
HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_WORKS = os.path.join(HERE, "..", "..", "content", "classics", "bulk-2026-11", "works-*.jsonl.gz")


def dollar_quote(text):
    """Wrap text in a dollar-quote tag that does not appear inside it, so no escaping is needed.

    Input: any text. Returns: $wXXXXXXXX$text$wXXXXXXXX$, safe to paste into SQL.
    """
    while True:
        tag = "$w" + secrets.token_hex(4) + "$"
        if tag not in text:
            return f"{tag}{text}{tag}"


def read_works(paths):
    """Every work in the given JSON lines files, in file order.

    Input: a list of .jsonl.gz paths. Returns: a list of work dicts.
    Raises: FileNotFoundError when a path is missing, ValueError on a broken line.
    """
    works = []
    for path in paths:
        with gzip.open(path, "rt", encoding="utf-8") as lines:
            for number, line in enumerate(lines, 1):
                if not line.strip():
                    continue
                try:
                    works.append(json.loads(line))
                except json.JSONDecodeError as error:
                    raise ValueError(f"{path} line {number} is not valid JSON: {error}") from error
    return works


def missing_parts(contents):
    """Place each missing part of a collection after the chapter it follows.

    Input: the work's contents, [{title, missing}] in the work's order (missing may be left out).
    Returns: [{after_position, sequence, title}] for the missing parts: after_position is the
    position of the chapter before it (0 when it comes before the first chapter), sequence its
    order among the parts after that chapter.
    Raises: ValueError when a part has no title.
    """
    placed, chapters_so_far, sequence = [], 0, 0
    for part in contents:
        title = (part.get("title") or "").strip()
        if not title:
            raise ValueError("A part in contents has no title.")
        # A part we have is a chapter: the next missing ones follow it.
        if not part.get("missing"):
            chapters_so_far += 1
            sequence = 0
            continue
        sequence += 1
        placed.append(dict(after_position=chapters_so_far, sequence=sequence, title=title))
    return placed


def story_languages():
    """Every language code a story may have: two letters where there is one, else three (RTL-2)."""
    table = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../src/lib/world-language-table.ts")
    with open(table, encoding="utf-8") as lines:
        return set(re.findall(r"^(?:export const worldLanguageTable = `)?([a-z]{2,3})\t", lines.read(), re.M))


STORY_LANGUAGES = story_languages()


def check_language(work):
    """Refuse a code the database refuses, or keeps but no reader can pick ("eng", "en; la")."""
    # 19 Dec 2026: "zh-TW" stopped a load hours in, and "eng" Bibles would have missed the English list.
    code = work.get("language")
    if code and not (code.split("-")[0] in STORY_LANGUAGES and re.fullmatch(r"[a-z]{2,3}(-[A-Z]{2})?", code)):
        raise ValueError(f"{work.get('id') or work.get('title')}: no story can have the language {code!r}")


# LABELS-1 (Robert, 23 Dec 2026): "On the tags we should never have the translators." A title or
# author that names the translator ("The Iliad (translated by Alexander Pope)", "Kojiki
# (Chamberlain)", "Walter Scott; translated by A. H. Tammsaare") is refused; the translator goes in
# translator_name, which the book's credit shows.
TRANSLATOR_PHRASES = re.compile(
    r"translated by|translation by|\(translator|\(tr\.|\btr\. |tõlkinud|übersetzt (?:von|durch)|versehen von|"
    r"\bdịch\)|అనువాదం", re.I)
# The same phrases that mean "translated by" only when a name follows ("Una traducción del Quijote"
# and "Traducción de dominio público" are titles of their own).
TRANSLATOR_BEFORE_NAME = re.compile(
    r"(?:[Tt]radução de|[Tt]raduction de|[Tt]raduzione di|[Tt]raducción de|[Пп]еревод|[Пп]ереклад)\s+[A-ZÀ-ÝА-ЯЁІЇЄҐ]")


# An author line never carries an explanation in brackets ("William Shakespeare (source text: ...)",
# "Anonymous (collected by ...)"); a pen name or a language in brackets is fine (coordinator, 27 Dec 2026).
EXPLANATION_IN_BRACKETS = re.compile(
    r"\([^()]*(?:source|text\b|\bed\.|edited|collected by|printed by|adapta|translat|verse|memori|"
    r"\bdied\b|sayings|irmã de)[^()]*\)", re.I)
# Variant forms of the same characters (simplified, traditional and Japanese forms).
CHARACTER_VARIANTS = str.maketrans({"栋": "棟", "蔵": "藏", "兰": "蘭", "华": "華", "经": "經", "论": "論", "说": "說"})
# A rough Latin skeleton of Arabic-script names, so "Nasrullah Munshi" matches "نصراله منشی".
ARABIC_LETTERS = dict(zip("بپتثجچحخدذرزژسشصضطظغفقکكگلمنه", ["b", "p", "t", "s", "j", "ch", "h", "kh", "d", "z", "r", "z", "zh",
                      "s", "sh", "s", "z", "t", "z", "gh", "f", "q", "k", "k", "g", "l", "m", "n", "h"]))


def name_key(name):
    """The parts of a name that survive script and spelling changes: for comparing two names only."""
    text = unicodedata.normalize("NFKC", name).casefold().translate(CHARACTER_VARIANTS)
    if re.search(r"[\u0600-\u06ff]", text):
        text = "".join(ARABIC_LETTERS.get(ch, "") for ch in text)
    else:
        text = re.sub(r"[aeiouyw]", "", unicodedata.normalize("NFKD", text))
    text = re.sub(r"[^\w]|_|\d", "", text)
    return re.sub(r"(.)\1+", r"\1", text)


def same_person(author, translator):
    """True when the author line and the translator name one person, in any script or form."""
    a, t = name_key(author), name_key(translator)
    if not a or not t:
        return False
    if a == t:
        return True
    cjk = re.compile(r"^[\u3400-\u9fff\uf900-\ufaff]+$")
    return bool(cjk.match(a) and cjk.match(t) and min(len(a), len(t)) >= 2 and (a.endswith(t) or t.endswith(a)))


# Books whose author line keeps a bracket on purpose, each with its reason (coordinator, 28 Dec 2026).
AUTHOR_BRACKET_KEPT = {
    # Two different men are called Richard Wilson: this one (about 1870 to 1951) and the science
    # fiction writer (1920 to 1987). The bracket keeps their author pages apart.
    "en-dec-the-russian-story-book": "Richard Wilson (died 1951)",
}


def check_label(work):
    """Refuse a title or author that names the translator (LABELS-1), an author line with an
    explanation in brackets, and an author who is the same person as the translator.

    Input: one work dict. Raises: ValueError naming the work. Since 27 Dec 2026 (coordinator) a
    translator is never also the author: a collection takes "Various authors" or "Traditional (...)",
    and a book whose author is its translator carries no translator line.
    """
    if work.get("delete") or work.get("withdraw") or work.get("republish") or work.get("patch"):
        return
    title, author = work.get("title") or "", work.get("author") or ""
    label = f"{work.get('id') or title}"
    if EXPLANATION_IN_BRACKETS.search(author) and label not in AUTHOR_BRACKET_KEPT:
        raise ValueError(f"{label}: its author {author!r} has an explanation in brackets; the author line is the name only")
    translator = work.get("translator_name") or ""
    if translator and author and (same_person(author, translator)
                                  or any(same_person(author, n) for n in re.split(r",| and |;|、", translator) if n.strip())):
        raise ValueError(f"{label}: its author {author!r} and translator {translator!r} are the same person; "
                         "leave the translator line out, or name the work's own author")
    for field, text in (("title", title), ("author", author)):
        if TRANSLATOR_PHRASES.search(text) or TRANSLATOR_BEFORE_NAME.search(text):
            raise ValueError(f"{label}: its {field} {text!r} names a translator; put the name in translator_name")
    translators = [name.strip() for name in re.split(r",| and |;", work.get("translator_name") or "") if name.strip()]
    for name in translators:
        if name == author:
            continue
        surname = name.split()[-1]
        # An author line is only checked when it holds more than one name ("X; Y (translator)"), so
        # a collector credited as both (W. R. S. Ralston) is not refused.
        for field, text in (("title", title), ("author", author if re.search(r"[;(]", author) else "")):
            if len(surname) >= 3 and re.search(rf"(?<!\w){re.escape(surname)}(?!\w)", text):
                raise ValueError(f"{label}: its {field} {text!r} names the translator {name!r}; "
                                 "the credit shows the translator, the label never does")


def check_patch(work):
    """Refuse a "patch" row (load-classic.sql Step 1b3) that could carry text: only the fields that find
    the work, and per chapter a position, two md5s and changes of at most 30 characters each, not
    overlapping, and changes that touch at most 30 characters together (coordinator, 1 Jan 2027). Raises ValueError naming the work."""
    label = work.get("id") or work.get("title")
    if set(work) - {"id", "title", "author", "language", "source_url", "translator_name", "patch", "chapters", "no_revision"} or work.get("chapters"):
        raise ValueError(f"{label}: a patch row carries only the fields that find the work, the patch and no chapters")
    # "no_revision" (Quinn, 1 Jan 2027): only true, and only for changes that move a numbered line's
    # backslash behind its digits ("\\11" to "11\\"); the loader also checks the "." or ")" after it.
    # "no_revision": "line_ends" (Quinn, 1 Jan 2027): only changes of exactly two spaces and a new line into
    # one space; the loader also checks the characters around it and the start of the next line.
    no_revision = work.get("no_revision", False)
    if "no_revision" in work and no_revision is not True and no_revision != "line_ends":
        raise ValueError(f"{label}: no_revision is true or \"line_ends\"")
    if no_revision == "line_ends" and (work.get("language") or "").split("-")[0] in ("zh", "ja", "th", "lo", "km", "my"):
        raise ValueError(f"{label}: a language written without spaces keeps its line ends")
    entries = work["patch"]
    if not isinstance(entries, list) or not entries:
        raise ValueError(f"{label}: a patch needs at least one chapter")
    positions = set()
    for entry in entries:
        if (not isinstance(entry, dict) or set(entry) != {"position", "before_md5", "after_md5", "changes"}
                or not isinstance(entry["position"], int) or entry["position"] < 1 or entry["position"] in positions
                or not all(isinstance(entry[k], str) and re.fullmatch(r"[0-9a-f]{32}", entry[k]) for k in ("before_md5", "after_md5"))
                or entry["before_md5"] == entry["after_md5"] or not isinstance(entry["changes"], list) or not entry["changes"]):
            raise ValueError(f"{label}: a patch entry needs a new chapter position, two different md5s and changes")
        positions.add(entry["position"])
        end, run_old, run_new = -1, "", ""
        for change in sorted(entry["changes"], key=lambda c: c[0] if isinstance(c, list) and c and isinstance(c[0], int) else -1):
            if (not isinstance(change, list) or len(change) != 3 or not isinstance(change[0], int) or change[0] < 0
                    or not all(isinstance(x, str) and len(x) <= 30 for x in change[1:]) or change[1] == change[2]):
                raise ValueError(f"{label}: a change is [position, old, new] with at most 30 characters each")
            if no_revision == "line_ends" and not (change[1] == "  \n" and change[2] == " " and change[0] >= 1):
                raise ValueError(f"{label}: a line-end patch only turns two spaces and a new line into one space")
            if no_revision is True and not (re.fullmatch(r"\\[0-9]+", change[1]) and change[2] == change[1][1:] + "\\"):
                raise ValueError(f"{label}: a patch without revision only moves a numbered line's backslash")
            if change[0] < end:
                raise ValueError(f"{label}: two changes overlap in chapter {entry['position']}")
            # Changes that touch (one starts where the one before it ends) act as one piece; together they
            # also stay within 30 characters, old and new (Quinn, 1 Jan 2027).
            if change[0] == end:
                run_old += change[1]; run_new += change[2]
            else:
                run_old, run_new = change[1], change[2]
            if len(run_old) > 30 or len(run_new) > 30:
                raise ValueError(f"{label}: changes next to each other in chapter {entry['position']} "
                                 "make a piece longer than 30 characters")
            end = change[0] + len(change[1])


def pieces(work):
    """Cut one work into payloads that each fit in a part; a chapter is never cut here.

    Input: one work dict. Yields: the work's details plus some of its numbered chapters, with
    chapter_total so the loader knows when every chapter has arrived and the work can go live.
    """
    check_language(work)
    header = {key: value for key, value in work.items() if key not in ("chapters", "id", "contents")}
    # The move guard (load-classic.sql Step 3m): "moves_from" is a chapter number; "moves_md5" the md5 of its new text.
    if "moves_from" in work and not (isinstance(work["moves_from"], int) and 1 <= work["moves_from"] <= len(work["chapters"])):
        raise ValueError(f"{work.get('id')}: moves_from must be a chapter number of the row")
    if "moves_md5" in work and not (isinstance(work["moves_md5"], str) and re.fullmatch(r"[0-9a-f]{32}", work["moves_md5"]) and "moves_from" in work):
        raise ValueError(f"{work.get('id')}: moves_md5 must be an md5 and needs moves_from")
    header["chapter_total"] = len(work["chapters"])
    # B21, B22: every piece carries the missing parts; the loader adds each only once.
    if work.get("contents"):
        header["missing_parts"] = missing_parts(work["contents"])
    # A work being taken down has no chapters; it still needs its one call so the loader
    # unpublishes it (load-classic.sql, the "withdraw" step).
    # A work that only needs its details (its source; Robert, 12 Dec 2026) has no chapters either.
    # A second copy being deleted (Robert, 19 Dec 2026) has none either, and must name what stays.
    # A hidden incomplete book being deleted has no copy to name; the loader checks that it isn't live.
    if work.get("delete") and work.get("hidden") is not True and not all((work.get("keep") or {}).get(key) for key in ("address", "title", "author", "chapters")):
        raise ValueError(f"{work.get('id') or work.get('title')}: a delete must name the entry to keep, with its address")
    # DELETE-BY-ADDRESS (24 Dec 2026): the copy is found by its address, never by its title alone.
    if work.get("delete") and not work.get("address"):
        raise ValueError(f"{work.get('id') or work.get('title')}: a delete must name the copy's address")
    if work.get("delete") and work.get("hidden") is not True and not isinstance(work.get("copy_chapters"), int):
        raise ValueError(f"{work.get('id') or work.get('title')}: a delete must give the copy's live chapters (copy_chapters)")
    check_label(work)
    if work.get("patch") is not None:
        check_patch(work)
    if (work.get("withdraw") or work.get("republish") or work.get("patch") is not None or work.get("delete") or work.get("details_only")
            or work.get("labels_only")):
        yield dict(header, chapters=[])
        return
    current, size = [], 0
    for position, chapter in enumerate(work["chapters"], 1):
        # The database refuses a chapter past 100,000 characters (check_chapter_text, S1-E3-02a)
        # and the load stops there, hours in (18 Dec 2026); refuse it here instead.
        if len(chapter.get("body") or "") > 100_000:
            raise ValueError(f"{work.get('id') or work.get('title')}: chapter {position} has "
                             f"{len(chapter['body'])} characters; the database allows 100,000")
        numbered = dict(position=position, **chapter)
        chapter_size = len(json.dumps(numbered, ensure_ascii=False).encode())
        # Start a new piece when this chapter would push the current one past the limit.
        if current and size + chapter_size > PART_LIMIT_BYTES - LOADER_ROOM_BYTES:
            yield dict(header, chapters=current)
            current, size = [], 0
        current.append(numbered)
        size += chapter_size
    if current:
        yield dict(header, chapters=current)


# Marks the start of a deletion pack's own part (see removal_pack below).
PART_BREAK = ("PART BREAK", None)


KEEP_HIDDEN_FILE = os.path.join(HERE, "keep-hidden-ids.txt")


def keep_hidden_list(path=KEEP_HIDDEN_FILE):
    """The works that must stay hidden: (ids, source addresses, page address endings) from keep-hidden-ids.txt ("-": no ending known)."""
    ids, sources, codes = set(), set(), set()
    if not os.path.exists(path):
        return ids, sources, codes
    with open(path, encoding="utf-8") as lines:
        for line in lines:
            fields = line.split()
            if not fields or fields[0].startswith("#"):
                continue
            ids.add(fields[0])
            if len(fields) > 1:
                sources.add(fields[1])
            if len(fields) > 2 and fields[2] != "-":
                codes.add(fields[2])
    return ids, sources, codes


def keep_hidden_check(work, keep, countries_needed=249):
    """Raise ValueError when a line names a work that must stay hidden and is not a hide-everywhere row.

    Input: one line of a pack, and keep_hidden_list()'s answer. A line names a listed work by its id, its
    source address, or a page address ("slug") ending in a listed code, at the top or inside an order.
    """
    ids, sources, codes = keep
    # A rating in a flags_only row is only ever the Adult one, and only for a listed work (coordinator,
    # 1 Jan 2027): these works may never be published below Adult.
    if work.get("flags_only") is True and "rating" in work and (work["rating"] != "18_plus" or work.get("id") not in ids):
        raise ValueError(f"{work.get('id')}: this work has fixed settings or is not listed: a flags_only row may set only the rating 18_plus, and only for a work "
                         "in keep-hidden-ids.txt")
    if not ids:
        return
    parts = [work] + [value for value in work.values() if isinstance(value, dict)]
    def named(part):
        slug = str(part.get("slug") or part.get("address") or part.get("remove") or "")
        return (part.get("id") in ids or part.get("source_url") in sources
                or (slug and slug.rstrip("/").rsplit("-", 1)[-1] in codes))
    if not any(named(part) for part in parts):
        return
    hide_row = (named(work) and work.get("flags_only") is True and not work.get("chapters")
                and len(set(work.get("hidden_in_countries") or [])) >= countries_needed
                and not any(isinstance(value, dict) for value in work.values())
                and not set(work) - {"id", "title", "author", "language", "source_url", "details_only",
                                     "flags_only", "chapters", "hidden_in_countries"})
    # A withdraw row takes the listed work's chapters back to drafts (load-classic.sql Step 1b): only the
    # fields that find the work, the withdraw text and no chapters.
    withdraw_row = (named(work) and work.get("id") in ids and isinstance(work.get("withdraw"), str)
                    and work["withdraw"].strip() and work.get("chapters") == []
                    and not any(isinstance(value, dict) for value in work.values())
                    and set(work) == {"id", "title", "author", "language", "source_url", "withdraw", "chapters"})
    # An Adult row (coordinator, 1 Jan 2027): the listed work rated 18_plus with the mature flag and a
    # country list, and nothing else; the loader saves the rating and the flag before the countries.
    adult_row = (named(work) and work.get("id") in ids and work.get("flags_only") is True
                 and work.get("rating") == "18_plus" and work.get("mature_content") is True
                 and isinstance(work.get("hidden_in_countries"), list) and len(work["hidden_in_countries"]) > 0
                 and not work.get("chapters") and not any(isinstance(value, dict) for value in work.values())
                 and not set(work) - {"id", "title", "author", "language", "source_url", "details_only",
                                      "flags_only", "chapters", "hidden_in_countries", "rating", "mature_content"})
    # A republish row undoes one withdraw (load-classic.sql Step 1b2): only the fields that find the work.
    republish_row = (named(work) and work.get("id") in ids and work.get("republish") is True
                     and work.get("chapters") == [] and not any(isinstance(value, dict) for value in work.values())
                     and set(work) == {"id", "title", "author", "language", "source_url", "republish", "chapters"})
    if not hide_row and not withdraw_row and not adult_row and not republish_row:
        name = work.get("id") or next((str(p.get("slug") or p.get("id")) for p in parts if named(p)), "?")
        raise ValueError(f"{name}: this work has fixed settings (keep-hidden-ids.txt); "
                         "only a flags_only row that hides it in every country, a withdraw row, an Adult "
                         "flags_only row (rating 18_plus, mature_content, countries) or a republish row may name it")


def empty_countries_check(work):
    """Raise ValueError for an empty hidden_in_countries list that the row does not mean (Quinn, 1 Jan 2027).

    The loader writes the list as it stands, so an empty one opens the book in every country, also where it
    is closed now. An empty list is allowed only with "open_everywhere": true, and that mark only with an
    empty list. A row that should leave the countries alone leaves the field out."""
    label = work.get("id") or work.get("title") or "?"
    countries = work.get("hidden_in_countries")
    if "open_everywhere" in work and (work["open_everywhere"] is not True or countries != []):
        raise ValueError(f"{label}: \"open_everywhere\" must be true and go with an empty hidden_in_countries list")
    if countries == [] and work.get("open_everywhere") is not True:
        raise ValueError(f"{label}: an empty hidden_in_countries list opens the book in every country; leave the "
                         "field out to keep the countries as they are, or add \"open_everywhere\": true if that is meant")


def site_country_codes():
    """The country codes the website knows (src/lib/country-codes.ts, the countryCodes list), or an empty
    set when the file is missing. The site treats a book as hidden everywhere only when its
    hidden_in_countries holds every one of them (coordinator, 1 Jan 2027)."""
    path = os.path.join(HERE, "..", "..", "src", "lib", "country-codes.ts")
    if not os.path.exists(path):
        return set()
    text = open(path, encoding="utf-8").read()
    start = text.find("export const countryCodes")
    if start < 0:
        return set()
    return set(re.findall(r"'([A-Z]{2})'", text[start:text.find("];", start)]))


def missing_countries(work, codes, over=200):
    """The site's codes that a row hiding a book in more than `over` countries leaves out ([] otherwise)."""
    hidden = set(work.get("hidden_in_countries") or []) if isinstance(work.get("hidden_in_countries"), list) else set()
    if not codes or len(hidden) <= over:
        return []
    return sorted(codes - hidden)


def removal_pack(path):
    """True when a works file deletes, withdraws or hides pages: such a pack gets a part of its own
    when several packs load in one run, so one pack is one transaction (coordinator, 28 Dec 2026:
    deletion packs together in one run, one pack = one part, at most 3 rows a part)."""
    keys = ("delete", "withdraw", "copy_by_address", "unclear_translator")
    with gzip.open(path, "rt", encoding="utf-8") as lines:
        return any(any(key in json.loads(line) for key in keys) for line in lines if line.strip())


def group_into_parts(calls):
    """Pack (title, sql call) pairs into parts under the size limit, keeping their order.
    A PART_BREAK closes the part before it."""
    parts, current, size, changes = [], [], 0, 0
    for title, call in calls:
        if (title, call) == PART_BREAK:
            if current:
                parts.append(current)
            current, size, changes = [], 0, 0
            continue
        call_size = len(call.encode())
        call_changes = len(PATCH_CHANGE.findall(call)) if '"patch"' in call else 0
        title_lines = sum(1 for t, _ in current if t.startswith("TITLES "))
        year_lines = sum(1 for t, _ in current if t.startswith("YEARSET "))
        if current and (size + call_size > PART_LIMIT_BYTES - LOADER_ROOM_BYTES
                        or (title.startswith("TITLES ") and title_lines >= 200)
                        or (title.startswith("YEARSET ") and year_lines >= 300)
                        or changes + call_changes > PATCH_CHANGES_PER_PART):
            parts.append(current)
            current, size, changes = [], 0, 0
        current.append((title, call))
        size += call_size
        changes += call_changes
    if current:
        parts.append(current)
    return parts


def part_limits():
    """The lines right after "begin" in every part: the part's own time limit (PART_MINUTES x 60 - 10
    seconds, the runner's PART_MINUTES, default 5) and a 60-second limit on waiting for a lock. Both
    are "set local", so they end with the part's transaction and never stay on a pooled session
    (SECURITY and the CTO, 24 Dec 2026)."""
    minutes = os.environ.get("PART_MINUTES", "5")
    if not re.fullmatch(r"[1-9][0-9]{0,4}", minutes):
        raise SystemExit("PART_MINUTES must be a whole number, 1 or more.")
    return f"set local statement_timeout = '{int(minutes) * 60 - 10}s';\nset local lock_timeout = '60s';\n"


def part_text(number, total, part, loader):
    """The full SQL of one part: a header comment, the loader, the calls and a check query."""
    titles = list(dict.fromkeys(title for title, _ in part))
    head = (
        f"-- Classics bulk load: part {number} of {total} ({len(titles)} works).\n"
        "-- Run the parts in order. Each part is safe to run twice.\n"
        f"-- Works: {'; '.join(titles)[:900]}\n\nbegin;\n"
        # Supabase stops a statement after 2 minutes; a long novel's chapters can take longer to
        # check and publish (part 298 of the 27 Nov load). The part's own limits replace it, for
        # this transaction only.
        + part_limits() +
        # Every chapter added or published made the database count the classics account's whole
        # library again for its writer rank, so a 300-chapter book took half an hour (4 Dec 2026).
        # This switches that count off for this transaction only (migration
        # s1_e11_16_classics_load_skips_rank_refresh); the rank is worked out once before commit.
        "set local classics.skip_writer_rank = 'on';\n\n"
    )
    body = "".join(call for _, call in part)
    tail = (
        # The classics account's rank, worked out once for everything this part added.
        "\nselect public.refresh_writer_rank(public.classics_account_id());\n"
        "\ncommit;\n\n-- Check: how many classics are live now.\n"
        "select count(*) as live_classics from public.stories\n"
        "join public.classic_works on classic_works.story_id = stories.id\n"
        "where stories.first_published_at is not null and stories.deleted_at is null;\n"
    )
    return head + loader + "\n" + body + tail


def main(arguments):
    """Write the parts. Input: <out_dir> [<works file> ...]. Returns: the process exit code."""
    if not arguments:
        print("Usage: build-load-sql.py <out_dir> [<works .jsonl.gz> ...]", file=sys.stderr)
        return 2
    out_dir = arguments[0]
    paths = arguments[1:] or sorted(glob.glob(DEFAULT_WORKS))
    if not paths:
        print("No works files found.", file=sys.stderr)
        return 1
    # Step 1: read the loader once; it goes at the top of every part.
    with open(os.path.join(HERE, "load-classic.sql"), encoding="utf-8") as loader_file:
        loader = loader_file.read()
    # Step 2: one SQL call per piece of every work.
    calls = []
    unclear_count = 0
    removal = {path: removal_pack(path) for path in paths} if len(paths) > 1 else {}
    previous = None
    keep = keep_hidden_list()
    site_codes = site_country_codes()
    for path in paths:
      for work in read_works([path]):
        keep_hidden_check(work, keep)
        empty_countries_check(work)
        missing = missing_countries(work, site_codes)
        if missing:
            print(f"countries: {work.get('id')} hides in {len(set(work['hidden_in_countries']))} countries "
                  f"and leaves out {len(missing)} of the site's list: {' '.join(missing)}")
    for path in paths:
      # A run that carries a removal pack gives every pack its own part(s), in the order given, so the
      # run stops at the first pack that fails and the packs before it stay (coordinator, 28 Dec 2026
      # 13:24 UTC: one combined run, each pack a separate part).
      if calls and (removal.get(path) or removal.get(previous) or any(removal.values())):
        calls.append(PART_BREAK)
      previous = path
      for work in read_works([path]):
        # An author fix ({"author_fix": {...}}) is one call of its own, not a work
        # (pg_temp.fix_classic_author in load-classic.sql; classics loader thread, 16 Dec 2026).
        if "author_fix" in work:
            payload = json.dumps(work["author_fix"], ensure_ascii=False)
            calls.append((work["author_fix"].get("name", "author fix"),
                          f"select pg_temp.fix_classic_author({dollar_quote(payload)}::jsonb);\n"))
            continue
        # An author's page fields ({"author_details": {"name": ..., "bio_views": ...}}) go through the
        # platform's own helper, which never overwrites a field staff changed (AUTHOR-1a).
        if "author_details" in work:
            details = dict(work["author_details"])
            name = details.pop("name")
            payload = json.dumps(details, ensure_ascii=False)
            calls.append((name, f"select public.fill_classic_author_details({dollar_quote(name)}, "
                                f"{dollar_quote(payload)}::jsonb);\n"))
            continue
        # A wrong copy named by its address ({"copy_by_address": {...}}; MIXED-COPIES, 23 Dec 2026)
        # is one call of its own: pg_temp.copy_by_address hides, unhides or deletes it after its checks.
        if "copy_by_address" in work:
            order = work["copy_by_address"]
            missing = [key for key in ("step", "remove", "keep", "wrong_translator", "reason") if not order.get(key)]
            if missing or order["step"] not in ("hide", "unhide", "delete"):
                raise ValueError(f"copy_by_address {order.get('remove')}: needs step (hide, unhide or delete), "
                                 f"remove, keep, wrong_translator and reason; missing {missing}")
            payload = json.dumps(order, ensure_ascii=False)
            calls.append((order["remove"], f"select pg_temp.copy_by_address({dollar_quote(payload)}::jsonb);\n"))
            continue
        # A translation with an unclear translator, deleted by its address ({"unclear_translator": {...}};
        # UNCLEAR-TRANSLATOR, 27 Dec 2026): at most 20 in a pack, each with the whole country list.
        if "unclear_translator" in work:
            order = work["unclear_translator"]
            missing = [key for key in ("id", "title", "language", "all_countries", "reason") if not order.get(key)]
            if bool(order.get("slug")) == bool(order.get("source_url")):
                missing.append("slug or source_url (exactly one)")
            if missing or len(set(order.get("all_countries") or [])) < 249:
                raise ValueError(f"unclear_translator {order.get('slug') or order.get('id')}: needs slug or source_url, id, title, "
                                 f"language, reason and the whole country list (all_countries); missing {missing}")
            unclear_count += 1
            if unclear_count > 20:
                raise ValueError("unclear_translator: at most 20 deletions in one pack")
            payload = json.dumps(order, ensure_ascii=False)
            calls.append((order.get("slug") or order["id"], f"select pg_temp.unclear_translator({dollar_quote(payload)}::jsonb);\n"))
            continue
        # A hidden translation shown under its open license ({"open_licence_show": {...}};
        # OPEN-LICENCE-SHOW, 27 Dec 2026): exact source_url, title and language, a CC link and the countries.
        if "open_licence_show" in work:
            order = work["open_licence_show"]
            missing = [key for key in ("id", "source_url", "title", "language", "licence_url", "reason") if not order.get(key)]
            if not isinstance(order.get("countries"), list):
                missing.append("countries (a list, may be empty)")
            if missing:
                raise ValueError(f"open_licence_show {order.get('id')}: missing {missing}")
            payload = json.dumps(order, ensure_ascii=False)
            calls.append((order["id"], f"select pg_temp.open_licence_show({dollar_quote(payload)}::jsonb);\n"))
            continue
        # A loaded classic's rating corrected by its address ({"rating_by_address": {...}}, 23 Dec 2026).
        if "rating_by_address" in work:
            order = work["rating_by_address"]
            missing = [key for key in ("slug", "title", "from", "to", "reason") if not order.get(key)]
            if missing or {order.get("from"), order.get("to")} - {"all_ages", "13_plus", "16_plus", "18_plus"}:
                raise ValueError(f"rating_by_address {order.get('slug')}: needs slug, title, from, to and reason "
                                 f"(ratings all_ages, 13_plus, 16_plus or 18_plus); missing {missing}")
            payload = json.dumps(order, ensure_ascii=False)
            calls.append((order["slug"], f"select pg_temp.rating_by_address({dollar_quote(payload)}::jsonb);\n"))
            continue
        # A loaded classic's own title corrected by its address ({"title_by_address": {...}}; TITLE-BY-ADDRESS,
        # 28 Dec 2026): for twin pages with the same title, author and language.
        if "title_by_address" in work:
            order = work["title_by_address"]
            missing = [key for key in ("slug", "title", "author", "language", "to", "reason") if not order.get(key)]
            to = order.get("to") or ""
            if missing or not 1 <= len(to) <= 300 or to != to.strip():
                raise ValueError(f"title_by_address {order.get('slug')}: needs slug, title, author, language, "
                                 f"to (1 to 300 signs) and reason; missing {missing}")
            payload = json.dumps(order, ensure_ascii=False)
            calls.append(("TITLES " + order["slug"], f"select pg_temp.title_by_address({dollar_quote(payload)}::jsonb);\n"))
            continue
        # A loaded classic's chapter titles corrected by its address ({"chapter_title_by_address": {...}};
        # CHAPTER-TITLE-BY-ADDRESS, 27 Dec 2026). Each new title passes the chapter-title check.
        if "chapter_title_by_address" in work:
            order = work["chapter_title_by_address"]
            # Without an address (a 16+ book; coordinator, 1 Jan 2027) the loader finds it by title, author,
            # language and translator, with the same guards.
            missing = [key for key in ("title", "language", "chapters", "reason") if not order.get(key)]
            if not order.get("slug") and not order.get("author"): missing.append("slug or author")
            if missing:
                raise ValueError(f"chapter_title_by_address {order.get('slug') or order.get('title')}: missing {missing}")
            for row in order["chapters"]:
                to = row.get("to") or ""
                if not isinstance(row.get("number"), int) or row.get("from") is None or not 1 <= len(to) <= 200 or to != to.strip():
                    raise ValueError(f"chapter_title_by_address {order.get('slug') or order['title']}: row {row} needs number, from and a to of 1 to 200 signs")
                if chapter_titles.weak_title(to) or "gutenberg" in to.lower():
                    raise ValueError(f"chapter_title_by_address {order.get('slug') or order['title']}: new title {to!r} fails the chapter-title check")
            payload = json.dumps(order, ensure_ascii=False)
            calls.append(("TITLES " + (order.get("slug") or order["title"]), f"select pg_temp.chapter_title_by_address({dollar_quote(payload)}::jsonb);\n"))
            continue
        # A loaded classic's first-publication year emptied by its address ({"clear_first_published": {...}};
        # CLEAR-FIRST-PUBLISHED, 28 Dec 2026): only while the year still equals "was".
        if "clear_first_published" in work:
            order = work["clear_first_published"]
            missing = [key for key in ("slug", "id", "title", "language", "reason") if not order.get(key)]
            if missing or not isinstance(order.get("was"), int) or isinstance(order.get("was"), bool):
                raise ValueError(f"clear_first_published {order.get('slug')}: needs slug, id, title, language, "
                                 f"was (a year) and reason; missing {missing}")
            payload = json.dumps(order, ensure_ascii=False)
            calls.append(("YEAR " + order["slug"], f"select pg_temp.clear_first_published({dollar_quote(payload)}::jsonb);\n"))
            continue
        # A loaded classic's first-publication year set by its address ({"first_published_by_address": {...}};
        # FIRST-PUBLISHED-BY-ADDRESS, 1 Jan 2027): only while the year still equals "was"; "to" is a whole
        # number from -3000 to this year. At most 300 of these lines in a part.
        if "first_published_by_address" in work:
            order = work["first_published_by_address"]
            missing = [key for key in ("slug", "id", "title", "language", "reason") if not order.get(key)]
            years = [order.get("was"), order.get("to")]
            if missing or not all(isinstance(y, int) and not isinstance(y, bool) for y in years):
                raise ValueError(f"first_published_by_address {order.get('slug')}: needs slug, id, title, language, "
                                 f"was and to (whole years) and reason; missing {missing}")
            if not -3000 <= order["to"] <= datetime.date.today().year or order["to"] == order["was"]:
                raise ValueError(f"first_published_by_address {order['slug']}: to must be from -3000 to this year "
                                 f"and differ from was")
            payload = json.dumps(order, ensure_ascii=False)
            calls.append(("YEARSET " + order["slug"], f"select pg_temp.first_published_by_address({dollar_quote(payload)}::jsonb);\n"))
            continue
        # A row that moves text (load-classic.sql Step 3m) locks its moving chapters until its part ends, so
        # it shares a part with no other book (Quinn, 1 Jan 2027): a break before and after its pieces.
        moving = "moves_from" in work
        if moving and calls and calls[-1] != PART_BREAK:
            calls.append(PART_BREAK)
        for piece in pieces(work):
            payload = json.dumps(piece, ensure_ascii=False)
            calls.append((work["title"], f"select pg_temp.load_classic({dollar_quote(payload)}::jsonb);\n"))
        if moving:
            calls.append(PART_BREAK)
    # Step 3: pack the calls into parts and write them, numbered so they sort in run order.
    os.makedirs(out_dir, exist_ok=True)
    parts = group_into_parts(calls)
    for number, part in enumerate(parts, 1):
        books = {(title, (re.search(r'"source_url": "([^"]*)"', call) or re.search("", "")).group(0)) for title, call in part}
        if len(books) > 1 and any('"moves_from":' in call for _, call in part):
            raise ValueError(f"part {number}: a row that moves text shares its part with another book")
    for number, part in enumerate(parts, 1):
        with open(os.path.join(out_dir, f"part-{number:03d}.sql"), "w", encoding="utf-8") as out:
            out.write(part_text(number, len(parts), part, loader))
    print(f"{sum(1 for c in calls if c != PART_BREAK)} calls in {len(parts)} parts, written to {out_dir}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
