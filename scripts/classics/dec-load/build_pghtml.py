"""decfirstlist: the first-list books from the catalogue's proofread HTML, one chapter per heading
(the coordinator, 25 Dec 2026: the 25 first-list books with no page; whole book, the author's text only).

The plain-text converter (build.py) cut these books badly (North of Boston came out as 75 words,
The Waste Land as one chapter, front matter kept), so this reads the HTML edition of the same
catalogue number instead, where the headings are marked. Each book has its own rules below:
which heading opens the book, which headings start a chapter, which ones lead a part of the
book, and what is not the author's (editors' introductions and notes, transcribers' notes,
publishers' lists, contents pages, illustration lists): those are left out.

Formatting is all that changes: check.py compares every word with the downloaded file.
Usage: python3 -I build_pghtml.py <work dir> [<number> ...]
Reads <work dir>/raw/pghtml/<number>.html and <work dir>/works/decfirstlist/<id>.json (build.py's
record, for its details); writes the record back with the new chapters (the first build is kept
in works/decfirstlist-generic/, outside the pack folder).
"""
import json
import os
import re
import shutil
import sys

from bs4 import BeautifulSoup, NavigableString, Tag

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "eu-download", "tools"))
from mdtools import inline, split_long, tidy_paragraph  # noqa: E402

ROMAN = r"[IVXLC]+"


def title_case(text):
    """'THE NIGHT OF THE TRAGEDY' -> 'The Night of the Tragedy': small words stay small, except first
    and after a full stop or colon; each part of a hyphenated word is capitalised ('Screw-Guns',
    'Winnie-the-Pooh'); Roman numerals stay capitals."""
    small = {"a", "an", "and", "as", "at", "but", "by", "for", "in", "of", "on", "or", "the", "to", "with", "from", "into", "o'"}

    def cap(core, first):
        if not first and core in small:
            return core
        return core[:1].upper() + core[1:]

    out, first = [], True
    for word in text.lower().split(" "):
        core = re.sub(r"^[^\w]+", "", word)
        lead = word[:len(word) - len(core)]
        parts = core.split("-")
        out.append(lead + "-".join(cap(part, first and i == 0) for i, part in enumerate(parts)))
        first = bool(re.search(r"[.:]$", word))
    text = " ".join(out)
    return re.sub(r"\b([IVXLC]+)\b", lambda m: m.group().upper(), text, flags=re.I) if False else re.sub(
        r"\b(Ii|Iii|Iv|Vi|Vii|Viii|Ix|Xi|Xii|Xiii|Xiv|Xv|Xvi|Xvii|Xviii|Xix|Xx|Xxi|Xxii|Xxiii|Xxiv|Xxv|Xxvi|Xxvii|Xxviii)\b",
        lambda m: m.group().upper(), text)


def clean(text):
    return re.sub(r"\s+", " ", text).strip()


def chapter_title(text):
    """'CHAPTER V. “IT ISN’T STRYCHNINE, IS IT?”' -> 'Chapter V. “It Isn’t Strychnine, Is It?”';
    a heading already in mixed case stays as it is."""
    text = clean(text)
    return title_case(text) if text == text.upper() else text


# Each book: start (the heading, or the paragraph, where the book's text begins), rules [(heading
# regex, action)], paragraph rules [(regex, action)], titles {heading: chapter title}, the edition
# year for the credit line.
# Heading actions: chapter (a new chapter), part (a heading that leads a part: it prefixes the next
# chapter's title), lead (the heading's words open the next chapter, as a dedication does), skip
# (leave out this heading and what follows, up to the next chapter, part or resume), stop (the end
# of the book), notes (a new chapter, and every later heading stays inside it), sub (stays inside
# the chapter as a bold line), drop (the heading line alone goes).
# Paragraph actions: drop (this paragraph goes), stop (the book ends before it), resume (the text
# starts again here after a skip).
BOOKS = {
    "4300": {"id": "en-dec-ulysses", "year": "1922", "start": r"^— I —$",
             "rules": [(r"^— (I|II|III) —$", "part"), (r"^\[ \d+ \]$", "chapter"), (r".", "sub")],
             "part_title": lambda part, ch: f"Part {part.strip('— ')}, chapter {ch.strip('[] ')}"},
    "863": {"id": "en-dec-the-mysterious-affair-at-styles", "year": "1920", "start": r"^CHAPTER I\.",
            "rules": [(r"^CHAPTER ", "chapter")]},
    "1155": {"id": "en-dec-the-secret-adversary", "year": "1922", "start": r"^PROLOGUE$",
             "rules": [(r"^(PROLOGUE|CHAPTER )", "chapter")]},
    "67098": {"id": "en-dec-winnie-the-pooh", "year": "1926", "start": r"^INTRODUCTION$",
              "rules": [(r"^INTRODUCTION$", "chapter"), (r"^CONTENTS$", "skip"), (r"^WINNIE-THE-POOH$", "drop"),
                        (r"^CHAPTER " + ROMAN + "$", "part"), (r"^IN WHICH", "chapter")],
              "prules": [(r"^Printed in Canada", "stop")],
              "fix": [("Ã¦", "æ")],  # one word double-encoded in the HTML (the plain text has "Encyclopædia")
              "part_title": lambda part, ch: f"{title_case(part)}: {title_case(ch)}"},
    "323": {"id": "en-dec-verses-1889-1896", "year": "1919", "start": r"^BARRACK-ROOM BALLADS AND OTHER VERSES$",
            "rules": [(r".", "chapter")]},
    "1034": {"id": "en-dec-poems", "year": "1920", "start": r"^Preface$",
             "rules": [(r"^Appendix$", "stop"), (r".", "chapter")],
             "prules": [(r"^\\?\[End of original text", "drop")]},
    "3026": {"id": "en-dec-north-of-boston", "year": "1914", "start": r"^TO E\. M\. F\.",
             "rules": [(r"^TO E\. M\. F\.", "lead"), (r".", "chapter")]},
    "1321": {"id": "en-dec-the-waste-land", "year": "1922", "start": r"^“Nam Sibyllam",
             "rules": [(r"^NOTES ON", "notes"), (r".", "chapter")],
             "titles": {"NOTES ON “THE WASTE LAND”": "Notes on “The Waste Land”"}},
    "1459": {"id": "en-dec-prufrock-and-other-observations", "year": "1917", "start": r"^To Jean Verdenal",
             "rules": [(r"^To Jean Verdenal", "lead"), (r"^Contents$", "skip"), (r".", "chapter")]},
    "42704": {"id": "en-dec-salome", "year": "1907", "start": r"^THE PERSONS OF THE PLAY",
              "rules": [(r"^A NOTE ON", "skip"), (r".", "drop")],
              "prules": [(r"^SCENE\.—", "resume")]},
    "78131": {"id": "en-dec-peter-pan-or-the-boy-who-would-not-grow-up", "year": "1928",
              "start": r"^TO THE FIVE",
              "rules": [(r"^Transcriber", "stop"), (r"^TO THE FIVE", "chapter"), (r"^ACT " + ROMAN + "$", "drop"),
                        (r"^ACT " + ROMAN + " ", "chapter"), (r"^Scene \d", "chapter")],
              "titles": {"TO THE FIVE A DEDICATION": "To the Five: A Dedication", "ACT I THE NURSERY": "Act I: The Nursery",
                         "ACT II THE NEVER LAND": "Act II: The Never Land",
                         "ACT III THE MERMAIDS’ LAGOON": "Act III: The Mermaids’ Lagoon",
                         "ACT IV THE HOME UNDER THE GROUND": "Act IV: The Home Under the Ground",
                         "ACT V Scene 1": "Act V, Scene 1", "Scene 2": "Act V, Scene 2"}},
    "64597": {"id": "ro-dec-nuvele", "year": "1922", "start": r"^PĂCAT",
              "rules": [(r"^CUPRINSUL$", "stop"), (r"^" + ROMAN + "$", "sub"), (r".", "chapter")],
              "titles": {"PĂCAT…": "Păcat…", "IN VREME DE RĂSBOIU": "In vreme de răsboiu", "KIR IANÙLEA": "Kir Ianulea",
                         "LA HANUL LUI MÂNJOALĂ": "La hanul lui Mânjoală", "O FĂCLIE DE PAȘTE": "O făclie de Paște"}},
}


def lines_of(stanza):
    """The verse lines of one stanza: its line elements, or the text between <br>s."""
    kids = [c for c in stanza.children if isinstance(c, Tag) and c.name in ("span", "div", "p")]
    if kids:
        return [tidy_paragraph(inline(k)) for k in kids if clean(k.get_text())]
    return [line for line in tidy_paragraph(inline(stanza)).split("  \n") if line]


VERSE_BOX = {"stanza"}
VERSE_WHOLE = {"poem", "poetry", "verse-container"}


def blocks(node):
    """The page in reading order: ("h", level, text) and ("p", markdown) items."""
    for child in node.children:
        if not isinstance(child, Tag):
            continue
        name, classes = child.name, set(child.get("class", []))
        if classes & {"pagenum", "fig", "figcenter", "figleft", "figright", "caption", "footnote", "toc"} or name in ("img", "table", "script", "style"):
            continue
        if name in ("h1", "h2", "h3", "h4", "h5"):
            yield ("h", int(name[1]), clean(child.get_text(" ", strip=True)))
        elif name == "div" and classes & VERSE_BOX:
            lines = lines_of(child)
            if lines:
                yield ("p", "  \n".join(lines))
        elif name == "div" and classes & VERSE_WHOLE and not child.find("div", class_="stanza"):
            lines = lines_of(child)
            if lines:
                yield ("p", "  \n".join(lines))
        elif name == "p":
            text = tidy_paragraph(inline(child))
            if text:
                yield ("p", text)
        elif name == "pre":
            # A poem set as preformatted text: its title, in capitals, is its first line; stanzas
            # are separated by blank lines.
            text = child.get_text()
            lines = text.split("\n")
            while lines and not lines[0].strip():
                lines.pop(0)
            if lines and lines[0].strip() and lines[0].strip() == lines[0].strip().upper() and len(lines[0].strip()) < 70 \
                    and re.search(r"[A-Z]", lines[0]) and (len(lines) < 2 or not lines[1].strip()):
                yield ("h", 2, clean(lines.pop(0)))
            for stanza in re.split(r"\n\s*\n", "\n".join(lines)):
                rows = [escape_line(l) for l in stanza.splitlines() if l.strip()]
                if rows:
                    yield ("p", "  \n".join(rows))
        elif name == "hr":
            continue
        else:
            yield from blocks(child)


def escape_line(line):
    from mdtools import escape_text
    return escape_text(line.strip())


def build(number, html, record):
    spec = BOOKS[number]
    soup = BeautifulSoup(open(html, encoding="utf-8"), "lxml")
    for junk in soup.select("section.pg-boilerplate, div.pg-boilerplate, #pg-header, #pg-footer, span.pagenum"):
        junk.decompose()
    for letter in soup.select("img.firstletter"):  # a drop capital set as a picture: its letter
        letter.replace_with(letter.get("alt", ""))
    chapters, current, part, started, skipping, notes, lead = [], None, None, False, False, False, []
    titles = spec.get("titles", {})

    def new(title):
        nonlocal current, lead
        current = {"title": title, "blocks": list(lead)}
        lead = []
        chapters.append(current)

    for kind, *rest in blocks(soup.body):
        text = rest[1] if kind == "h" else rest[0]
        if not started:
            if not re.search(spec["start"], text):
                continue
            started = True
        if kind == "h":
            action = "sub" if notes else next((a for r, a in spec["rules"] if re.search(r, text)), "sub")
            if re.fullmatch(ROMAN, text) and action == "chapter":  # the numbered sections of one poem
                action = "sub"
            if action == "stop":
                break
            if action == "skip":
                skipping = True
                continue
            if action == "drop":
                continue
            skipping = False
            if action == "part":
                part, current = text, None
                continue
            if action == "lead":
                lead.append(f"*{text}*")
                current = None
                continue
            if action in ("chapter", "notes"):
                if part is not None and "part_title" in spec:
                    new(spec["part_title"](part, text))
                else:
                    new(titles.get(text) or chapter_title(text))
                notes = notes or action == "notes"
                continue
            if current is None:
                new(titles.get(text) or chapter_title(text))
            else:
                current["blocks"].append(f"**{text}**")
            continue
        action = next((a for r, a in spec.get("prules", []) if re.search(r, text)), None)
        if action == "stop":
            break
        if action == "drop":
            continue
        if action == "resume":
            skipping = False
        if skipping:
            continue
        if current is None:
            if not chapters:  # words before the first heading (an epigraph) open the first chapter
                lead.append(text)
                continue
            new(record["title"])
        current["blocks"].append(text)
    if lead:  # a book with no chapter headings at all (a one-act play)
        new(record["title"])
    out = []
    for c in chapters:
        body = "\n\n".join(c["blocks"]).strip()
        for wrong, right in spec.get("fix", []):
            body = body.replace(wrong, right)
        if not body:
            continue
        for title, piece in split_long(c["title"][:120], body, "part"):
            out.append({"title": title[:120], "body": piece})
    return out


def main(work_dir, numbers):
    folder = os.path.join(work_dir, "works", "decfirstlist")
    for number in numbers or BOOKS:
        spec = BOOKS[number]
        path = os.path.join(folder, spec["id"] + ".json")
        generic = os.path.join(work_dir, "works", "decfirstlist-generic", spec["id"] + ".json")
        os.makedirs(os.path.dirname(generic), exist_ok=True)
        if not os.path.exists(generic):
            shutil.copy(path, generic)
        record = json.load(open(generic, encoding="utf-8"))
        record["chapters"] = build(number, os.path.join(work_dir, "raw", "pghtml", number + ".html"), record)
        record["source_title"] = f"Source edition: {spec['year']}"
        json.dump(record, open(path, "w", encoding="utf-8"), ensure_ascii=False)
        words = sum(len(c["body"].split()) for c in record["chapters"])
        print(f"{number} {spec['id']}: {len(record['chapters'])} chapters, {words} words")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2:])
