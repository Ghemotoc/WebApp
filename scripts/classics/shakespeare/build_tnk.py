"""Build The Two Noble Kinsmen from Wikisource's Oxford 1908 text (C. F. Tucker Brooke, died 1946).

What it is for: the one missing Shakespeare play Standard Ebooks doesn't have (Robert, 12 Dec 2026:
"all of Shakespeare"). Wikisource holds it as "Two Noble Kinsmen (Oxford 1908)", the 1634 quarto's
spelling, one page per scene. Every scene page keeps its text in a <poem> block, so the line
breaks, speaker lines and stage directions come straight from the page's own source.
Who calls it: a person, once: python3 -I scripts/classics/shakespeare/build_tnk.py <pages dir> <pack>
where <pages dir> holds 00.html (the contents page with the cast list), 01.html (Prologue),
02-25 (the scenes in order) and 26.html (Epilogue), saved or gzipped. It appends the work to <pack>.
What it calls: nothing outside the standard library and BeautifulSoup.

Formatting only (Robert's rule: the words are the source's): a speaker line ("THESEUS.") becomes
"**Theseus.**" before the speech, verse keeps its line breaks, a whole stage direction is one
italic paragraph, and the act and scene headings ("Actus Primus.", "Scaena 2.") become the chapter
titles, with the editor's place line under them in italics, as in the Standard Ebooks plays.
Left out: the 1634 title page (printer's page) and the printer's closing "FINIS".
"""
import gzip
import html
import json
import os
import re
import sys

from bs4 import BeautifulSoup

WIKI = "https://en.wikisource.org/w/index.php?title=Two_Noble_Kinsmen_(Oxford_1908)&oldid="
ROMAN = ["I", "II", "III", "IV", "V", "VI"]
SPEAKER = re.compile(r"[0-9A-Z][0-9A-Z .,'&\-]*\.?")


def read(path):
    """A saved page, gzipped or not."""
    opener = gzip.open if path.endswith(".gz") else open
    return opener(path, "rt", encoding="utf-8").read()


def page(pages_dir, number):
    """Page <number> of the saved set (00 is the contents page)."""
    for name in (f"{number:02d}.html.gz", f"{number:02d}.html"):
        if os.path.exists(os.path.join(pages_dir, name)):
            return read(os.path.join(pages_dir, name))
    raise FileNotFoundError(number)


def escape(text):
    """Escape what the Markdown subset would read as markup ([ ] * _ < >)."""
    return re.sub(r"([*_`\[\]<>\\])", r"\\\1", text)


def poem_source(page_html):
    """The text of a scene page's <poem> block, entities turned into characters, anchors removed."""
    soup = BeautifulSoup(page_html, "html.parser")
    for node in soup.select("[data-mw]"):
        data = json.loads(node["data-mw"])
        if data.get("name") == "poem":
            text = html.unescape(data["body"]["extsrc"])
            return re.sub(r"\{\{anchor\|[^}]*\}\}", "", text)
    raise ValueError("no poem block")


def revision(page_html):
    """The page's revision id, for the credit link."""
    return re.search(r'"wgRevisionId":(\d+)', page_html).group(1)


def speaker_name(line):
    """ "1. QUEEN." -> "1. Queen", "ALL KNIGHTS." -> "All Knights" (only the letter case changes)."""
    words = line.strip().rstrip(".").split(" ")
    return " ".join(word[:1] + word[1:].lower() for word in words)


def is_direction(block):
    return block.startswith("[")


def verse(lines):
    """Lines of verse as one paragraph with hard line breaks; an inline direction stays in italics."""
    out = []
    for line in lines:
        line = line.strip()
        text = escape(line)
        # "Ly fore Bride and Bridegroomes feete,  [Strew Flowers.]": the direction in italics.
        text = re.sub(r"(\\\[[^\]]*?\\\])", r"*\1*", text)
        out.append(text)
    return "  \n".join(out)


def direction(lines):
    """A stage direction over several wrapped lines: one italic paragraph."""
    return "*" + escape(" ".join(line.strip() for line in lines)) + "*"


def scene_blocks(text):
    """Turn a scene page's text into the chapter's Markdown paragraphs, act and scene lines removed."""
    blocks = [block.strip("\n").split("\n") for block in re.split(r"\n\s*\n", text.strip()) if block.strip()]
    out, speaker, setting = [], None, None
    for lines in blocks:
        first = lines[0].strip()
        if re.fullmatch(r"Actus \w+\.?", first) and len(lines) == 1:
            continue
        heading = re.match(r"\[?Scaena \d+\.\]?\s*(.*)", first)
        if heading and setting is None:
            # The place line is the editor's (in brackets in the Oxford text): italic, under the title.
            setting = " ".join([heading.group(1)] + [line.strip() for line in lines[1:]]).strip()
            if setting:
                out.append("*" + escape(setting) + "*")
            continue
        if first == "FINIS" and len(lines) == 1:
            continue
        if len(lines) == 1 and SPEAKER.fullmatch(first):
            speaker = speaker_name(first)
            continue
        if is_direction(first):
            # A direction right after a speaker line ("DAUGHTER." then "[Sings.]") opens the speech.
            out.append((f"**{speaker}.** " if speaker else "") + direction(lines))
            speaker = None
            continue
        body = verse(lines)
        if speaker:
            body = f"**{speaker}.** " + body
            speaker = None
        out.append(body)
    return out


def cast_chapter(contents_html):
    """The cast list from the contents page, one line per person, as written."""
    soup = BeautifulSoup(contents_html, "html.parser")
    text = soup.get_text("\n")
    start = text.index("(The Persons represented in the Play.")
    end = text.index("Gerrold, A Schoolmaster.)") + len("Gerrold, A Schoolmaster.)")
    lines = [line.strip() for line in text[start:end].split("\n") if line.strip()]
    return {"title": "Dramatis Personae", "kind": "chapter",
            "body": escape(lines[0]) + "\n\n" + "\n".join("- " + escape(line) for line in lines[1:])}


def prologue_chapter(prologue_html):
    """The Prologue: its page has the heading and direction as paragraphs and the verse as an indented
    list (one <dd> per line) rather than a <poem> block."""
    soup = BeautifulSoup(prologue_html, "html.parser")
    block = max(soup.select(".mw-parser-output"), key=lambda node: len(node.get_text()))
    lines = [node.get_text().strip() for node in block.find_all(["p", "dd"]) if node.get_text().strip()]
    assert lines[0] == "PROLOGVUE." and lines[1] == "[Florish.]", lines[:2]
    return {"title": "Prologue", "kind": "prologue", "body": direction([lines[1]]) + "\n\n" + verse(lines[2:])}


def build(pages_dir):
    """The whole work: cast, prologue, the 24 scenes and the epilogue."""
    chapters = [cast_chapter(page(pages_dir, 0)), prologue_chapter(page(pages_dir, 1))]
    act, scene = 0, 0
    revisions = []
    for number in range(2, 26):
        source = page(pages_dir, number)
        revisions.append(revision(source))
        text = poem_source(source)
        if re.match(r"\s*Actus", text):
            act, scene = act + 1, 0
        scene += 1
        chapters.append({"title": f"Act {ROMAN[act - 1]}, Scene {ROMAN[scene - 1]}", "kind": "chapter",
                         "body": "\n\n".join(scene_blocks(text))})
    epilogue = page(pages_dir, 26)
    chapters.append({"title": "Epilogue", "kind": "epilogue", "body": "\n\n".join(scene_blocks(poem_source(epilogue)))})
    contents = page(pages_dir, 0)
    return {
        "id": "en-the-two-noble-kinsmen", "title": "The Two Noble Kinsmen", "author": "William Shakespeare",
        "author_died": 1616, "language": "en", "kind": "play", "category": "plays", "rating": "13_plus",
        "first_published": 1634,
        "blurb": "Two cousins and best friends, prisoners in Athens, fall for the same woman. Written with John Fletcher.",
        "source_title": "Wikisource, CC BY-SA 4.0 (Oxford 1908, ed. C. F. Tucker Brooke); formatting adapted",
        "source_url": WIKI + revision(contents),
        "genres": ["plays"], "tags": ["friendship", "love", "honour", "ancient world", "17th century"],
        "chapters": chapters,
    }


def main(pages_dir, pack_path):
    work = build(pages_dir)
    lines = []
    if os.path.exists(pack_path):
        lines = [line for line in gzip.open(pack_path, "rt", encoding="utf-8") if json.loads(line)["id"] != work["id"]]
    lines.append(json.dumps(work, ensure_ascii=False) + "\n")
    with gzip.open(pack_path, "wt", encoding="utf-8") as out:
        out.writelines(lines)
    print(f"{work['title']}: {len(work['chapters'])} chapters, {sum(len(c['body'].split()) for c in work['chapters'])} words")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
