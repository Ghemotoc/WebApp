"""Build the pack for Anthony Trollope's An Autobiography (1883), for the Non-fiction shelf.

What it is for: Robert, 16 Dec 2026, agreed to add the book so the writing guide "Keeping a
writing habit" can link to it. Trollope died in 1882 and the book came out in 1883, so it meets
the library rule (author died by 1955, published before 1931).
Source: the plain-text transcription of the first edition (William Blackwood and Sons, 1883).
Wikisource and Standard Ebooks do not have the book. The text comes from a site we may not name
(content/classics/README.md: strip its header, licence and every mention of it; credit the source
edition only), so the credit names the 1883 edition.
What is kept: Trollope's own words, his own footnotes (his son's preface says "the few footnotes
are my father's own additions or corrections") and his own table of earnings. What is left out:
the son's preface (an editor's text: classics keep only the author's own notes) and the contents
list and chapter headings, which the chapter titles repeat.
Only formatting changes: "--" becomes a dash, _italic_ becomes *italic*, quoted letters and verse
become "> " quotes, and the brace marks drawn in the earnings table are left out.
Who calls it: a person, by hand:
    python3 -I build_trollope_autobiography.py <saved plain text> <out.jsonl.gz>
What it calls: eu-download/tools/mdtools.py (escape_text, the escaping every pack uses).
"""
import gzip
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "eu-download", "tools"))
from mdtools import escape_text  # noqa: E402

# The chapter titles, from the book's own contents list (book titles were in italics there).
CHAPTER_TITLES = [
    "I: My Education, 1815–1834",
    "II: My Mother",
    "III: The General Post Office, 1834–1841",
    "IV: Ireland—My First Two Novels, 1841–1848",
    "V: My First Success, 1849–1855",
    "VI: Barchester Towers and The Three Clerks, 1855–1858",
    "VII: Doctor Thorne—The Bertrams—The West Indies and the Spanish Main",
    "VIII: The Cornhill Magazine and Framley Parsonage",
    "IX: Castle Richmond—Brown, Jones, and Robinson—North America—Orley Farm",
    "X: The Small House at Allington—Can You Forgive Her?—Rachel Ray—and the Fortnightly Review",
    "XI: The Claverings—The Pall Mall Gazette—Nina Balatka—and Linda Tressel",
    "XII: On Novels and the Art of Writing Them",
    "XIII: On English Novelists of the Present Day",
    "XIV: On Criticism",
    "XV: The Last Chronicle of Barset—Leaving the Post Office—St. Paul's Magazine",
    "XVI: Beverley",
    "XVII: The American Postal Treaty—The Question of Copyright with America—Four More Novels",
    "XVIII: The Vicar of Bullhampton—Sir Harry Hotspur—An Editor's Tales—Cæsar",
    "XIX: Ralph the Heir—The Eustace Diamonds—Lady Anna—Australia",
    "XX: The Way We Live Now and The Prime Minister—Conclusion",
]

WORK = dict(
    id="en-an-autobiography-anthony-trollope", title="An Autobiography", author="Anthony Trollope",
    author_died=1882, language="en", kind="essay", category="nonfiction_essays", rating="13_plus",
    first_published=1883,
    blurb=("Trollope tells how a lonely, unhappy schoolboy became a Post Office clerk and one of the "
           "busiest novelists of his age, writing a set number of words every morning before work."),
    source_title="Source edition: William Blackwood and Sons, 1883",
    # A scan of the 1883 first edition (volume 1 of 2), which the text transcribes.
    source_url="https://archive.org/details/autobiography01trolrich",
)


def body_lines(text):
    """The lines from CHAPTER I to the end marker: the son's preface and the site's pages go."""
    lines = text.replace("\r\n", "\n").split("\n")
    start = next(n for n, line in enumerate(lines) if line.strip() == "CHAPTER I.")
    end = next(n for n, line in enumerate(lines) if line.startswith("*** END OF"))
    return lines[start:end]


def split_chapters(lines):
    """Cut at each "CHAPTER N." line and drop the heading lines under it (the title repeats them)."""
    chapters, current = [], None
    for line in lines:
        if re.fullmatch(r"CHAPTER [IVXL]+\.", line.strip()):
            current = {"lines": [], "in_heading": True}
            chapters.append(current)
            continue
        # Step 1: the heading is the capital-letter lines before the first paragraph.
        if current["in_heading"]:
            if not line.strip() or (line.strip().upper() == line.strip()):
                continue
            current["in_heading"] = False
        current["lines"].append(line)
    return [chapter["lines"] for chapter in chapters]


def inline(text):
    """Plain words to Markdown: escape, then _italic_ to *italic* and "--" to a dash."""
    text = re.sub(r"\s+", " ", text).strip()
    pieces = re.split(r"(_[^_]+_)", text)
    out = []
    for piece in pieces:
        if piece.startswith("_") and piece.endswith("_") and len(piece) > 2:
            out.append("*" + escape_text(piece[1:-1]).replace("--", "—") + "*")
        else:
            out.append(escape_text(piece).replace("--", "—"))
    return "".join(out)


def join_group(group):
    """Rows one brace joins: the books and years first, then the one sum they share."""
    heads, sums = [], []
    for row in group:
        found = re.match(r"(.*?\b(?:1[89]\d\d|l870))\s+(.+)$", row)
        heads.append(found.group(1) if found else row)
        if found:
            sums.append(found.group(2))
    return "; ".join(heads) + (" " + " ".join(sums) if sums else "")


def earnings_table(block):
    """Trollope's list of books and sums (chapter XX) as lines with hard line breaks."""
    rows, group = [], []
    for line in block:
        text = line.strip()
        if re.fullmatch(r"[- ]+", text) or text.startswith("Date of"):
            continue
        if text.startswith("Names of Works."):
            rows.append("Names of Works. Date of Publication. Total Sums Received.")
            continue
        # A brace drawn at the right of a row ("\\ /", "/ \\", "\\", "}", "/") joins it to its group.
        brace = re.search(r"\s([\\/}](\s+[\\/])?)(\s|$)", text)
        cleaned = re.sub(r"\s{2,}", " ", re.sub(r"(?<=\s)[\\/}](?=\s|$)", "", text)).strip()
        if brace or group:
            group.append(cleaned)
            if brace and brace.group(1).strip() in ("/ \\", "/"):
                rows.append(join_group(group))
                group = []
            continue
        rows.append(cleaned)
    assert not group, group
    return "  \n".join(inline(row) for row in rows)


def indented_block(block):
    """An indented block: a footnote, the earnings table, verse or a quoted letter."""
    joined = " ".join(line.strip() for line in block)
    # Step 1: Trollope's own footnote stays where the book printed it, as "[N] words".
    # The site's marker is misspelt twice ("Footnpte 8", "Footneote 13"); its spelling is not Trollope's.
    footnote = re.fullmatch(r"\[Footn\w*e (\d+): (.*)\]", joined)
    if footnote:
        return f"\\[{footnote.group(1)}\\] {inline(footnote.group(2))}"
    # Step 2: the earnings table keeps one row a line. Its two-line header becomes one line, its
    # ruled lines go, and the rows a drawn brace joins (one sum for two or three books) share a
    # line, joined by "; ", so the sum still reads as theirs.
    if sum(1 for line in block if re.search(r"\S {3,}\S", line.strip())) >= 2:
        return earnings_table(block)
    # Step 3: verse has lines indented deeper than the first; it keeps its line breaks.
    if any(len(line) - len(line.lstrip()) > 3 for line in block[1:]):
        return "\n".join("> " + inline(line) for line in block)
    # Step 4: a letter or a quoted passage becomes one quoted paragraph.
    return "> " + inline(joined)


def chapter_body(lines):
    """One chapter's lines to Markdown paragraphs."""
    blocks, current = [], []
    for line in lines + [""]:
        if line.strip():
            current.append(line.rstrip())
        elif current:
            blocks.append(current)
            current = []
    paragraphs = []
    for block in blocks:
        indented = [line.startswith("   ") for line in block]
        if all(indented):
            paragraphs.append(indented_block(block))
        elif not any(indented):
            paragraphs.append(inline(" ".join(block)))
        else:
            raise SystemExit(f"mixed block: {block[:3]}")
    return "\n\n".join(paragraphs)


def main(source_path, out_path):
    """Read the saved text, build the work and write the one-line pack."""
    chapters = split_chapters(body_lines(open(source_path, encoding="utf-8").read()))
    assert len(chapters) == len(CHAPTER_TITLES), len(chapters)
    work = dict(WORK, chapters=[{"title": title, "body": chapter_body(lines)}
                                for title, lines in zip(CHAPTER_TITLES, chapters)])
    for chapter in work["chapters"]:
        assert "Gutenberg" not in chapter["body"] and chapter["body"], chapter["title"]
    with gzip.open(out_path, "wt", encoding="utf-8") as out:
        out.write(json.dumps(work, ensure_ascii=False) + "\n")
    print(f"{work['id']}: {len(work['chapters'])} chapters, "
          f"{sum(len(c['body']) for c in work['chapters'])} characters")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
