"""Build the pack that gives the first 20 classics their source (Robert, 12 Dec 2026).

What it is for: Robert saw "Source to be added." under many classics and asked for every one to
get its source. The Load classics workflow's REPORT run (12 Dec 2026) found exactly 20: the demo
classics of 24 Oct 2026 (content/classics/texts/), published before Staff › Classics existed, so
they have no classic_works row and their credit sat inside the blurb instead.
- The 14 Romanian works came from exact Wikisource revisions, named in each file's source_note.
  Their text already matches those revisions, so they get only their details ("details_only"):
  the source link and title, kind and year. Their text is not touched.
- The 6 English works came from Project Gutenberg, a source we may not name (content/classics/
  texts/README.md, decided 23 Oct 2026), so they get the text of a source we can credit, word
  for word, through the loader's usual repair (only formatting changes; the text is the source's):
  Standard Ebooks (CC0) for A Christmas Carol, The Raven and The Fall of the House of Usher;
  English Wikisource (CC BY-SA 4.0) for The Yellow Wall Paper (1901), Goblin Market (1862) and
  The Rime of the Ancient Mariner (Sibylline Leaves, 1817, with Coleridge's own margin gloss).
Every work also gets its blurb back without the old credit line, since the page now shows the
source under it (ClassicCredit).
Who calls it: a person, by hand: python3 -I build_sources_pack.py <out.jsonl.gz>
What it reads: content/classics/texts/*.md and the saved sources in raw/ (downloaded 12 Dec 2026).
What it calls: eu-download/tools/convert_se.py and convert_ws.py (the converters every load uses).
"""
import glob
import gzip
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TOOLS = os.path.join(HERE, "..", "eu-download", "tools")
sys.path.insert(0, TOOLS)
from bs4 import BeautifulSoup  # noqa: E402
import convert_se  # noqa: E402
import convert_ws  # noqa: E402

TEXTS = os.path.join(HERE, "..", "..", "..", "content", "classics", "texts")
RAW = os.path.join(HERE, "raw")
# The words Wikisource asks us to show beside its link (content/classics/README.md).
WIKISOURCE_TITLE = {"ro": "Wikisource, CC BY-SA 4.0; formatare adaptată",
                    "en": "Wikisource, CC BY-SA 4.0; formatting adapted"}
SE_TITLE = "Standard Ebooks (CC0)"
# The demo files' kinds of work, as classic_kind names them.
KIND_BY_CATEGORY = {"poetry": "poem", "fiction": "short_story"}
FAIRY_TALES = {"Capra cu trei iezi", "Punguța cu doi bani", "Ursul păcălit de vulpe",
               "Fata babei și fata moșneagului", "Dănilă Prepeleac", "Neghiniță"}
NOVELLAS = {"A Christmas Carol"}


def read_demo(path):
    """One demo file: its front matter as a dict and the text after it."""
    text = open(path, encoding="utf-8").read()
    _, front, body = text.split("---\n", 2)
    fields = {}
    for line in front.splitlines():
        key, _, value = line.partition(":")
        fields[key.strip()] = value.strip()
    return fields, body


def base_work(fields):
    """The details every pack work carries, from a demo file's front matter.

    The title, author and death year must be exactly the live story's, so the loader finds it.
    """
    title = fields["title"]
    if title in FAIRY_TALES:
        kind = "fairy_tale"
    elif title in NOVELLAS:
        kind = "novel"
    else:
        kind = KIND_BY_CATEGORY[fields["category"]]
    return dict(id=fields["id"], title=title, author=fields["author"],
                author_died=int(fields["author_died"]), language=fields["language"], kind=kind,
                category=fields["category"], rating=fields["rating"],
                first_published=int(fields["first_published"]) if fields["first_published"] else None, blurb=fields["blurb"])


def romanian_work(fields):
    """A Romanian demo classic: its details and Wikisource revision, text left as it is."""
    url = re.search(r"https://\S+?oldid=\d+", fields["source_note"]).group(0)
    work = base_work(fields)
    work.update(source_title=WIKISOURCE_TITLE["ro"], source_url=url, details_only=True, chapters=[])
    return work


def se_chapters(file_name, pick):
    """Standard Ebooks chapters, the ones pick() keeps, as [{title, body, kind?}]."""
    xhtml = gzip.open(os.path.join(RAW, file_name), "rt", encoding="utf-8").read()
    kept = [chapter for chapter in convert_se.convert(xhtml) if pick(chapter)]
    return [dict(title=chapter["title"], body=chapter["body"]) for chapter in kept]


def wikisource_body(file_name):
    """The text of a saved Wikisource page view, from its biggest text block, as Markdown.

    Some pages hold the transcluded text in a second block that convert_ws's own lookup misses.
    Returns: (Markdown body, revision id).
    """
    html = gzip.open(os.path.join(RAW, file_name), "rt", encoding="utf-8").read()
    revision = re.search(r'"wgRevisionId":(\d+)', html).group(1)
    soup = BeautifulSoup(html, "html.parser")
    best = max(soup.select(".mw-parser-output"), key=lambda block: len(block.get_text()))
    if not best.get_text().strip():
        best = soup.select_one("#mw-content-text")
    # Coleridge's margin gloss: each note becomes its own italic line before its stanza.
    for note in best.select("span.wst-marginnote"):
        note.replace_with(BeautifulSoup(f"<span>⟦{note.get_text(' ', strip=True)}⟧</span>", "html.parser"))
    page = f'<html><body><div class="mw-parser-output">{best.decode_contents()}</div></body></html>'
    chapters = convert_ws.chapters_from_items(convert_ws.page_items(page), "text")
    return "\n\n".join(body for _, body in chapters), revision


def lift_glosses(body):
    """Move each ⟦gloss⟧ marker out of its verse line into an italic paragraph of its own."""
    blocks = []
    for block in body.split("\n\n"):
        notes = re.findall(r"⟦(.+?)⟧", block)
        for note in notes:
            blocks.append(f"*{note.strip()}*")
        blocks.append(re.sub(r"⟦.+?⟧", "", block))
    return "\n\n".join(block for block in blocks if block.strip())


def unshout(body, opening):
    """A drop-capital opening ("IT is") is typography: write it as a word ("It is")."""
    return body.replace(opening, opening[0] + opening[1:].lower(), 1)


def yellow_wall_paper():
    """The 1901 Small, Maynard edition, from its first sentence (the title page is the printer's)."""
    body, revision = wikisource_body("ws_the-yellow-wall-paper-1901.html.gz")
    body = unshout(body[body.index("IT is very seldom"):], "IT is")
    return [dict(title="The Yellow Wall Paper", body=body.strip())], revision


def goblin_market():
    """Goblin Market as printed in 1862, its printed heading left out (the chapter title says it)."""
    body, revision = wikisource_body("ws_goblin-market-1862.html.gz")
    body = body[body.index("Morning and evening"):]
    return [dict(title="Goblin Market", body=body.strip())], revision


def rime():
    """The Rime in Sibylline Leaves (1817): Burnet's motto and seven parts, with the gloss."""
    body, revision = wikisource_body("ws_rime-sibylline-leaves-1817.html.gz")
    motto = body[body.index("Facile credo"):body.index("p. 68.") + len("p. 68.")]
    poem = lift_glosses(body[body.index("⟦An ancient Mariner"):])
    poem = poem[:poem.index("*Errata*")] if "*Errata*" in poem else poem
    poem = unshout(poem, "IT is")
    pieces = re.split(r"\n\n(PART THE [A-Z]+\.)\n\n", poem)
    names = ["Part the First"] + ["Part the " + piece.rstrip(".").split()[-1].capitalize() for piece in pieces[1::2]]
    texts = [pieces[0]] + pieces[2::2]
    assert len(names) == 7, names
    texts[0] = motto + "\n\n* * *\n\n" + texts[0]
    return [dict(title=name, body=text.strip()) for name, text in zip(names, texts)], revision


def english_works(demo_by_title):
    """The six English classics, with their new source's text."""
    works = []
    wikisource = "https://en.wikisource.org/w/index.php?oldid="
    choices = [
        ("A Christmas Carol", lambda: (se_chapters("charles-dickens_a-christmas-carol.xhtml.gz",
                                                   lambda c: True), None),
         "https://standardebooks.org/ebooks/charles-dickens/a-christmas-carol"),
        ("The Raven", lambda: (se_chapters("edgar-allan-poe_poetry.xhtml.gz",
                                           lambda c: c["title"] == "The Raven"), None),
         "https://standardebooks.org/ebooks/edgar-allan-poe/poetry"),
        ("The Fall of the House of Usher",
         lambda: (se_chapters("edgar-allan-poe_short-fiction.xhtml.gz",
                              lambda c: c["title"] == "The Fall of the House of Usher"), None),
         "https://standardebooks.org/ebooks/edgar-allan-poe/short-fiction"),
        ("The Yellow Wallpaper", yellow_wall_paper, wikisource),
        ("Goblin Market", goblin_market, wikisource),
        ("The Rime of the Ancient Mariner", rime, wikisource),
    ]
    for title, build, url in choices:
        chapters, revision = build()
        work = base_work(demo_by_title[title])
        work.update(source_title=WIKISOURCE_TITLE["en"] if revision else SE_TITLE,
                    source_url=url + revision if revision else url, chapters=chapters)
        works.append(work)
    return works


def check(work):
    """Stop on anything the database would refuse."""
    assert work["source_title"] and work["source_url"].startswith("https://"), work["id"]
    assert work.get("details_only") or work["chapters"], work["id"]
    for chapter in work["chapters"]:
        assert chapter["body"].strip() and len(chapter["body"]) <= 100_000, (work["id"], chapter["title"])
        assert "⟦" not in chapter["body"] and "Gutenberg" not in chapter["body"], (work["id"], chapter["title"])
        assert not re.search(r"<\s*[a-z/!]", chapter["body"]), (work["id"], chapter["title"])


def main(out_path):
    demo = [read_demo(path) for path in sorted(glob.glob(os.path.join(TEXTS, "classic-*.md")))]
    demo_by_title = {fields["title"]: fields for fields, _ in demo}
    works = [romanian_work(fields) for fields, _ in demo if fields["language"] == "ro"]
    works += english_works(demo_by_title)
    for work in works:
        check(work)
        print(f"{work['id']}: {len(work['chapters'])} chapters, {work['source_url']}")
    with gzip.open(out_path, "wt", encoding="utf-8") as out:
        for work in works:
            out.write(json.dumps(work, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main(sys.argv[1])
