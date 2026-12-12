"""Turn the saved zeno.org pages of the German Shakespeare plays into play chapters.

What it is for: the German editions of Shakespeare's plays (Robert, 12 Dec 2026: all of
Shakespeare, then the translations; 16:18 UTC card: take the Schlegel-Tieck translation from
zeno.org). zeno.org prints the Aufbau 1975 four-volume edition of the Schlegel-Tieck translation:
August Wilhelm Schlegel (died 1845), Dorothea Tieck (1841), Wolf Graf Baudissin (1878) and, for
Pericles, Ludwig Tieck (1853); The Two Noble Kinsmen comes from F. A. Gelbcke's 1890 translation
(Gelbcke died 1892). Every translator died long before 1955, so the text is free everywhere.
The words are never changed: only the page furniture goes (zeno's page numbers in square
brackets, navigation, the play's title block) and the layout becomes the play format.
Who calls it: build_zeno_de_pack.py, through convert_play(); a person can run it on one play's
folder to print the chapters:  python3 -I scripts/classics/shakespeare/build_zeno_de.py <pages dir> "<play folder name>"
What it calls: only the standard library (html.parser).

The play format (classic-play-poem format, LAYOUTS): a speech is "**Name.** words", a speaker
with a direction is "**Name** *direction*", verse lines end in two spaces and a line break, and a
stage direction is a whole paragraph in italics. The cast list ("Personen") is the first chapter,
one "- Name, description" line each, like the English, French and Romanian plays.
"""
import collections
import html
import os
import re
import sys
import urllib.parse
from html.parser import HTMLParser

# Words that stay lower case inside a speaker's name ("PRINZ VON WALES" -> "Prinz von Wales").
SMALL_WORDS = {"von", "van", "der", "des", "den", "dem", "die", "das", "und", "zu", "zum", "aus", "de", "la", "le", "di", "da", "del", "of", "auf", "im", "in", "an", "am"}
# Headings that name an act, a scene, or a part of the play outside the acts.
ACT_HEADING = re.compile(r"^(Erster|Zweiter|Dritter|Vierter|Fünfter) (Aufzug|Akt|Act)$")
SCENE_HEADING = re.compile(r"^[A-ZÄÖÜ][a-zäöüß]+ (Szene|Scene)$")
CAST_HEADINGS = {"Personen", "Personen des Stückes", "Personen der Handlung"}
FRAME_HEADINGS = {"Prolog": "prologue", "Prologus": "prologue", "Einleitung": "prologue", "Epilog": "epilogue"}


class PlayError(Exception):
    """A page doesn't look like one of the play's own pages (zeno served something else)."""


def escape(text):
    """Escape what the Markdown subset would read as markup ([ ] * _ < > ` and backslash)."""
    return re.sub(r"([*_`\[\]<>\\])", r"\\\1", text)


def squash(text):
    """One line: runs of spaces and line breaks become one space."""
    return re.sub(r"\s+", " ", text).strip()


class BlockReader(HTMLParser):
    """Reads one page's main text into blocks: ("heading", text), ("p", class, inline parts) or ("br",).

    Inline parts are (text, is_italic) pairs, so italics survive as *...*. zeno's page numbers
    (links with class zenoTXKonk, "[265]") and the navigation box are left out.
    """

    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.blocks = []
        self.inside_main = False
        self.depth_in_main = 0
        self.skip_depth = 0
        self.current = None  # the open block: [kind, class, parts]
        self.italic = 0
        self.raised = False  # inside <sup> or <sub>: "1/2" keeps its slash in the text

    def handle_starttag(self, tag, attrs):
        attributes = dict(attrs)
        css_class = attributes.get("class", "") or ""
        if not self.inside_main:
            if tag == "div" and css_class == "zenoCOMain":
                self.inside_main = True
                self.depth_in_main = 1
            return
        if tag == "div":
            self.depth_in_main += 1
            if "zenoTRNavBottom" in css_class:
                self.skip_depth = self.depth_in_main
            return
        if self.skip_depth:
            return
        if tag == "a" and "zenoTXKonk" in css_class:
            # A page number of the printed book: skip the link and its "[265]".
            self.skip_depth = -1
            return
        if tag in ("h2", "h3", "h4", "h5", "h6"):
            self.open_block("heading", tag)
        elif tag == "p":
            self.open_block("p", css_class)
        elif tag == "br":
            self.close_block()
            self.blocks.append(("br",))
        elif tag == "i":
            self.italic += 1

    def handle_endtag(self, tag):
        if not self.inside_main:
            return
        if self.skip_depth == -1:
            if tag == "a":
                self.skip_depth = 0
            return
        if tag == "div":
            if self.skip_depth == self.depth_in_main:
                self.skip_depth = 0
            self.depth_in_main -= 1
            if self.depth_in_main == 0:
                self.close_block()
                self.inside_main = False
            return
        if self.skip_depth:
            return
        if tag in ("h2", "h3", "h4", "h5", "h6", "p"):
            self.close_block()
        elif tag == "i":
            self.italic = max(0, self.italic - 1)

    def handle_data(self, data):
        if not self.inside_main or self.skip_depth:
            return
        if self.current is None:
            if not data.strip():
                return
            # Text straight inside the main box (rare): read it as its own paragraph.
            self.open_block("p", "")
        self.current[2].append((data, self.italic > 0))

    def open_block(self, kind, css_class):
        self.close_block()
        self.current = [kind, css_class, []]

    def close_block(self):
        if self.current is None:
            return
        kind, css_class, parts = self.current
        self.current = None
        if not squash("".join(text for text, _ in parts)):
            return
        if kind == "heading":
            self.blocks.append(("heading", css_class, squash("".join(text for text, _ in parts))))
        else:
            self.blocks.append(("p", css_class, parts))


def read_page(path):
    """The page's blocks and its title line; zeno saves pages as Latin-1 (Windows-1252)."""
    page = open(path, encoding="cp1252").read()
    title = re.search(r"<title>([^<]*)</title>", page)
    reader = BlockReader()
    reader.feed(page)
    reader.close_block()
    return reader.blocks, html.unescape(title.group(1)) if title else ""


def inline_markdown(parts):
    """Inline parts as Markdown: italic runs become *...*, everything else is escaped text."""
    pieces, run, run_italic = [], [], None
    for text, italic in parts + [("", None)]:
        if italic != run_italic and run:
            pieces.append(("".join(run), run_italic))
            run = []
        run_italic = italic
        run.append(text)
    out = ""
    for text, italic in pieces:
        if italic and text.strip():
            # Keep the spaces outside the stars, or the Markdown would not read them as italics.
            lead = text[: len(text) - len(text.lstrip())]
            tail = text[len(text.rstrip()) :]
            out += lead + "*" + escape(squash(text)) + "*" + tail
        else:
            out += escape(text)
    return squash(out)


def plain(parts):
    """The words of a block with no markup."""
    return squash("".join(text for text, _ in parts))


# A speaker's name is printed in capitals: "HAMLET.", "ERSTER BÜRGER.", "[MARCUS.]",
# "HORATIO, MARCELLUS.", "KÖNIG LUDWIG <i>aufstehend.</i>".
SPEAKER = re.compile(r"^(\[?[A-ZÄÖÜÇÉ][A-ZÄÖÜÇÉß0-9'\-]*(?:[ ,]+(?:UND |&)?\[?[A-ZÄÖÜÇÉ0-9][A-ZÄÖÜÇÉß0-9'\-]*\]?)*\]?)(\.\]?|\]\.)?(?=\s|$)")


def split_speaker(parts):
    """(name, direction parts, speech parts) for a speaker line, or None for an ordinary line.

    The name is the run of capitals at the start; a full stop right after it belongs to the name.
    What follows in italics straight after the name is a direction; the rest is the speech.
    """
    text = "".join(t for t, _ in parts)
    stripped = text.lstrip()
    match = SPEAKER.match(stripped)
    if not match:
        return None
    name = match.group(1)
    if len(re.sub(r"[^A-ZÄÖÜÇÉ]", "", name)) < 2 or name.upper() != name:
        return None
    # The italics of the first part can't be in the name: a name is never printed in italics.
    if parts and parts[0][1] and parts[0][0].strip():
        return None
    consumed = len(text) - len(stripped) + match.end()
    rest, used = [], 0
    for chunk, italic in parts:
        if used + len(chunk) <= consumed:
            used += len(chunk)
            continue
        cut = max(0, consumed - used)
        rest.append((chunk[cut:], italic))
        used += len(chunk)
    full_stop = match.group(2) or ""
    direction = []
    while rest and (rest[0][1] or not rest[0][0].strip()) and not (direction and not rest[0][1] and rest[0][0].strip()):
        if rest[0][1]:
            direction.append(rest.pop(0))
        elif direction:
            break
        else:
            direction.append(rest.pop(0))
    if not any(t.strip() for t, i in direction if i):
        rest = direction + rest
        direction = []
    return name + full_stop, direction, rest


class NameCase:
    """Speaker names are printed in capitals; the play's running text shows how each word is
    spelt normally ("HAMLET" -> "Hamlet", "DER ALTE SCHÄFER" -> "Der alte Schäfer").

    Only words inside a sentence count: verse lines start with a capital, so the first word of a
    line or a sentence says nothing about how the word is spelt."""

    def __init__(self, running_lines):
        self.forms = collections.defaultdict(collections.Counter)
        for line in running_lines:
            words = re.findall(r"[^\s]+", line)
            for position, token in enumerate(words):
                word = token.strip("»«\"'()[],;:.!?–-")
                if not word or position == 0 or re.search(r"[.!?:»«–]$", words[position - 1]):
                    continue
                if word.isupper():
                    continue
                self.forms[word.lower()][word] += 1

    def word(self, word, first, last=True):
        letters = re.sub(r"[^\wäöüÄÖÜß]", "", word)
        if not letters or not letters.isupper():
            return word
        lower = word.lower()
        if first:
            return re.sub(r"(^|[\-'\[(])([a-zäöüßé])", lambda m: m.group(1) + m.group(2).upper(), lower)
        if lower in SMALL_WORDS:
            return lower
        known = self.forms.get(lower.strip("[]().,'"))
        if known:
            capitalised = [form for form in known if form[:1].isupper()]
            lower_case = [form for form in known if form[:1].islower()]
            # A word before another word of the name describes it ("Der alte Schäfer", "Varros
            # erster Diener"): it is lower case whenever the text ever writes it so. The last word
            # is the noun or the name: it keeps its capital whenever the text ever writes one.
            if not last and lower_case:
                best = max(lower_case, key=known.get)
            elif last and capitalised:
                best = max(capitalised, key=known.get)
            else:
                best = known.most_common(1)[0][0]
            return lower.replace(best.lower(), best)
        # A word the text never shows inside a sentence: most are names, so it takes a capital.
        # "D'ARMAGNAC", "SAINT-ALBANS": capitals after an apostrophe or hyphen stay.
        return re.sub(r"(^|[\-'\[(])([a-zäöüßé])", lambda m: m.group(1) + m.group(2).upper(), lower)

    def __call__(self, name):
        words = name.split(" ")
        cased = []
        for index, word in enumerate(words):
            # "Erster und Zweiter Lord": the word before "und" or a comma ends its own name part.
            last = index == len(words) - 1 or words[index + 1].lower() in ("und", "&") or word.endswith(",")
            cased.append(self.word(word, index == 0, last))
        return " ".join(cased)


class ChapterBuilder:
    """Collects the blocks of one play into chapters of Markdown paragraphs."""

    def __init__(self, name_case):
        self.name_case = name_case
        self.chapters = []
        self.blocks = None
        self.speech = None  # the paragraph being filled with verse lines
        self.act = None
        self.act_waiting = False
        self.label_only = False
        self.speakers = set()

    def start(self, title, kind="chapter"):
        self.close_speech()
        self.blocks = []
        self.chapters.append({"title": title, "kind": kind, "blocks": self.blocks})
        self.act_waiting = False

    def close_speech(self):
        if self.speech is not None and self.blocks is not None:
            self.blocks.append(self.speech)
        self.speech = None
        self.label_only = False

    def line(self, text):
        """One verse line of the current speech, or a new paragraph after a direction or a gap."""
        if self.act_waiting:
            self.start(self.act)
        if self.speech is None:
            self.speech = text
        elif self.label_only:
            # The speaker's name stands on its own line in the book; the first verse line follows it.
            self.speech += " " + text
        else:
            self.speech += "  \n" + text
        self.label_only = False

    def paragraph(self, text):
        if self.act_waiting:
            self.start(self.act)
        self.close_speech()
        self.blocks.append(text)

    def speaker(self, name, direction, rest):
        if self.act_waiting:
            self.start(self.act)
        self.close_speech()
        cased = escape(self.name_case(name))
        if direction:
            label = f"**{cased}** " + inline_markdown(direction)
        else:
            label = f"**{cased}**"
        speech = inline_markdown(rest)
        self.speech = label + (" " + speech if speech else "")
        self.label_only = not speech


def play_pages(pages_dir, folder):
    """The play's pages in reading order: its own page, then each part as the navigation lists it."""
    prefix = "Literatur__M__Shakespeare,+William__" + folder
    index_path = os.path.join(pages_dir, prefix + ".html")
    index_html = open(index_path, encoding="cp1252").read()
    nav = re.search(r'<div class="zenoTRNavBottom">(.*?)</div>', index_html, re.S)
    ordered = [index_path]
    for href in re.findall(r'href="/Literatur/M/Shakespeare,\+William/([^"]+)"', nav.group(1) if nav else ""):
        ordered.append(os.path.join(pages_dir, "Literatur__M__Shakespeare,+William__" + href.replace("/", "__") + ".html"))
    return ordered


def expected_title(path):
    """The <title> zeno gives a page, worked out from its file name ("Shakespeare, William, Tragödien, Othello")."""
    parts = os.path.basename(path)[:-5].split("__")[3:]
    return "Shakespeare, William, " + ", ".join(urllib.parse.unquote_plus(part) for part in parts)


def running_lines(all_blocks):
    """The text of every block, for the name casing (speaker names in capitals are skipped there)."""
    lines = []
    for block in all_blocks:
        if block[0] == "p":
            lines.append(plain(block[2]))
    return lines


def known_speakers(all_blocks):
    """The names printed as speakers on their own speaker lines (class zenoPLm0n4).

    A few speaker lines carry another class; they count as speakers only with a name found here,
    so a verse line that opens with a word in capitals is never taken for a speaker."""
    names = set()
    for block in all_blocks:
        if block[0] == "p" and block[1] == "zenoPLm0n4":
            found = split_speaker(block[2])
            if found:
                names.add(found[0].strip("[]. "))
    return names


def is_cast_block(block):
    """A line of the cast list, a gap in it, or a lone dash (Ein Sommernachtstraum has one before the list)."""
    if block[0] == "br" or block[:2] == ("p", "zenoPLm4n8"):
        return True
    return block[0] == "p" and not re.search(r"\w", plain(block[2]))


def cast_chapter(builder, blocks):
    """The cast list: one "- Name, description" line per person; the place line after the list."""
    builder.start("Personen")
    lines, after = [], []
    for block in blocks:
        if block[0] != "p":
            continue
        text = plain(block[2])
        if not re.search(r"\w", text):
            continue
        if re.match(r"^(Die )?Szen[ea]\b|^Ort\b|^Schauplatz", text):
            after.append(inline_markdown(block[2]))
        else:
            lines.append("- " + inline_markdown(block[2]))
    if lines:
        builder.blocks.append("\n".join(lines))
    builder.blocks.extend(after)


def chapter_title(heading, act):
    if act:
        return f"{act}, {heading}"
    return heading


def convert_play(pages_dir, folder):
    """The play's chapters: [{"title", "kind", "body"}], the play's title and its cast count.

    Raises PlayError when a page is missing or zeno served another page in its place.
    """
    pages = play_pages(pages_dir, folder)
    page_blocks = []
    for path in pages:
        if not os.path.exists(path):
            raise PlayError(f"missing page {os.path.basename(path)}")
        blocks, title = read_page(path)
        if squash(title.replace(" - Zeno.org", "")).replace(" ", "") != expected_title(path).replace(" ", ""):
            raise PlayError(f"{os.path.basename(path)} holds {title!r}")
        page_blocks.append(blocks)
    every_block = [b for blocks in page_blocks for b in blocks]
    builder = ChapterBuilder(NameCase(running_lines(every_block)))
    builder.speakers = known_speakers(every_block)

    # The play's own page: author, title lines, the cast under "Personen", and sometimes a
    # prologue after the cast (König Heinrich V.).
    index_blocks = page_blocks[0]
    cast_start = next((i for i, b in enumerate(index_blocks) if b[0] == "heading" and b[2].rstrip(":") in CAST_HEADINGS), None)
    if cast_start is None:
        raise PlayError("no cast list (Personen) on the play's page")
    # The author line comes first; every heading between it and the cast is part of the title.
    title_lines = [b[2] for b in index_blocks[1:cast_start] if b[0] == "heading"]
    # The cast is the run of cast-list lines (class zenoPLm4n8) after the heading; anything else
    # ends it.
    cast_end = cast_start + 1
    while cast_end < len(index_blocks) and is_cast_block(index_blocks[cast_end]):
        cast_end += 1
    cast_chapter(builder, index_blocks[cast_start + 1 : cast_end])
    after_cast = index_blocks[cast_end:]
    editorial = next((i for i, b in enumerate(after_cast) if b[0] == "heading" and b[2] == "Szeneneinteilung"), None)
    if editorial is not None:
        # Perikles: the 1975 editors list each scene's place after the play ("Szeneneinteilung");
        # classics keep only the author's own text, so the list stays out.
        after_cast = after_cast[:editorial]
    if after_cast and after_cast[0][0] != "heading":
        # König Heinrich V.: the Chorus speaks the prologue right after the cast, with no heading.
        builder.start("Prolog", "prologue")
    for block in after_cast:
        add_block(builder, block)

    for blocks in page_blocks[1:]:
        for block in blocks:
            add_block(builder, block)
    builder.close_speech()
    chapters = [
        {"title": c["title"], "kind": c["kind"], "body": "\n\n".join(b for b in c["blocks"] if b.strip())}
        for c in builder.chapters
    ]
    return chapters, " ".join(title_lines)


def add_block(builder, block):
    """One block of a scene page into the builder."""
    if block[0] == "br":
        builder.close_speech()
        return
    if block[0] == "heading":
        heading = block[2]
        bare = heading.strip("[] ")
        if ACT_HEADING.match(heading):
            builder.close_speech()
            builder.act = heading
            builder.act_waiting = True
        elif SCENE_HEADING.match(heading):
            builder.start(chapter_title(heading, builder.act))
        elif bare in FRAME_HEADINGS and (builder.blocks is None or len(builder.chapters) == 1 or builder.chapters[-1]["blocks"] or builder.speech):
            builder.act = None if FRAME_HEADINGS[bare] == "epilogue" or builder.act is None else builder.act
            builder.start(heading.strip("[] ") if not builder.act else chapter_title(bare, builder.act), FRAME_HEADINGS[bare])
            if heading != bare:
                # "[Epilog]": the editor's brackets show the heading isn't in the old prints; keep them in the text.
                builder.paragraph("*" + escape(heading) + "*")
        else:
            # A heading inside a scene ("Lied", "von Prospero gesprochen"): it stays, in italics.
            builder.paragraph("*" + escape(heading) + "*")
        return
    css_class, parts = block[1], block[2]
    if css_class == "zenoPC":
        text = inline_markdown([(t, False) for t, _ in parts])
        builder.paragraph("*" + text + "*")
        return
    found = split_speaker(parts)
    if found and (css_class == "zenoPLm0n4" or found[0].strip("[]. ") in builder.speakers):
        builder.speaker(*found)
        return
    builder.line(inline_markdown(parts))


if __name__ == "__main__":
    found_chapters, play_title = convert_play(sys.argv[1], sys.argv[2])
    print(play_title)
    for chapter in found_chapters:
        print("=====", chapter["title"], chapter["kind"], len(chapter["body"].split()))
        print(chapter["body"][:1500])
