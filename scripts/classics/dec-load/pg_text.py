"""Plain text to chapters, for the December classics that don't come from Wikisource (CLASSICS-BULK-DEC).

- book(): the plain-text catalogue. Its header, licence and footer go (no mention of the catalogue
  may stay), with the transcribers' and producers' lines, the contents list, illustrations
  markers and notes marked as a translator's, editor's or transcriber's. The rest is the book's
  text: chapters are cut at its own headings (CHAPTER, BOOK, ACT, roman numerals...), verse keeps
  its lines, _italic_ becomes *italic*. Several numbers that are volumes of one work are joined;
  several that are the same work twice (two editions) keep the first.
- other(): archive.org OCR, DBNL plain text, Gallica and Cervantes HTML: paragraphs only, page
  numbers and running heads dropped, words broken at a line end joined again.
- bible(): an eBible corpus file, one verse a line, lined up with vref.txt: a chapter per book.
Formatting is all that changes: check.py compares the words with the downloaded file.
"""
import collections
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "eu-download", "tools"))
from mdtools import block_start_escape, escape_text  # noqa: E402
from authors import Dropped  # noqa: E402

START = re.compile(r"^\*{3}\s*START OF (THE|THIS) PROJECT GUTENBERG.*$|^\*END\*THE SMALL PRINT.*$", re.M | re.I)
END = re.compile(r"^\*{3}\s*END OF (THE|THIS) PROJECT GUTENBERG.*$|^End of (the )?Project Gutenberg.*$|"
                 r"^End of (the |this )?(Project Gutenberg )?E-?text\b.*$|^\*{3}\s*x-header", re.M | re.I)
PRODUCER = re.compile(r"(?i)^(produced by|e-?text prepared by|transcribed (from|by)|this (e-?book|etext) was|"
                      r"html version by|proofread|updated editions|distributed proofread|online distributed|"
                      r"\[?transcriber['’]?s['’]? notes?|note:? (the )?project gutenberg|the project gutenberg|"
                      r"this file was produced|scanned (and|by)|digitized by|\[?editor'?s note:?\]?\s*this e)")
NOT_AUTHORS_NOTE = re.compile(r"(?i)transcriber|translator'?s note|\btr\.\]|\bed\.\]|editor'?s note|—ed\.|--ed\.|—tr\.|--tr\.|\[ed\.|\(ed\.\)|\bnote by the (editor|translator)")
SECTION_HEADING = re.compile(
    r"^(CHAPTER|Chapter|CHAP\.|Chap\.|BOOK|Book|PART|Part|CANTO|Canto|ACT|Act|STAVE|Stave|LETTER|Letter|"
    r"LECTURE|Lecture|SECTION|Section|ESSAY|Essay|SERMON|Sermon|ADVENTURE|Adventure|TALE|Tale|"
    r"CHAPITRE|Chapitre|LIVRE|Livre|KAPITEL|Kapitel|CAPÍTULO|Capítulo|CAPITOLO|Capitolo|HOOFDSTUK|Hoofdstuk|"
    r"ГЛАВА|Глава|KAPITTEL|KAPITEL|LUKU|PROLOGUE|Prologue|EPILOGUE|Epilogue)\b[\s.]*([IVXLCDM]+|\d+|[A-Z][A-Za-z-]+)?\b.{0,70}$")
ROMAN_HEADING = re.compile(r"^([IVXLCDM]{1,7}|\d{1,3})\.?\s*(\.|—|-|:)?\s*[A-Z\"'(]?.{0,70}$")
DROP_SECTION = re.compile(r"(?i)^(contents|table of contents|list of illustrations|illustrations|index|"
                          r"translator'?s (preface|introduction|note)|editor'?s (preface|introduction|note)|"
                          r"introduction by|publisher'?s note|transcriber['’]?s notes?|footnotes? to the translation|"
                          r"inhalt|table des matières|índice|indice|sommaire|contenido)\b")
LIST_SECTION = re.compile(r"(?i)^(contents|table of contents|list of illustrations|illustrations|inhalt|"
                          r"table des matières|sommaire|contenido)\b")  # not "índice": in Spanish it is also the index


def is_list(lines):
    """A contents or illustrations block: most of its lines end in a page number, or are short."""
    lines = [line for line in lines if line.strip()]
    if len(lines) < 3:
        return all(re.search(r"\S\s{2,}(\d+|[ivxlc]+)\s*$", line) for line in lines)
    return sum(1 for line in lines if re.search(r"(\s\d+|[ivxlc]+)\s*$", line.strip()) or len(line.strip()) < 45) > 0.6 * len(lines)


def is_running_text(lines):
    """A paragraph of the book's own prose: 200 signs or more, and not a list."""
    text = " ".join(lines)
    if re.search(r"(?i)\b(index|índice|indice|register)\b", text[:80]):  # the opening of an index, not the book
        return False
    digits = len(re.findall(r"\d+", text))
    return len(text) >= 200 and not is_list(lines) and digits * 40 < len(text)


def is_prose(lines):
    """A short paragraph of sentences: 80 signs or more, ends a sentence, not a list nor an index's opening."""
    text = " ".join(line.strip() for line in lines)
    if re.search(r"(?i)\b(index|índice|indice|register|contents|illustrations?)\b", text[:80]):
        return False
    return (len(text) >= 80 and re.search(r"[.!?][\"”’)]?$", text) is not None and not is_list(lines)
            and len(re.findall(r"\d+", text)) * 40 < len(text) and len(re.findall(r"[.!?]\s", text + " ")) >= 1)


YEAR = re.compile(r"\b(1[4-9]\d\d)\b")


def italics(text):
    """Escape the text for Markdown, keeping the catalogue's _italic_ marks as *italic*."""
    pieces = re.split(r"(?<![\w_])_([^_\n]{1,300}?)_(?![\w_])", text)
    out = []
    for position, piece in enumerate(pieces):
        out.append(f"*{escape_text(piece).strip()}*" if position % 2 else escape_text(piece))
    return "".join(out)


def strip_catalogue(text):
    """The book's own text between the catalogue's header and footer."""
    text = text.replace("﻿", "").replace("\r\n", "\n").replace("\r", "\n")
    start = START.search(text)
    if start:
        text = text[start.end():]
    end = END.search(text)
    if end:
        text = text[:end.start()]
    return text


def paragraphs(text):
    """Blank-line separated blocks, each a list of its lines (right-stripped)."""
    blocks = re.split(r"\n\s*\n", text)
    return [[line.rstrip() for line in block.split("\n") if line.strip()] for block in blocks if block.strip()]


def is_verse(lines):
    if len(lines) < 2:
        return False
    lengths = [len(line.strip()) for line in lines]
    return max(lengths) < 62 and sum(lengths) / len(lengths) < 48 or any(line.startswith(("  ", "\t")) for line in lines[1:])


def block_markdown(lines):
    """One block as Markdown: verse keeps its lines, prose is joined into one paragraph."""
    if is_verse(lines):
        return "  \n".join(italics(line.strip()) for line in lines)
    joined = " ".join(line.strip() for line in lines)
    joined = re.sub(r"(\w)- (\w)", r"\1-\2", joined)
    return block_start_escape(italics(joined), "#-+>")


CAPS_HEADINGS = [True]


def is_caps_line(lines):
    """A one-line block in capitals ("THE KNIGHTES TALE"): a heading in many catalogue books."""
    first = lines[0].strip()
    letters = [c for c in first if c.isalpha()]
    return (len(lines) == 1 and 3 <= len(first) <= 60 and len(letters) >= 3
            and all(c.isupper() for c in letters) and not first.endswith((",", ";")))


def heading_kind(lines):
    """'section' for a chapter heading, None otherwise."""
    first = lines[0].strip()
    if len(lines) > 3 and not re.match(r"^CHAPTER [IVXLCDM]+\.$", first):
        return None
    # A numbered chapter heading in capitals may carry a long summary ("CHAPTER XL. AFTER TWO YEARS TAKES SHIP
    # FOR CHINA. ..."; Legge's Fa-hien, 1 Jan 2027): it is still the chapter's heading.
    whole = " ".join(line.strip() for line in lines if line.strip())
    if len(lines) <= 6 and len(whole) <= 300 and re.match(r"^CHAPTER [IVXLCDM]+\.(\s|$)", first) and whole.upper() == whole \
            and re.search(r"[A-Z]{3}", whole[len(first):] or first):
        return "section"
    if len(first) > 80:
        return None
    if SECTION_HEADING.match(first):
        return "section"
    # "IV" or "IV." alone, or a heading in capitals; "I nod." (a one-line paragraph) is not one.
    if ROMAN_HEADING.match(first) and len(lines) <= 2 and (
            first.isupper() or re.fullmatch(r"([IVXLCDM]{1,7}|\d{1,3})\.?", first)):
        return "section"
    if CAPS_HEADINGS[0] and is_caps_line(lines):
        return "section"
    return None


TRANSCRIBER = re.compile(r"(?i)^\W*transcriber['’]?s['’]? (notes?|annotations)")
IMPRINT = re.compile(r"(?i)\b(edited by|clarendon press|university press|printer to the university|printed in\b|"
                     r"all rights reserved|first published|london:|new york:|oxford:)")
INDEX_HEAD = re.compile(r"(?i)^\W*(index|general index|index of names|register|índice alfabético)\W*$")


def notes_and_tail(blocks):
    """The transcriber's notes, a closing index and short imprint blocks (title page of the
    edition, printer's lines) go. A transcriber's note near the end takes the rest with it;
    near the start it runs to the first block that looks like a heading or long prose."""
    total = sum(len(" ".join(b)) for b in blocks) or 1
    out, done, skipping, bracketed = [], 0, False, False
    for lines in blocks:
        text = " ".join(lines).strip()
        size = len(text)
        if (TRANSCRIBER.match(text) or INDEX_HEAD.match(text)) and done > 0.85 * total:
            break
        if TRANSCRIBER.match(text):
            # A note closed in its own block ("[Transcriber's Note: ...]") ends there; an open
            # one runs on to the first heading or long prose.
            skipping = not text.rstrip().endswith("]")
            bracketed = text.lstrip().startswith("[")
            done += size
            continue
        if skipping:
            if bracketed and text.rstrip().endswith("]"):
                # The closing block of a bracketed note: the note ends here.
                skipping = False
                done += size
                continue
            if size > 400 or heading_kind(lines):
                skipping = False
            else:
                done += size
                continue
        done += size
        # Imprint lines sit on the title page or after the end: inside the work, a short paragraph
        # that says "printed in" or "New York:" is the author's.
        if size < 300 and IMPRINT.search(text) and not 0.05 * total < done < 0.95 * total:
            continue
        out.append(lines)
    return out


CATALOGUE = re.compile(r"(?i)project[\s-]+gutenberg|projekt[\s-]+gutenberg|gutenberg[\s-]+projekt|gutenberg(-tm|™|\.(org|net|ca|au)|"
                       r"\s+(e-?books?|e-?texts?|literary|license|edition|guidelines|volunteers?))|pglaf")


def lines_after_picture(lines):
    """The block's lines after a picture mark's matching closing bracket, kept line by line (verse
    keeps its lines). Nothing when nothing follows, or when the bracket never closes (a caption)."""
    depth = 0
    for n, line in enumerate(lines):
        for i, ch in enumerate(line):
            if ch == "[":
                depth += 1
            elif ch == "]":
                depth -= 1
                if depth == 0:
                    rest = [line[i + 1:].strip()] + lines[n + 1:]
                    rest = [x for x in rest if x.strip()]
                    if rest and re.match(r"(?i)^\[(illustration|picture|portrait)\b", rest[0].strip()):
                        return lines_after_picture(rest)
                    return rest
    return []


def clean_blocks(blocks):
    """Drop the catalogue's own lines, illustration markers and notes that aren't the author's."""
    out = []
    for lines in blocks:
        text = " ".join(lines).strip()
        if re.match(r"(?i)^\[(illustration|picture|portrait)\b", text):
            # The picture's own words end at its matching bracket. The book's text that follows in
            # the same block (a story's first paragraph after its picture) stays (source check,
            # 24 Dec 2026: 18 books had lost that text).
            lines = lines_after_picture(lines)
            if not lines:
                continue
            text = " ".join(lines).strip()
        if PRODUCER.match(text) or re.match(r"(?i)^illustration\s*([:.\]]|$)", text):
            continue
        if re.match(r"(?i)^\[(footnote|note)\b", text) and NOT_AUTHORS_NOTE.search(text):
            continue
        if CATALOGUE.search(text):  # the catalogue's own lines, never a sentence about Gutenberg the printer
            continue
        lines = [re.sub(r"\[(Illustration|Picture)[^\]]*\]", "", line) for line in lines]
        lines = [line for line in lines if line.strip()]
        if lines:
            out.append(lines)
    return out


def split_sections(blocks, fallback_title):
    """Cut the blocks into (title, body) chapters at the book's own headings."""
    chapters, title, current, front = [], None, [], True
    for position, lines in enumerate(blocks):
        if heading_kind(lines):
            if current and (title or not front or sum(len(" ".join(b)) for b in current) > 0):
                chapters.append((title, current))
            title = " ".join(line.strip() for line in lines)
            # A short subtitle line right after ("CHAPTER I" then "THE ARRIVAL") joins the title.
            current, front = [], False
            continue
        if current == [] and title and len(lines) == 1 and len(lines[0]) < 70 and lines[0].strip().isupper() \
                and not chapters_title_has_subtitle(title):
            title = f"{title}: {lines[0].strip().title()}"
            continue
        current.append(lines)
    if current:
        chapters.append((title, current))
    return chapters


def chapters_title_has_subtitle(title):
    return ":" in title



FRONT_IMPRINT = re.compile(r"(?i)\b(copyright|translated (into english )?by|edited (with|by)|printed (by|for|at)|"
                     r"publishers?\b|all rights reserved|introduction by|illustrated by|london:|new york:)")


def light_front(blocks):
    """The opening lines of a one-story text that are not the story: within the first ten blocks,
    an imprint line, a "By ..." byline and a short line in capitals (the title) go."""
    kept = []
    for number, lines in enumerate(blocks):
        text = " ".join(lines).strip()
        if number < 10 and len(text) < 300 and (
                FRONT_IMPRINT.search(text) or re.match(r"(?i)^_?by\s+[A-Z]", text) and len(text.split()) <= 8
                or (text.upper() == text and len(text.split()) <= 12 and re.search(r"[A-Z]", text))):
            continue
        kept.append(lines)
    return kept

def front_matter(blocks):
    """Of the opening before the first chapter, keep only prose paragraphs (an author's preface):
    title pages, imprints, dedications to printers and the contents list go."""
    kept = []
    for lines in blocks:
        text = " ".join(lines)
        # Once the prose has begun, every block is the author's: a story with no chapter
        # headings is all "opening", and its short lines (dialogue) must stay.
        if kept:
            kept.append(lines)
            continue
        if len(text) < 200 or re.search(r"(?i)\b(copyright|translated (into english )?by|edited (with|by)|"
                                         r"printed (by|for|at)|publishers?\b|all rights reserved|"
                                         r"introduction by|illustrated by|london:|new york:)", text):
            continue
        kept.append(lines)
    return kept


def edition_year(text):
    """The source edition's year, from its title page (the first year between 1450 and 1955)."""
    for match in YEAR.finditer(text[:6000]):
        if 1450 <= int(match.group()) <= 1955:
            return int(match.group())
    return None


EDITED = re.compile(r"(?i)\b(edited|with (an )?introductions?( and notes)? by|introduction and notes by|"
                    r"notes by|annotated by|with notes|critical (introduction|edition))\b")
EDITORS_SECTION = re.compile(r"(?i)^(introduction|preface|prefatory note|notes|glossary|appendix|bibliography|"
                             r"index|critical|editorial|textual notes|explanatory notes|chronolog)")


def one_book(text, title):
    blocks = notes_and_tail(clean_blocks(paragraphs(text)))
    # Lines in capitals count as headings only when there are a sensible number of them.
    total = sum(len(" ".join(b)) for b in blocks) or 1
    caps = sum(1 for b in blocks if is_caps_line(b))
    CAPS_HEADINGS[0] = 3 <= caps <= 400 and total / max(caps, 1) > 2500
    sections = split_sections(blocks, title)
    # An edition made by an editor ("edited by", "with introduction and notes by"): the
    # editor's introduction, notes, glossary and appendices go; the work stays.
    if EDITED.search(text[:4000]):
        sections = [(h, b) for h, b in sections if not EDITORS_SECTION.match(h or "")]
    chapters = []
    for number, (heading, body) in enumerate(sections):
        if heading is None:
            # A text with no headings at all is one story: only its title, byline and imprint
            # lines go (the reader drops a magazine teaser); every line of the story stays.
            body = light_front(body) if len(sections) == 1 else front_matter(body)
            heading = "Preface" if chapters or len(sections) > 1 else title
            if not body:
                continue
        if DROP_SECTION.match(heading or ""):
            # A list section (contents, illustrations) ends at its first paragraph of running text: what follows is
            # the book's, under the short line just before it when there is one ("Prologue.", which stood after a
            # picture mark; The Story of King Arthur, 1 Jan 2027).
            if LIST_SECTION.match(heading or ""):
                start = next((k for k, lines in enumerate(body) if is_running_text(lines)), None)
                if start is not None:
                    # a short paragraph of prose before it is the book's too: its first sentence, under 200 signs
                    # ("The author has long been of opinion ...", The Gorgon's Head, 1 Jan 2027)
                    while start and is_prose(body[start - 1]):
                        start -= 1
                    head = body[start - 1] if start and len(" ".join(body[start - 1])) < 60 and not is_list(body[start - 1]) else None
                    rest = body[start:]
                    chapters.append(((" ".join(head).strip() if head else "Preface")[:200],
                                     "\n\n".join(block_markdown(lines) for lines in rest)))
            continue
        chapters.append((heading[:200], "\n\n".join(block_markdown(lines) for lines in body)))
    # Advertisements and the publisher's list after "THE END" go.
    for position, (heading, body) in enumerate(chapters):
        if re.search(r"(?m)^\\?(THE END|FINIS)\.?$", body) and position < len(chapters) - 1:
            tail = sum(len(b) for _, b in chapters[position + 1:])
            if tail < 0.15 * sum(len(b) for _, b in chapters):
                chapters = chapters[:position + 1]
            break
    return [(t, b) for t, b in chapters if b.strip()]


def shingles(text):
    words = re.findall(r"\w+", text.lower())
    return {" ".join(words[i:i + 6]) for i in range(0, max(0, len(words) - 6), 7)}


def book(work_dir, numbers, language):
    """Chapters and the edition year for one work made of one or more catalogue numbers."""
    texts = []
    for number in numbers:
        path = os.path.join(work_dir, "raw", "pg", f"{number}.txt")
        if not os.path.exists(path):
            raise Dropped(f"catalogue text {number} not downloaded" if not os.path.exists(path[:-4] + ".missing")
                          else f"catalogue text {number} not on the mirrors")
        texts.append((number, strip_catalogue(open(path, encoding="utf-8", errors="replace").read())))
    # Two numbers that hold the same work (two editions) keep the first; volumes are joined.
    kept = [texts[0]]
    for number, text in texts[1:]:
        if len(shingles(text) & shingles(kept[0][1])) > 0.3 * max(1, len(shingles(text))):
            continue
        kept.append((number, text))
    year = edition_year(kept[0][1])
    chapters = []
    for volume, (number, text) in enumerate(kept, 1):
        part = one_book(text, "Text")
        chapters += part
    if not chapters:
        raise Dropped("no text came out of the catalogue file")
    return chapters, year


def ocr_text(text):
    """OCR or library text to paragraphs: page numbers and running heads dropped, broken words joined."""
    lines = [line.rstrip() for line in text.replace("\r", "").split("\n")]
    counts = collections.Counter(line.strip() for line in lines if 0 < len(line.strip()) < 60)
    running = {line for line, count in counts.items() if count >= 6 and not re.search(r"[.!?]$", line)}
    kept = [line for line in lines if not re.fullmatch(r"\s*[\divxlcIVXLC.\-—]{1,8}\s*", line) and line.strip() not in running]
    text = "\n".join(kept)
    text = re.sub(r"(\w)[-¬]\n\s*(\w)", r"\1\2", text)
    blocks = paragraphs(text)
    return [(" ".join(line.strip() for line in block)) for block in blocks]


SCAN_NOTICE = re.compile(r"(?i)(digiti[sz]ed by|internet archive|archive\.org|books\.google|google|"
                         r"https?://|www\.|funding from|library services|this is a digital copy|"
                         r"du kan søge|public domain book|usage guidelines|ebooksgratuits|groupe :|"
                         r"bibliothèque nationale|gallica|source gallica|bnf\b|dbnl|cervantesvirtual)")
CONTENTS_HEAD = re.compile(r"(?i)^\W*(contents|table of contents|table des matières|inhalt|inhaltsverzeichnis|"
                           r"índice|indice|sommaire|cuprins|indhold|innhold|innehåll)\W*$")
BACK_HEAD = re.compile(r"(?i)^\W*(index|general index|bibliography|bibliographie|bibliografía|bibliografia|"
                       r"register|literaturverzeichnis|table des matières|inhalt|cuprins|"
                       r"notes|anmerkungen|notas)\W*$")


def scan_front_and_back(paras):
    """A scan's library notices, its contents list and its closing index or bibliography go."""
    total = sum(len(p) for p in paras) or 1
    out, done, in_contents = [], 0, False
    for p in paras:
        size = len(p)
        early = done < 0.05 * total
        late = done > 0.85 * total
        done += size
        if late and BACK_HEAD.match(p):
            break
        if early and size < 1500 and SCAN_NOTICE.search(p):
            continue
        if early and CONTENTS_HEAD.match(p):
            in_contents = True
            continue
        if in_contents:
            if size > 300 or not re.search(r"(\d+|[ivxlc]+)\s*\.?$", p.strip(), re.I) and size > 120:
                in_contents = False
            else:
                continue
        out.append(p)
    return out


def other(work_dir, work_id, kind, language):
    """Chapters from archive.org, Gallica, DBNL or Cervantes downloads (one long text, cut by size)."""
    base = os.path.join(work_dir, "raw", "other", work_id)
    if os.path.exists(base + ".missing"):
        raise Dropped(open(base + ".missing").read().strip())
    if os.path.exists(base + ".html"):
        from bs4 import BeautifulSoup
        soup = BeautifulSoup(open(base + ".html", encoding="utf-8").read(), "lxml")
        for junk in soup.select("script, style, nav, header, footer, .note, .nota, sup, .footnote, #menu, .menu"):
            junk.decompose()
        root = soup.select_one("#texteBrut, .texteBrut, #obra, .obra, #contenido, main, body") or soup
        text = "\n\n".join(p.get_text(" ", strip=True) for p in root.find_all(["p", "h1", "h2", "h3", "div"])
                           if not p.find(["p", "div"]))
    elif os.path.exists(base + ".txt"):
        text = open(base + ".txt", encoding="utf-8", errors="replace").read()
    else:
        raise Dropped("not downloaded")
    paragraphs_ = [escape_text(p) for p in scan_front_and_back(ocr_text(text)) if p.strip()]
    if not paragraphs_:
        raise Dropped("no text in the download")
    return [("Text", "\n\n".join(block_start_escape(p, "#-+>") for p in paragraphs_))]


BOOKS = dict(line.split("\t") for line in """GEN	Genesis
EXO	Exodus
LEV	Leviticus
NUM	Numbers
DEU	Deuteronomy
JOS	Joshua
JDG	Judges
RUT	Ruth
1SA	1 Samuel
2SA	2 Samuel
1KI	1 Kings
2KI	2 Kings
1CH	1 Chronicles
2CH	2 Chronicles
EZR	Ezra
NEH	Nehemiah
EST	Esther
JOB	Job
PSA	Psalms
PRO	Proverbs
ECC	Ecclesiastes
SNG	Song of Songs
ISA	Isaiah
JER	Jeremiah
LAM	Lamentations
EZK	Ezekiel
DAN	Daniel
HOS	Hosea
JOL	Joel
AMO	Amos
OBA	Obadiah
JON	Jonah
MIC	Micah
NAM	Nahum
HAB	Habakkuk
ZEP	Zephaniah
HAG	Haggai
ZEC	Zechariah
MAL	Malachi
MAT	Matthew
MRK	Mark
LUK	Luke
JHN	John
ACT	Acts
ROM	Romans
1CO	1 Corinthians
2CO	2 Corinthians
GAL	Galatians
EPH	Ephesians
PHP	Philippians
COL	Colossians
1TH	1 Thessalonians
2TH	2 Thessalonians
1TI	1 Timothy
2TI	2 Timothy
TIT	Titus
PHM	Philemon
HEB	Hebrews
JAS	James
1PE	1 Peter
2PE	2 Peter
1JN	1 John
2JN	2 John
3JN	3 John
JUD	Jude
REV	Revelation
TOB	Tobit
JDT	Judith
ESG	Esther (Greek)
WIS	Wisdom
SIR	Sirach
BAR	Baruch
LJE	Letter of Jeremiah
S3Y	Song of the Three Young Men
SUS	Susanna
BEL	Bel and the Dragon
1MA	1 Maccabees
2MA	2 Maccabees
3MA	3 Maccabees
4MA	4 Maccabees
1ES	1 Esdras
2ES	2 Esdras
MAN	Prayer of Manasseh
PS2	Psalm 151
ODA	Odes
PSS	Psalms of Solomon
EZA	Ezra (Apocalypse)
5EZ	5 Ezra
6EZ	6 Ezra
DAG	Daniel (Greek)
PS3	Psalms 152-155
2BA	2 Baruch
LBA	Letter of Baruch
JUB	Jubilees
ENO	Enoch
1MQ	1 Meqabyan
2MQ	2 Meqabyan
3MQ	3 Meqabyan
REP	Reproof
4BA	4 Baruch
LAO	Laodiceans""".split("\n"))


# Serbian Latin texts read as Latin-1 instead of Windows-1250 (č shown as è); these letters
# never occur in Serbian, so the repair is exact (encoding only, no words change).
SERBIAN_REPAIR = str.maketrans({"è": "č", "È": "Č", "æ": "ć", "Æ": "Ć", "ð": "đ", "Ð": "Đ"})


def repair(text, work_id):
    return text.translate(SERBIAN_REPAIR) if work_id.startswith(("srp-", "sr-", "hbs-", "hrv-", "bos-")) else text


VPL_CODES = {"EZE": "EZK", "JOH": "JHN", "MAR": "MRK", "SOL": "SNG", "JAM": "JAS", "1JO": "1JN", "2JO": "2JN",
             "3JO": "3JN", "PHI": "PHP", "JOE": "JOL", "NAH": "NAM"}


TORAH_BOOKS = ("GEN", "EXO", "LEV", "NUM", "DEU")
TORAH_ONLY = {"en-dec-the-law-of-god-leeser-torah", "he-dec-torah-the-five-books-of-moses"}


def bible(work_dir, work_id):
    """An eBible corpus file: one chapter per book, verses numbered, in the corpus's order."""
    path = os.path.join(work_dir, "raw", "other", work_id + ".txt")
    vpl = os.path.join(work_dir, "raw", "other", work_id + ".vpl")
    if os.path.exists(vpl):
        # eBible's own verse-per-line file ("GEN 1:1 text"), kept in its own versification.
        references, verses = [], []
        for line in open(vpl, encoding="utf-8"):
            found = re.match(r"(\S+) (\d+:\d+) (.*)", line.rstrip("\n"))
            if found:
                references.append(VPL_CODES.get(found.group(1), found.group(1)) + " " + found.group(2))
                verses.append(found.group(3))
        verses = repair("\n".join(verses), work_id).split("\n")
    elif not os.path.exists(path):
        raise Dropped("not downloaded")
    else:
        verses = repair(open(path, encoding="utf-8").read(), work_id).split("\n")
        references = open(os.path.join(work_dir, "vref.txt"), encoding="utf-8").read().split("\n")
    books = collections.OrderedDict()
    for reference, verse in zip(references, verses):
        verse = verse.strip()
        if not verse or verse == "<range>" or not reference.strip():
            continue
        code, _, place = reference.partition(" ")
        chapter, _, number = place.partition(":")
        books.setdefault(code, collections.OrderedDict()).setdefault(chapter, []).append((number, verse))
    if work_id in TORAH_ONLY:
        # A Torah row is the first five books of the same corpus, word for word.
        books = collections.OrderedDict((code, books[code]) for code in TORAH_BOOKS if code in books)
    chapters = []
    for code, book_chapters in books.items():
        parts = []
        for chapter, lines in book_chapters.items():
            parts.append(f"### {chapter}\n\n" + "  \n".join(f"{number} {escape_text(verse)}" for number, verse in lines))
        chapters.append((BOOKS.get(code, code), "\n\n".join(parts)))
    if not chapters:
        raise Dropped("the corpus file is empty")
    return chapters
