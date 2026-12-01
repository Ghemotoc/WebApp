"""Put back chapter titles that the builders cut at 120 characters.

Classics load, 1 Dec 2026. The database keeps a chapter title of at most 120 characters
(chapters.draft_title; load-classic.sql cuts with left(..., 120)), and the builders cut longer
titles there too, in the middle of a word: about 135 chapters lost the end of their title
(Gargantua's "Comment Gargantua ... Chap. xxij", the chronicler's headings in Ureche's
Letopisețul, the Federalist Papers' long titles). The title is the author's text, so it must
not be lost. This tool finds each cut title's full wording in the saved source page and:
- shortens the chapter title at a word, with "…", so it fits the 120 characters, and
- starts the chapter with the full title as a bold line, so every word of it is still there.

Who calls it: a person or the cloud session, on a pack, before tools/add_country_blocks.py:
    python3 tools/long_titles.py <pack.jsonl.gz> --sources out/live-sources out/new-sources \
        [--pages <folder of saved page views>] --out <new pack.jsonl.gz>
What it calls next: nothing; the pack goes on to add_country_blocks.py and the load.
Inputs: the pack, and folders holding each work's saved source (<id>.json.gz with "html"/
"main"/"subpages", <id>.xhtml.gz from Standard Ebooks, or <id>.html, a saved page view).
Errors: a work whose cut title can't be found in its source is listed and left as it was,
and the tool ends with exit code 1, so the pack is not loaded with a title still cut.
"""

import argparse
import glob
import gzip
import html
import json
import os
import re
import sys

TITLE_LIMIT = 120  # chapters.draft_title and stories.title in the database
BLOCK_TAGS = r"</?(?:p|div|h[1-6]|li|tr|td|th|br|section|header|title|span class=\"sc\")\b[^>]*>"


def shortened(full_title):
    """Cut a title at the last whole word that fits, and mark the cut with "…".

    Input: the full title. Returns: a title of at most 120 characters.
    """
    if len(full_title) <= TITLE_LIMIT:
        return full_title
    room = full_title[: TITLE_LIMIT - 1]
    cut = room.rsplit(" ", 1)[0] if " " in room else room
    return cut.rstrip(" ,;:.–-—(") + "…"


def with_full_title(full_title, body):
    """Start a chapter with its full title as a bold line, unless it already starts with it."""
    plain_start = re.sub(r"[*\\]", "", body[: len(full_title) + 20])
    if re.sub(r"\s+", " ", plain_start).startswith(re.sub(r"\s+", " ", full_title)):
        return body
    escaped = re.sub(r"([*_`\[\]<>])", r"\\\1", full_title)
    return f"**{escaped}**\n\n{body}"


def source_lines(work_id, folders):
    """Every line of text in a work's saved source, with spaces made single.

    Inputs: the work's id and the folders to look in. Returns: a list of lines, or None when
    no saved source is found.
    """
    for folder in folders:
        for path in glob.glob(os.path.join(folder, work_id + ".*")):
            opener = gzip.open if path.endswith(".gz") else open
            text = opener(path, "rt", encoding="utf-8").read()
            if path.endswith(".json.gz") or path.endswith(".json"):
                record = json.loads(text)
                pages = [record.get("html") or "", record.get("main") or ""]
                pages += [page.get("html") or "" for page in record.get("subpages") or []]
                text = "\n".join(page if isinstance(page, str) else "" for page in pages)
            text = re.sub(r"<(script|style)\b.*?</\1>", " ", text, flags=re.S)
            text = re.sub(BLOCK_TAGS, "\n", text)
            text = html.unescape(re.sub(r"<[^>]+>", "", text))
            return [re.sub(r"\s+", " ", line).strip() for line in text.split("\n") if line.strip()]
    return None


def normalised(text):
    """Letters and digits only, lower case: so "M me" and "Mme" or two spacings compare equal."""
    return re.sub(r"[\W_]+", "", text).lower()


def full_title_of(cut_title, lines, body):
    """Find how a cut title goes on in the source.

    The cut title may join several headings ("Part I: ..., I: Mr. Sherlock Holmes"), so the
    tool looks for the source line that holds its last piece and carries that line to its end.
    A heading broken over two lines is found by also reading each line joined to the next.
    Inputs: the cut title, the source lines and the chapter's body. Returns: the full title,
    or None.
    """
    pieces = re.split(r"(?<=[,:;])\s+", cut_title)
    body_line = line_of_body(body, lines)
    # Try the whole title first, then without its first piece, and so on: the longest words
    # that are on one line of the source are the surest match (a short piece like "Sacred, and S"
    # is also in the text). A long piece may sit anywhere in a line; a short one must start it.
    for count in range(len(pieces), 0, -1):
        key = normalised(" ".join(pieces[-count:]))
        if len(key) < 3:
            continue
        found = next((hits for width in (1, 2, 3, 4) for hits in [matches(key, lines, width, body)] if hits), [])
        endings = {ending for _, ending in found}
        if not endings:
            continue
        chosen = one_ending(found, endings, body_line)
        if chosen is not None:
            return (cut_title + chosen).strip()
    return None


def matches(key, lines, width, body):
    """Where the letters of key are in the source, reading lines one by one (width 1) or each
    joined to the next ones (width 2 to 4, for a heading broken over several lines). Returns a list of
    (line number, the rest of the line after the match)."""
    found = []
    for number in range(len(lines)):
        window = " ".join(lines[number:number + width])
        window_key = normalised(window)
        position = window_key.find(key) if len(key) >= 12 else (0 if window_key.startswith(key) else -1)
        if position < 0:
            continue
        # The rest of the line where the match ends (a heading may run over several lines).
        letters_left = position + len(key)
        for line in lines[number:number + width]:
            line_letters = len(normalised(line))
            if letters_left <= line_letters:
                ending = rest_of_line(line, letters_left)
                ending_line = lines.index(line, number)
                break
            letters_left -= line_letters
        ending += heading_continued(lines, ending_line, body)
        if ending.strip():
            found.append((number, ending.rstrip()))
    return found


def heading_continued(lines, line_number, body):
    """A heading the source broke over lines ("... les grosses cloches de l'ecclise" / "nostre
    dame. Chap. xvi"): add the next short lines while the line before ends on a lower-case word
    and the next line is not where the chapter's own text starts. At most two lines."""
    body_start = normalised(re.sub(r"^\*\*[^\n]*\*\*\n\n", "", body.strip())[:200])
    added = ""
    current = lines[line_number]
    for next_line in lines[line_number + 1:line_number + 3]:
        # Only a line that stops mid-phrase goes on: its last word is in lower case and no
        # closing punctuation follows (a title-case contents list ends each line on a capital).
        if not re.search(r"(^|\s)[a-zà-ÿ][\w’'-]*\s*$", current) or len(next_line) >= 80:
            break
        next_key = normalised(next_line)
        if not next_key or body_start.startswith(next_key) or next_key in body_start:
            break
        added += " " + next_line
        current = next_line
    return added


def one_ending(found, endings, body_line):
    """Pick the ending when the source has more than one: the same words with site lines after
    them count as one, and otherwise the heading nearest before the chapter's first words wins.
    Returns the ending, or None when it is still unclear."""
    shortest = min(endings, key=len)
    if all(ending.startswith(shortest) for ending in endings):
        return shortest
    if body_line is not None:
        before = [(number, ending) for number, ending in found if number <= body_line]
        if before:
            return max(before)[1]
    return None


def line_of_body(body, lines):
    """The number of the source line where the chapter's first words are, or None."""
    plain = re.sub(r"^(\*\*[^\n]*\*\*|#+ [^\n]*)\n\n", "", body.strip())
    words = normalised(" ".join(plain.split()[:8]))
    if len(words) < 15:
        return None
    for number, line in enumerate(lines):
        if words in normalised(line):
            return number
    return None


def rest_of_line(line, letters):
    """The text of a line after its first so many letters and digits."""
    seen = 0
    for index, character in enumerate(line):
        if normalised(character):
            seen += 1
        if seen == letters:
            return line[index + 1:]
    return ""


def group_title(chapter):
    """For a chapter joined from short pieces (mdtools.runs: "<prefix>: <first> – <last>"), the
    name rebuilt from its first and last ### headings; otherwise None."""
    headings = re.findall(r"(?m)^### (.+)$", chapter["body"])
    if " – " not in chapter["title"] or len(headings) < 2:
        return None
    start = chapter["title"].split(" – ")[0]
    if not start.endswith(headings[0].strip()):
        return None
    return f"{start} – {headings[-1].strip()}"


def fix_work(work, folders):
    """Put back every cut chapter title of one work. Returns (work, list of titles not found)."""
    cut = [chapter for chapter in work["chapters"] if len(chapter["title"]) == TITLE_LIMIT]
    if not cut:
        return work, []
    lines = source_lines(work["id"], folders)
    if lines is None:
        return work, [chapter["title"] for chapter in cut]
    not_found, chapters = [], []
    for chapter in work["chapters"]:
        if len(chapter["title"]) != TITLE_LIMIT:
            chapters.append(chapter)
            continue
        full = full_title_of(chapter["title"], lines, chapter["body"])
        group = group_title(chapter)
        if not full and group:
            # A chapter made of several short pieces ("Volume II: first – last") holds every
            # piece's title as a heading already; only its own name needs to fit.
            chapters.append({**chapter, "title": shortened(group)})
            continue
        if not full and re.match(r"\*\*[^\n]{100,}\*\*\n", chapter["body"]):
            # The chapter already starts with its whole heading in bold (spelt as printed; the
            # page name the title came from may spell it the modern way): only mark the cut.
            chapters.append({**chapter, "title": shortened(chapter["title"].rstrip() + " …")})
            continue
        if not full:
            not_found.append(chapter["title"])
            chapters.append(chapter)
            continue
        full = re.sub(r"\s+", " ", full)
        chapters.append({**chapter, "title": shortened(full), "body": with_full_title(full, chapter["body"])})
    return {**work, "chapters": chapters}, not_found


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("pack")
    parser.add_argument("--sources", nargs="+", required=True)
    parser.add_argument("--out", required=True)
    arguments = parser.parse_args()
    missing, fixed, lines_out = [], 0, []
    for line in gzip.open(arguments.pack, "rt", encoding="utf-8"):
        work = json.loads(line)
        new_work, not_found = fix_work(work, arguments.sources)
        if new_work is not work:
            fixed += sum(1 for a, b in zip(work["chapters"], new_work["chapters"]) if a["title"] != b["title"])
        missing += [(work["id"], title) for title in not_found]
        lines_out.append(json.dumps(new_work, ensure_ascii=False))
    with gzip.open(arguments.out, "wt", encoding="utf-8") as out:
        out.write("\n".join(lines_out) + "\n")
    print(f"{fixed} titles put back; {len(missing)} not found")
    for work_id, title in missing:
        print("  NOT FOUND", work_id, title)
    sys.exit(1 if missing else 0)


if __name__ == "__main__":
    main()
