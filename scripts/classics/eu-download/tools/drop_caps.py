"""Find and put back first letters that a site drew as a picture (a drop cap) and the builders lost.

Classics load, 1 Dec 2026. Some Wikisource editions start each chapter with a big picture of its
first letter: "Q" drawn as an image, then "uand Pantagruel fut ne". The text has no letter
there, so the converter's output starts the chapter with "uand". Robert's rule (30 Nov and 1 Dec
2026): a classic holds the author's words word for word, so every lost letter must come back.

How the letter is found, for a paragraph that starts a chapter or a section in lower case:
- the fragment's first word ("uand") must be rare as a word of its own in the same work, and
- one capital letter, put in front, must make a word the work uses elsewhere ("Quand"),
  best followed by the same next word ("Quand Pantagruel"); the letter that wins clearly is used.
Where the source kept the letter as hidden text (Italian Wikisource: the picture, then
<span style="display:none;">Q</span>), that exact letter is put back. Every other guess is only
reported ("SUSPECT"): the letter is not in the source, so a person checks it and writes it as a
row of editorial-fixes.csv, or the work is withdrawn. Nothing is guessed silently.

Who calls it: a person or the cloud session, on a pack, before tools/final_pass.py:
    python3 tools/drop_caps.py <pack.jsonl.gz> --sources out/live-sources out/new-sources [--out <new pack>]
Without --out it only reports. What it calls next: nothing; the pack goes on to final_pass.py.
Errors: a hidden letter whose words can't be found in the pack is listed ("NOT PLACED") and the
tool ends with exit code 1, so a pack is not loaded half fixed.
"""

import argparse
import collections
import glob
import gzip
import html
import json
import os
import re
import sys

LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZÀÁÂÄÇÈÉÊÎÓÔÖÚÜŁŚŻŹĆŃ"
WORD = re.compile(r"[\w’']+")
SEPARATORS = {"* * *", "***", "⁂", "—", "-"}


# Italian Wikisource draws the letter as a picture and keeps it as hidden text right after it:
# <img ...></a></span><span style="display:none;">Q</span>uel ramo ... The letter is exact.
HIDDEN_LETTER = re.compile(r'<img[^>]*>(?:\s*</a>)?(?:\s*</span>)*\s*<span style="display:\s*none;?">([^<]{1,3})</span>')
# Other pages name the letters in the picture's alt text instead (<img alt="Luc" ...>, then
# "ia s’era risentita"): one capital and at most two more letters.
ALT_LETTER = re.compile(r'<img alt="([A-ZÀ-ÝŁŚŻ][A-Za-zà-ÿ’\' ]{0,14}|[A-ZÀ-Ý]&#39;)"[^>]*>(?:\s*</a>)?(?:\s*</span>)*(?!\s*<span style="display)')

SITE_PICTURES = {"Sister Projects", "Texte validé", "Séparateur", "Texte entier"}


def hidden_letters(work_id, folders):
    """The hidden drop-cap letters in a work's saved source, in page order.

    Inputs: the work's id and the folders of saved sources. Returns: a list of
    (letter, the first plain words after it, with any leading space kept).
    """
    for folder in folders:
        for path in glob.glob(os.path.join(folder, work_id + ".json.gz")):
            record = json.loads(gzip.open(path, "rt", encoding="utf-8").read())
            pages = [record.get("html") or ""]
            for page in [record.get("main")] + list(record.get("subpages") or []):
                pages.append(page.get("html") if isinstance(page, dict) else (page or ""))
            found = []
            for page in pages:
                page = re.sub(r"<(style|script)\b.*?</\1>", "", page or "", flags=re.S)
                hidden = list(HIDDEN_LETTER.finditer(page))
                hidden_starts = {match.start() for match in hidden}
                # A picture with both an alt and a hidden letter counts once, by its hidden letter.
                alts = [match for match in ALT_LETTER.finditer(page) if match.start() not in hidden_starts]
                for match in sorted(hidden + alts, key=lambda item: item.start()):
                    following = html.unescape(re.sub(r"<[^>]+>", "", page[match.end():match.end() + 800]))
                    # Only a letter that a word goes on from: lower-case text must follow.
                    # The page already prints the letter again ("I" hidden, then "Il qual"): nothing lost.
                    if following.lstrip().startswith(match.group(1)):
                        continue
                    # An alt that names a site picture (a separator, the "sister projects" logo,
                    # the "text checked" badge) or stands apart from the text is not a letter.
                    if match.re is ALT_LETTER and (match.group(1) in SITE_PICTURES or following.startswith(("\n\n", " \n"))):
                        continue
                    if re.match(r"\s*[a-zà-ÿ’',]", following) or match.re is HIDDEN_LETTER:
                        kind = "hidden" if match.re is HIDDEN_LETTER else "alt"
                        letters = html.unescape(match.group(1)).replace("'", "’")
                        # An alt in capitals ("LA", "QUI") is the word as the picture draws it.
                        if kind == "alt" and len(letters) > 1 and letters.isupper():
                            letters = letters.capitalize()
                        found.append((letters, following[:40], kind))
            # The same words after an alt and a hidden letter: one picture, keep the hidden letter.
            hidden_texts = {following.strip()[:20] for _, following, kind in found if kind == "hidden"}
            return [entry for entry in found if entry[2] == "hidden" or entry[1].strip()[:20] not in hidden_texts]
    return []


def joiner_for(letter, spacing, key, words):
    """A space between the letter and the text after it, or nothing.

    The source's own space decides ("I</span> due arrotini" is "I due"). Without one, the letter
    still stands alone when it is a word of its own and joined it would make a word the work never
    uses ("E" + "per venir" is "E per venir", not "Eper").
    """
    # Only a real space counts: a new line after a closed block (</div>) prints nothing.
    if " " in spacing or "\xa0" in spacing:
        return " "
    # An elided letter ("L’" + "urtar") or a fragment that starts with an apostrophe or a comma
    # joins without a space.
    if letter.endswith(("’", "'")) or key.startswith(("’", "'", ",")):
        return ""
    if letter.endswith(" "):
        return ""
    first_word = re.match(r"[\w’']*", key).group(0).lower()
    joined = (letter + first_word).lower()
    if first_word and words[joined] == 0 and words[first_word] > 0 and words[letter.lower()] > 0:
        return " "
    return ""


def alt_makes_a_word(letter, spacing, key, words):
    """True when an alt text's letters, put in front of key, give a word the work uses elsewhere."""
    first_word = re.match(r"[\w’']*", key).group(0).lower()
    joiner = joiner_for(letter, spacing, key, words)
    if joiner or key.startswith(","):
        # The alt is a whole word or words ("Chi", "Quello stesso"): each must be in the work.
        return all(words[part] > 0 for part in letter.lower().replace("’", " ").split())
    if letter.endswith("’"):
        return words[(letter + first_word).lower()] > 0 or words[first_word] > 0
    return words[(letter + first_word).lower()] > 0


def put_back_hidden(work, letters, report):
    """Put each hidden letter in front of the paragraph that starts with the words after it.

    The letters are matched in order through the work, so a fragment that comes twice is not
    taken twice. Returns the work and the letters that could not be placed.
    """
    chapters = [dict(chapter) for chapter in work["chapters"]]
    words, _ = word_counts(work)
    not_placed = []
    chapter_number, position = 0, 0
    for letter, following, kind in letters:
        stripped = following.lstrip()
        spacing = following[: len(following) - len(stripped)]
        # The words to look for: up to 20 characters of plain text on the first line.
        key = re.sub(r"\s+", " ", stripped.split("\n")[0])[:20]
        # Stop at the first markdown mark: the pack may have "*raro*" where the page had <i>raro</i>.
        key = re.split(r"[*_\[\\]", key)[0].rstrip()
        if len(key) < 2:
            not_placed.append((letter, following))
            continue
        # An alt text is a description and may hold more letters than the picture ("Com" for a
        # drawn "C" before "ome un branco"): it is used only when the word it makes is one the
        # work uses elsewhere; otherwise a person decides.
        if kind == "alt" and not alt_makes_a_word(letter, spacing, key, words):
            not_placed.append((letter, following))
            continue
        # A paragraph start, perhaps after markdown marks ("*", "**", "> ").
        # The letter may be there already (a later build kept it): then it is only passed over.
        pattern = re.compile(r"(^|\n)([*_>\s—«“\"-]*)(" + re.escape(letter) + r" ?)?" + re.escape(key))
        placed = False
        for number in range(chapter_number, len(chapters)):
            body = chapters[number]["body"]
            start = position if number == chapter_number else 0
            match = pattern.search(body, start)
            if not match:
                continue
            insert_at = match.start() + len(match.group(1)) + len(match.group(2))
            joiner = joiner_for(letter, spacing, key, words)
            if not match.group(3):
                body = body[:insert_at] + letter + joiner + body[insert_at:]
                chapters[number]["body"] = body
            report.append((work["id"], number, letter + joiner + key[:15], "hidden", 0))
            chapter_number, position, placed = number, insert_at + len(letter), True
            break
        if not placed:
            not_placed.append((letter, following))
    return {**work, "chapters": chapters}, not_placed


def word_counts(work):
    """How often each word and each pair of words appears in the work, in lower case."""
    words, pairs = collections.Counter(), collections.Counter()
    for chapter in work["chapters"]:
        tokens = [token.lower() for token in WORD.findall(chapter["body"])]
        words.update(tokens)
        pairs.update(zip(tokens, tokens[1:]))
    return words, pairs


def starts_section(paragraphs, index):
    """True when paragraph number index opens the chapter or follows a heading or separator."""
    if index == 0:
        return True
    previous = paragraphs[index - 1].strip()
    if previous.startswith("#") or previous in SEPARATORS:
        return True
    # A short bold or numbered line on its own is a heading too ("**III**", "IV.").
    return bool(re.fullmatch(r"\*\*[^*\n]{1,80}\*\*|[IVXLC\d]+\.?", previous))


def best_letter(fragment, next_word, words, pairs):
    """The capital letter that best completes fragment, or None when no letter wins clearly.

    Inputs: the paragraph's first word without its letter, the word after it, and the work's
    counts. Returns: (letter, score) or None.
    """
    fragment_lower = fragment.lower()
    # A fragment the work often uses as a word of its own ("a", "in", "di") is a real word that
    # simply starts the paragraph in lower case ("a Giovanna", "in Mingharting"): leave it.
    if words[fragment_lower] >= 5:
        return None
    scores = {}
    for letter in LETTERS:
        whole = (letter + fragment).lower()
        score = pairs[(whole, next_word)] * 10 + words[whole]
        if score:
            scores[letter] = score
    if not scores:
        return None
    ranked = sorted(scores.items(), key=lambda item: -item[1])
    letter, score = ranked[0]
    runner_up = ranked[1][1] if len(ranked) > 1 else 0
    # The fragment must be rarer on its own than the completed word, and the winner clear.
    if words[fragment_lower] - 1 >= score or score < 2 or score < runner_up * 3:
        return None
    return letter, score


def fix_work(work, report):
    """Put back lost first letters in one work. Returns the work and the unsure fragments."""
    words, pairs = word_counts(work)
    unsure, chapters = [], []
    for number, chapter in enumerate(work["chapters"]):
        paragraphs = chapter["body"].split("\n\n")
        for index, paragraph in enumerate(paragraphs):
            match = re.match(r"([a-zà-ÿ’'][\w’']*)\s+([\w’']+)", paragraph.lstrip())
            if not match or not starts_section(paragraphs, index):
                continue
            fragment, next_word = match.group(1), match.group(2).lower()
            choice = best_letter(fragment, next_word, words, pairs)
            if choice is None:
                if words[fragment.lower()] <= 2:
                    unsure.append((number, paragraph.strip()[:50]))
                continue
            letter, score = choice
            stripped = paragraph.lstrip()
            paragraphs[index] = paragraph[: len(paragraph) - len(stripped)] + letter + stripped
            report.append((work["id"], number, letter + fragment, next_word, score))
        chapters.append({**chapter, "body": "\n\n".join(paragraphs)})
    return {**work, "chapters": chapters}, unsure


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("pack")
    parser.add_argument("--sources", nargs="+", required=True, help="folders of saved sources")
    parser.add_argument("--out")
    arguments = parser.parse_args()
    report, problems, suspects, lines_out = [], [], [], []
    for line in gzip.open(arguments.pack, "rt", encoding="utf-8"):
        work = json.loads(line)
        letters = hidden_letters(work["id"], arguments.sources)
        if letters:
            # Step 1: the exact letters the source kept as hidden text.
            work, not_placed = put_back_hidden(work, letters, report)
            problems += [(work["id"], letter, following) for letter, following in not_placed]
        else:
            letters = []
        # Step 2: guesses for the rest, only reported; a person turns the right ones into rows
        # of editorial-fixes.csv (the letter is not in the source, so it is never guessed silently).
        _, unsure = fix_work(work, suspects)
        suspects += [(work["id"], number, text, "", "unsure") for number, text in unsure]
        lines_out.append(json.dumps(work, ensure_ascii=False))
    for work_id, number, word, kind, score in report:
        print("PUT BACK", work_id, number, word)
    for work_id, number, word, next_word, score in suspects:
        print("SUSPECT", work_id, number, repr(word), next_word, score)
    for work_id, letter, following in problems:
        print("NOT PLACED", work_id, letter, repr(following[:30]))
    if arguments.out:
        with gzip.open(arguments.out, "wt", encoding="utf-8") as out:
            out.write("\n".join(lines_out) + "\n")
    sys.exit(1 if problems else 0)


if __name__ == "__main__":
    main()
