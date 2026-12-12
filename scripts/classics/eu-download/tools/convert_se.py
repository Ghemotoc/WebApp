"""Turn a Standard Ebooks single-page XHTML book into chapters in the app's Markdown subset.

What it is for: the word-for-word check of the live classics (CONTENT thread, 1 Dec 2026) found
that the first Standard Ebooks converter lost text nested one level down: Watson's diary in
*The Hound of the Baskervilles*, whole acts of plays, scenes kept in their own sections. This
converter walks every level of every section, so nothing inside a kept section is lost.
Who calls it: tools/rebuild_live.py, which rebuilds each live classic from the saved source in
out/live-sources/ and swaps it in only when the rebuilt text matches the source better.
What it calls: mdtools (inline Markdown, chapter splitting) and clean_packs.chapter_kind.

Rules it follows:
- Standard Ebooks' own pages are never text: title page, imprint, half-title, contents,
  colophon, copyright page, endnotes and lists of illustrations are skipped.
- Plays are tables in Standard Ebooks: a speaker cell and a speech cell become
  "**Speaker.** speech"; a row with no speaker is a stage direction, kept in italics.
- Verse keeps its line breaks; a quotation or letter becomes a "> " quote; a section inside a
  chapter (a diary, a scene, a poem) keeps its heading as "### heading".
- A picture is left out, but its caption is the author's text (Kipling's captions in
  *Just So Stories*), so the caption is kept as a paragraph.
"""
import re
import warnings

from bs4 import BeautifulSoup, NavigableString, Tag, XMLParsedAsHTMLWarning

from mdtools import inline, tidy_paragraph

warnings.filterwarnings("ignore", category=XMLParsedAsHTMLWarning)

# Standard Ebooks' own pages: never the author's text.
FURNITURE_TYPES = ("titlepage", "imprint", "halftitlepage", "copyright-page", "colophon",
                   "endnotes", "loi", "toc", "landmarks")
# Section types that hold chapters of their own, so they are split instead of joined.
CONTAINER_TYPES = ("part", "division", "volume", "book")
CHAPTER_TYPES = ("chapter", "part", "division", "volume", "se:short-story", "se:novella",
                 "prologue", "epilogue", "preface", "foreword", "introduction", "afterword",
                 "appendix", "dedication", "epigraph", "conclusion", "article")
# Standard Ebooks types that name a chapter kind directly (the app's chapters.kind values).
KIND_BY_TYPE = {"prologue": "prologue", "epilogue": "epilogue", "preface": "preface",
                "foreword": "foreword", "introduction": "introduction", "afterword": "afterword",
                "appendix": "appendix", "glossary": "glossary", "acknowledgements": "acknowledgements"}


# Titles for sections Standard Ebooks leaves untitled.
TITLE_BY_TYPE = {"dedication": "Dedication", "epigraph": "Epigraph", "preface": "Preface",
                 "foreword": "Foreword", "introduction": "Introduction", "prologue": "Prologue",
                 "epilogue": "Epilogue", "afterword": "Afterword"}


def types_of(node):
    """The words of a node's epub:type attribute, as a list."""
    return (node.get("epub:type") or "").split()


def is_section(node):
    """True for the elements Standard Ebooks uses for a section of the book."""
    return isinstance(node, Tag) and node.name in ("section", "article")


def node_heading_text(node):
    """Heading text of a header, hgroup or h1-h6 element.

    Standard Ebooks writes "X" and "Extract from the Diary…" as an hgroup of an ordinal and a
    title; they are joined "X: Extract from the Diary…", the form the live chapters use.
    """
    if node.name == "header":
        inner = first_tag(node)
        if inner is not None and inner.name == "hgroup":
            node = inner
    if node.name == "header":
        # A header without an hgroup: its headings make the title, its paragraphs stay text.
        parts = [tidy_paragraph(inline(part)) for part in node.find_all(re.compile("^h[1-6]$"))]
        parts = [part for part in parts if part]
        if parts:
            return ": ".join(parts)
    if node.name == "hgroup":
        parts = [tidy_paragraph(inline(part)) for part in node.find_all(re.compile("^(h[1-6]|p)$"))]
        parts = [part for part in parts if part]
        if parts:
            return ": ".join(parts)
    text = tidy_paragraph(inline(node))
    return text or None


def heading_of(section):
    """The section's own heading (its first element, when that is a heading), or None."""
    first = first_tag(section)
    if first is not None and is_heading_node(first):
        return node_heading_text(first)
    return None


def is_heading_node(node):
    """True for the header, hgroup or h1-h6 that opens a section (handled by heading_of)."""
    return node.name in ("header", "hgroup") or bool(re.match("^h[1-6]$", node.name or ""))


def speaker_line(persona, speech):
    """One line of a play: the speaker in bold with a full stop, then the speech."""
    persona = persona.strip()
    if persona and persona[-1] not in ".:!?":
        persona += "."
    return f"**{persona}** {speech}".strip() if persona else speech


def cell_text(cell):
    """A table cell's text: inline text, or its paragraphs joined by line breaks (verse)."""
    paragraphs = [p for p in cell.find_all("p")]
    if paragraphs:
        return "  \n".join(filter(None, (tidy_paragraph(inline(p)) for p in paragraphs)))
    return tidy_paragraph(inline(cell))


def table_blocks(table):
    """A play's dialogue table, or any other table, as paragraphs (one per row)."""
    blocks = []
    for row in table.find_all("tr"):
        cells = row.find_all(["td", "th"], recursive=False)
        if not cells:
            continue
        # Step 1: a play's row is a speaker cell (or an empty one) and the speech.
        if len(cells) == 2 and ("z3998:persona" in types_of(cells[0]) or not cell_text(cells[0])):
            text = speaker_line(cell_text(cells[0]), cell_text(cells[1]))
        else:
            # Step 2: any other table (a cast list, a data table, Falstaff's tavern bill) keeps its
            # cells in order. A comma separates them only where the cell doesn't already end in
            # punctuation, so "Item, A capon," and "2s. 2d." don't become "A capon,, 2s." (12 Dec 2026).
            text = ""
            for piece in filter(None, (cell_text(cell) for cell in cells)):
                if not text:
                    text = piece
                elif text[-1] in ",;:.!?":
                    text += " " + piece
                else:
                    text += ", " + piece
        if text:
            blocks.append(text)
    return blocks


def list_blocks(listing):
    """A list as Markdown list lines, one block."""
    ordered = listing.name == "ol"
    lines = []
    for number, item in enumerate(listing.find_all("li", recursive=False), 1):
        text = " ".join(filter(None, (tidy_paragraph(inline(p)) for p in item.find_all("p")))) or tidy_paragraph(inline(item))
        if text:
            lines.append(f"{number}. {text}" if ordered else f"- {text}")
    return ["\n".join(lines)] if lines else []


def quote(blocks):
    """Mark blocks as a quotation: every line starts "> "."""
    quoted = []
    for block in blocks:
        quoted.append("\n".join("> " + line if line.strip() else ">" for line in block.split("\n")))
    return quoted


def blocks_of(node, depth):
    """Every block of text inside a node, in order, at any depth.

    Inputs: an element and how deep it sits below the chapter (nested sections get ### headings).
    Returns: a list of Markdown blocks. Nothing with words in it is skipped except notes.
    """
    blocks = []
    for child in node.children:
        if isinstance(child, NavigableString):
            text = str(child).strip()
            if text and child.__class__.__name__ not in ("Comment", "Doctype"):
                blocks.append(tidy_paragraph(inline_string(text)))
            continue
        if not isinstance(child, Tag):
            continue
        name = child.name
        if name in ("nav", "aside", "script", "style", "img") or "noteref" in types_of(child):
            continue
        if is_section(child):
            # Step 1: a section inside a chapter keeps its heading and all its text.
            heading = heading_of(child)
            if heading:
                blocks.append(f"### {heading}")
            blocks.extend(blocks_of(child, depth + 1))
        elif is_heading_node(child):
            # Step 2: the heading that opens a section is its title (heading_of takes it); a
            # heading further down is kept as a ### heading.
            if not (is_section(node) and child is first_tag(node)):
                text = node_heading_text(child)
                if text:
                    blocks.append(f"### {text}")
            elif child.name == "header":
                # A byline or note under the title ("By David Garrick, Esq.") is text too.
                # A paragraph that is the section's own title (a stanza's "I" in a poem) is
                # already its ### heading, so it isn't written twice (12 Dec 2026).
                own_title = heading_of(node)
                for paragraph in child.find_all("p", recursive=False):
                    text = tidy_paragraph(inline(paragraph))
                    if text and text != own_title:
                        blocks.append(text)
                # An epigraph set in the header (Béranger above Poe's "The Fall of the House of
                # Usher") is the author's choice of text, so it stays as a quotation (12 Dec 2026:
                # the converter used to drop it).
                for epigraph in child.find_all("blockquote", recursive=False):
                    blocks.extend(quote(blocks_of(epigraph, depth)))
        elif name == "p":
            text = tidy_paragraph(inline(child))
            if text:
                blocks.append(text)
        elif name == "blockquote":
            blocks.extend(quote(blocks_of(child, depth)))
        elif name == "table":
            blocks.extend(table_blocks(child))
        elif name in ("ol", "ul"):
            blocks.extend(list_blocks(child))
        elif name == "hr":
            blocks.append("* * *")
        elif name == "figure":
            # Step 3: the picture goes, its caption (the author's words) stays.
            for caption in child.find_all("figcaption"):
                blocks.extend(blocks_of(caption, depth) or [tidy_paragraph(inline(caption))])
        else:
            # Step 4: any other wrapper (div, footer, header inside a letter) is opened up.
            inner = blocks_of(child, depth)
            if inner:
                blocks.extend(inner)
            else:
                text = tidy_paragraph(inline(child))
                if text:
                    blocks.append(text)
    return [block for block in blocks if block.strip()]


def inline_string(text):
    """Plain text outside any tag, escaped like inline() escapes text."""
    from mdtools import escape_text
    return escape_text(re.sub(r"\s+", " ", text))


def first_tag(node):
    """The node's first child element, or None."""
    return next((child for child in node.children if isinstance(child, Tag)), None)


def has_own_text(section):
    """How many characters of text the section holds outside its child sections."""
    total = 0
    for child in section.children:
        if isinstance(child, Tag) and (is_section(child) or is_heading_node(child)):
            continue
        total += len(child.get_text(" ", strip=True)) if isinstance(child, Tag) else len(str(child).strip())
    return total


def chapter_kind_of(section, title):
    """The app's chapter kind: from Standard Ebooks' type first, then from the title."""
    from clean_packs import chapter_kind
    for word in types_of(section):
        if word in KIND_BY_TYPE:
            return KIND_BY_TYPE[word]
    return chapter_kind(title or "")


def chapters_of(section, prefix, fallback):
    """Turn one section into chapters: split a part into its chapters, keep anything else whole.

    Inputs: the section, the title of the part it sits in (or None) and a title to use when the
    section has none. Returns: a list of (title, body, kind, epub types) tuples.
    """
    title = heading_of(section) or fallback
    children = [child for child in section.children if is_section(child)]
    splits = children and has_own_text(section) < 1500 and (
        any(word in CONTAINER_TYPES for word in types_of(section))
        or any(any(word in CHAPTER_TYPES for word in types_of(child)) for child in children)
        or is_run_of_titled_parts(children)
        or is_act_of_scenes(section, children))
    if splits:
        out = []
        # The part's own words (an epigraph, a note) go first, under the part's title.
        own = [b for b in blocks_of_without_sections(section)]
        if own:
            out.append((joined(prefix, title), "\n\n".join(own), chapter_kind_of(section, title), types_of(section)))
        for number, child in enumerate(children, 1):
            as_part = any(w in CONTAINER_TYPES for w in types_of(section)) or is_act_of_scenes(section, children)
            child_prefix = joined(prefix, title) if as_part else prefix
            out.extend(chapters_of(child, child_prefix, f"{title} {number}"))
        return out
    body = "\n\n".join(blocks_of(section, 0))
    return [(joined(prefix, title), body, chapter_kind_of(section, title), types_of(section))] if body else []


# Child sections that stay inside their chapter: a play's scenes, a poem, a diary, a letter.
INSIDE_TYPES = ("z3998:scene", "z3998:poem", "z3998:diary", "z3998:letter", "z3998:song",
                "z3998:subchapter", "z3998:diary-entry", "z3998:verse")


def is_act_of_scenes(section, children):
    """True for an act of a play made of two or more scenes: each scene becomes a chapter
    ("Act I, Scene II"), as the live plays were laid out."""
    scenes = [child for child in children if "z3998:scene" in types_of(child)]
    return "z3998:drama" in types_of(section) and len(scenes) >= 2


def is_run_of_titled_parts(children):
    """True when a section is only two or more titled pieces of prose (Plato's "Introduction"
    and "Text"), which read better as chapters of their own."""
    titled = [child for child in children if heading_of(child)]
    return len(titled) >= 2 and not any(any(word in INSIDE_TYPES for word in types_of(child)) for child in children)


def blocks_of_without_sections(section):
    """The blocks of a section's own text, leaving out its child sections."""
    copy = BeautifulSoup(str(section), "lxml").find(section.name)
    for child in list(copy.children):
        if is_section(child):
            child.decompose()
    return blocks_of(copy, 0)


def joined(prefix, title):
    """A chapter title inside a part: "Part One, Chapter I"."""
    return f"{prefix}, {title}" if prefix and title and not title.startswith(prefix) else (title or prefix or "")


def convert(xhtml):
    """Convert a whole Standard Ebooks book.

    Inputs: the single-page XHTML text. Returns: a list of dicts {title, body, kind, types,
    matter} in book order, where matter is "front", "body" or "back".
    """
    soup = BeautifulSoup(xhtml, "lxml")
    root = soup.find("main") or soup.body
    chapters = []
    for number, section in enumerate((child for child in root.children if is_section(child)), 1):
        words = types_of(section)
        if any(word in FURNITURE_TYPES for word in words):
            continue
        matter = "front" if "frontmatter" in words else "back" if "backmatter" in words else "body"
        # An untitled dedication or epigraph is named for what it is.
        fallback = next((TITLE_BY_TYPE[word] for word in words if word in TITLE_BY_TYPE), f"Section {number}")
        for title, body, kind, types in chapters_of(section, None, fallback):
            chapters.append({"title": title[:120], "body": body, "kind": kind, "types": types, "matter": matter})
    return chapters
