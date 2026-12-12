"""Build the Romanian Shakespeare pack from saved ro.wikisource pages.

What it is for: the Romanian editions of Shakespeare's plays (Robert, 12 Dec 2026: translations,
Romanian only where the translator died in 1955 or earlier). Two plays are whole on ro.wikisource
and qualify:
- "Visul unei nopți de vară", Ștefan Octavian Iosif (died 1913): one page, every scene typed in,
  ending "– SFÂRȘIT –"; public domain everywhere.
- "Tragedia lui Othello", Dragoș Protopopescu (died 1948), Fundația Regală, 1943: a cast page plus
  one page per act. Free where copyright lasts life + 70 or less, but still protected in the
  countries that count from publication (the USA until 2039) or give longer terms, so it is hidden
  there (the same country list as every other 1943 work by an author who died in 1948).
Held back, because Wikisource has them only partly typed in: Iosif's "Romeo și Julieta" (stops in
Act III) and Adolphe Stern's "Macbeth" (no Acts IV and V).
Who calls it: a person, once:
python3 -I scripts/classics/shakespeare/build_ro.py <pages dir> content/classics/bulk-2026-11/works-shakespearero.jsonl.gz
where <pages dir> holds the saved pages under their Wikisource names ("Visul_unei_nopți_de_vară.html",
"Tragedia_lui_Othello.html", "Tragedia_lui_Othello~Actul_I.html" … "~Actul_V.html").
What it calls: nothing outside the standard library.

Formatting only (Robert's rule: the words are the source's):
- the cast list becomes the first chapter, one "- Name, description" line each, names in sentence
  case instead of capitals;
- each scene is a chapter, "Actul I, scena I";
- a speaker line ("TITANIA (DEȘTEPTÂNDU-SE):", "CASSIO (mai mult sie-și)") becomes
  "**Titania** *(DEȘTEPTÂNDU-SE)*" before the speech; directions keep their own capitals;
- a stage direction is italic; verse keeps its line breaks.
Left out, because they are not the play's words: Wikisource's headers and navigation, the
publisher's title pages of the 1943 book, the scanned page numbers and the closing "– SFÂRȘIT –".
"""
import gzip
import html
import json
import re
import sys
from html.parser import HTMLParser

ROMAN = ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]
SOURCE = "https://ro.wikisource.org/w/index.php?oldid="
NBSP4 = " " * 4

# Countries where a 1943 work by an author who died in 1948 is still protected (research list
# 02_research/2026-11-26_european-classics/worldwide/, the same as for Sabahattin Ali).
OTHELLO_BLOCKED = (
    "AQ AS BL CI CO ER ES FR GF GN GP GQ GU MF MP MQ MX NC PF PM PR RE SO SS TF UM US VI WF YT"
).split()
OTHELLO_FREE_FROM = (
    "2027: BL FR GF GP MF MQ NC PF PM RE TF WF YT; 2029: CO ES GN GQ; "
    "2039: AS GU MP PR UM US VI; 2048: CI; 2049: AQ ER MX SO SS"
)


class PlayError(Exception):
    """The page doesn't look like the whole play."""


def escape(text):
    """Escape what the Markdown subset would read as markup ([ ] * _ < > \\ `)."""
    return re.sub(r"([*_`\[\]<>\\])", r"\\\1", text)


def tidy(text):
    """One line: runs of spaces become one and the edges are trimmed."""
    return re.sub(r"[ \t ]+", " ", text).strip()


def name_case(name, proper_names):
    """'AL DOILEA SPIRIDUȘ' -> 'Al doilea spiriduș'; a proper name keeps its capital ('Lady')."""
    words = []
    for index, word in enumerate(name.split()):
        lower = word.lower()
        if index == 0 or lower in proper_names:
            lower = lower[:1].upper() + lower[1:]
        words.append(lower)
    return " ".join(words)


def speaker_line(name, direction, proper_names):
    """The bold name, with the speaker's own direction in italics after it."""
    if direction:
        return f"**{escape(name_case(name, proper_names))}** *{escape(direction)}*"
    return f"**{escape(name_case(name, proper_names))}.**"


def chapter_title(act, scene):
    """'Actul II, scena I'."""
    return f"Actul {ROMAN[act]}, scena {ROMAN[scene]}"


# ---------------------------------------------------------------------------------------------
# Visul unei nopți de vară: one page, the text in <poem> blocks whose wikitext the page carries.
# ---------------------------------------------------------------------------------------------

CENTRU = re.compile(r"^\{\{centru\|(.*?)\}\}?$")
SPEAKER = re.compile(r"^([^()]+?)\s*(\((.*)\))?\s*:$")
ITALIC = re.compile(r"^''(.+)''$")


def visul_blocks(page_html):
    """Headings and poem wikitext in page order: ('h2', text), ('h3', text) or ('poem', wikitext)."""
    content = page_html[page_html.find('id="mw-content-text"'):]
    pattern = re.compile(
        r'<h([23]) id="[^"]*">(.*?)</h\1>|<div class="poem"[^>]*?data-mw=(["\'])(.*?)\3', re.S
    )
    for match in pattern.finditer(content):
        if match.group(1):
            yield "h" + match.group(1), html.unescape(re.sub(r"<[^>]+>", "", match.group(2)))
        else:
            yield "poem", json.loads(html.unescape(match.group(4)))["body"]["extsrc"]


def visul_cast(wikitext):
    """The cast list: 'NAME<tab>' then its description; a description after a run of names
    without one ('îndrăgostiți de Hermia') belongs to that whole group, as on the page."""
    entries, names = [], set()
    paragraphs = [p.strip("\n") for p in re.split(r"\n\s*\n", wikitext.strip("\n"))]
    for paragraph in paragraphs:
        lines = [tidy(line) for line in paragraph.split("\n") if tidy(line)]
        if not lines:
            continue
        first = lines[0]
        is_name = first.isupper() and not first.endswith(".") and ":" not in first
        if is_name and len(first) < 30:
            entries.append([first, " ".join(lines[1:])])
            names.update(part.lower() for part in re.split(r"[\s-]+", first))
        elif entries and entries[-1][1] == "" and len(lines) == 1 and not lines[0].isupper():
            entries[-1][1] = lines[0]
        else:
            entries.append([None, " ".join(lines)])
    return entries, names


def cast_body(entries, proper_names):
    """'- Thezeu, Ducele Atenei' lines; the closing notes ('Acțiunea: …') as plain lines."""
    out = []
    for name, description in entries:
        if name is None:
            out.append(escape(description))
            continue
        line = "- " + escape(name_case(name, proper_names))
        if description:
            line += ", " + escape(description)
        out.append(line)
    return "\n".join(out)


def wikitext_line(line):
    """One line of poem wikitext as Markdown: ''…'' is italic, leading spaces an indent."""
    indent = NBSP4 if line[:1] in (" ", "\t") and line.strip() else ""
    text = tidy(line)
    italic = ITALIC.match(text)
    if italic:
        return indent + "*" + escape(tidy(italic.group(1))) + "*", True
    if "''" in text:
        raise PlayError(f"italic inside a line: {text}")
    return indent + escape(text), False


def visul_scene(wikitext, proper_names):
    """One scene's poem wikitext as Markdown paragraphs."""
    paragraphs, speaker = [], None
    for raw_paragraph in re.split(r"\n\s*\n", wikitext):
        lines = [line for line in raw_paragraph.split("\n") if line.strip()]
        current = []

        def close():
            nonlocal speaker
            if current:
                text = "  \n".join(current)
                paragraphs.append(f"{speaker} {text}" if speaker else text)
                speaker = None
            current.clear()

        for line in lines:
            centred = CENTRU.match(line.strip())
            if centred:
                close()
                label = tidy(centred.group(1))
                who = SPEAKER.match(label)
                if who:
                    speaker = speaker_line(who.group(1), who.group(2), proper_names)
                elif label.isupper() and label.lower() in proper_names:
                    speaker = speaker_line(label, None, proper_names)
                else:
                    # A centred word that is no speaker ("TRÂMBIȚE.", a song's "II").
                    paragraphs.append(f"*{escape(label)}*")
                continue
            inline = SPEAKER.match(tidy(line))
            if inline and tidy(line).isupper() and len(tidy(line)) <= 30:
                # A speaker the page leaves uncentred ("ZÂNA:", "ÎNTÂIA ZÂNĂ:").
                close()
                speaker = speaker_line(inline.group(1), inline.group(2), proper_names)
                continue
            markdown, is_direction = wikitext_line(line)
            if is_direction:
                close()
                if speaker:
                    # A direction between the name and the speech stays with the speaker.
                    paragraphs.append(speaker)
                    speaker = None
                paragraphs.append(markdown)
                continue
            current.append(markdown)
        close()
        if speaker and not lines:
            continue
    return paragraphs


def convert_visul(page_html):
    """Chapters of 'Visul unei nopți de vară'."""
    chapters, proper_names, act, scene = [], set(), 0, 0
    for kind, value in visul_blocks(page_html):
        if kind == "h2":
            if value.startswith("Actul"):
                act, scene = ROMAN.index(value.split()[1]), 0
            elif value != "Personajele dramei":
                raise PlayError(f"unknown heading {value}")
        elif kind == "h3":
            scene = ROMAN.index(value.split()[1])
            chapters.append({"title": chapter_title(act, scene), "kind": "chapter", "parts": []})
        elif not chapters:
            entries, proper_names = visul_cast(value)
            chapters.append({"title": "Personajele", "kind": "chapter",
                             "body": cast_body(entries, proper_names)})
        else:
            chapters[-1]["parts"].append(value)
    for chapter in chapters[1:]:
        wikitext = "\n\n".join(chapter.pop("parts"))
        paragraphs = visul_scene(wikitext, proper_names)
        if paragraphs and paragraphs[-1].strip("*").strip() in ("– SFÂRȘIT –", "- SFÂRȘIT -"):
            paragraphs.pop()
        chapter["body"] = "\n\n".join(paragraphs)
    if "SFÂRȘIT" not in page_html:
        raise PlayError("no closing line")
    return chapters


# ---------------------------------------------------------------------------------------------
# Tragedia lui Othello: rendered poem HTML, one page per act.
# ---------------------------------------------------------------------------------------------

VOID = {"br", "img", "link", "meta", "hr", "input", "wbr"}
BLOCKS = {"p", "div", "section", "h1", "h2", "h3", "h4", "li", "table", "tr"}


class PoemLines(HTMLParser):
    """Lines of text with what each piece looks like: italic or small (a direction), indented
    (the speaker's name), centred (a scene heading). Page numbers and headers are skipped."""

    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.stack, self.lines, self.current, self.skipping = [], [], [], 0

    def looks(self):
        found = set()
        for tag, attrs, _ in self.stack:
            style = (attrs.get("style") or "").replace(" ", "")
            classes = attrs.get("class") or ""
            if tag == "i":
                found.add("italic")
            if "83%" in style:
                found.add("small")
            if "ws-poem-indent" in classes or "mw-poem-indented" in classes:
                found.add("indent")
            if "text-align:center" in style:
                found.add("centre")
        return frozenset(found)

    def flush(self):
        if self.current:
            self.lines.append(self.current)
            self.current = []

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        classes = attrs.get("class") or ""
        if tag in VOID:
            if tag == "br" and not self.skipping:
                self.flush()
            return
        skip = (self.skipping > 0 or tag in ("style", "script", "noscript")
                or any(word in classes for word in ("pagenum", "ws-noexport", "wst-header",
                                                    "mw-editsection", "reference")))
        self.stack.append((tag, attrs, skip))
        if skip:
            self.skipping += 1
        elif tag in BLOCKS:
            self.flush()
            self.lines.append("BREAK")

    def handle_endtag(self, tag):
        if tag in VOID:
            return
        while self.stack:
            open_tag, _, skip = self.stack.pop()
            if skip:
                self.skipping -= 1
            if open_tag == tag:
                break
        if not self.skipping and tag in BLOCKS:
            self.flush()

    def handle_data(self, data):
        if self.skipping:
            return
        pieces = data.split("\n")
        for index, piece in enumerate(pieces):
            if index:
                self.flush()
            if piece:
                self.current.append((piece, self.looks()))


def page_lines(page_html):
    """The act page's lines, from the first scene heading on."""
    content = page_html[page_html.find('id="mw-content-text"'):]
    content = content[content.find(">") + 1:content.find('class="printfooter"')]
    content = re.sub(r"<!--.*?-->", "", content, flags=re.S)
    parser = PoemLines()
    parser.feed(content)
    parser.flush()
    return [line for line in parser.lines if line == "BREAK" or "".join(p for p, _ in line).strip()]


SCENE = re.compile(r"^\((\d)\.\s*(\d)\.\)\.?\s*(.*)$")
# "IAGO", "BRABANȚIO", "1 SENATOR" (the book numbers the senators and officers).
NAME = re.compile(r"^(\d\s+)?[A-ZĂÂÎȘȚŞŢÁÀÉ][A-ZĂÂÎȘȚŞŢÁÀÉ .\-]*$")


def piece_markdown(pieces):
    """A line's pieces: directions (italic or small) in italics, the rest as it is."""
    out = []
    for text, looks in pieces:
        if not text.strip():
            out.append(text)
            continue
        if looks & {"italic", "small"}:
            lead = " " if text[:1].isspace() else ""
            tail = " " if text[-1:].isspace() else ""
            out.append(f"{lead}*{escape(tidy(text))}*{tail}")
        else:
            out.append(escape(text))
    return tidy("".join(out))


def is_direction_only(pieces):
    """Every word of the line is a direction."""
    return all(not text.strip() or looks & {"italic", "small"} for text, looks in pieces)


def split_speaker(pieces, at_stanza_start, proper_names):
    """(name, direction) when the line is a speaker's name, else None."""
    plain = "".join(text for text, looks in pieces if not looks & {"small", "italic"})
    direction = tidy("".join(text for text, looks in pieces if looks & {"small", "italic"}))
    name = tidy(plain).rstrip(" .")
    indented = any("indent" in looks for _, looks in pieces) or pieces[0][0].startswith("\u00a0")
    # A few names in Act V stand in the middle of a stanza with no indent; a cast name alone
    # on its line in capitals is a speaker too.
    known = bool(name) and all(word.lower() in proper_names for word in name.split())
    if name and NAME.match(name) and len(name) <= 30 and (indented or at_stanza_start or known):
        return name, direction
    return None


class OthelloBuilder:
    """Collects chapters and paragraphs while walking the act pages."""

    def __init__(self, proper_names):
        self.chapters, self.speaker, self.current = [], None, []
        self.proper_names = proper_names

    def paragraphs(self):
        return self.chapters[-1]["paragraphs"]

    def close(self):
        if self.current:
            text = "  \n".join(self.current)
            self.paragraphs().append(f"{self.speaker} {text}" if self.speaker else text)
            self.speaker = None
        elif self.speaker:
            self.paragraphs().append(self.speaker)
            self.speaker = None
        self.current = []

    def scene(self, act, scene, heading):
        self.close()
        self.chapters.append({"title": chapter_title(act, scene), "kind": "chapter",
                              "paragraphs": [heading]})

    def line(self, pieces, at_stanza_start):
        who = split_speaker(pieces, at_stanza_start, self.proper_names)
        if who:
            self.close()
            name, direction = who
            self.speaker = speaker_line(name, direction, self.proper_names)
            return
        if is_direction_only(pieces):
            last = self.current[-1] if self.current else ""
            if last.endswith("*") and last.rfind("*(") > last.rfind(")"):
                # A direction the page wraps onto the next line ("(îl rănește pe / Iago)").
                self.current[-1] = last[:-1] + " " + piece_markdown(pieces)[1:]
                return
            self.close()
            self.paragraphs().append(piece_markdown(pieces))
            return
        self.current.append(piece_markdown(pieces))


def convert_othello_act(page_html, builder, act):
    """Add one act's scenes to the builder."""
    at_stanza_start = True
    for line in page_lines(page_html):
        if line == "BREAK":
            builder.close() if builder.chapters else None
            at_stanza_start = True
            continue
        text = tidy("".join(piece for piece, _ in line))
        scene = SCENE.match(text)
        if scene:
            if int(scene.group(1)) != act:
                raise PlayError(f"scene heading {text} on the page of act {act}")
            heading = piece_markdown(line)
            builder.scene(act, int(scene.group(2)), heading)
            at_stanza_start = True
            continue
        if not builder.chapters:
            continue  # Wikisource's header line before the first scene
        builder.line(line, at_stanza_start)
        at_stanza_start = False
    builder.close()


def othello_cast(page_html):
    """The place line ('Scena: …') and the cast page's list ('Caracterele în piesă:'), in page order."""
    lines = [tidy("".join(p for p, _ in line)) for line in page_lines(page_html) if line != "BREAK"]
    start = next(i for i, line in enumerate(lines) if line.startswith("Caracterele în piesă"))
    end = next(i for i, line in enumerate(lines) if line.startswith("Acte (nelistat"))
    place = next(line for line in lines[:start] if line.startswith("Scena:"))
    entries, names = [], set()
    for line in lines[start + 1:end]:
        entries.append("- " + escape(line.rstrip(".")))
        names.update(word.lower() for word in re.findall(r"\w+", line.split(",")[0]))
    body = escape(place) + "\n\n" + "\n".join(entries)
    return body, names


def convert_othello(pages):
    """Chapters of 'Tragedia lui Othello' from the cast page and the five act pages."""
    cast, names = othello_cast(pages["cast"])
    builder = OthelloBuilder(names)
    for act in range(1, 6):
        convert_othello_act(pages[act], builder, act)
    chapters = [{"title": "Personajele", "kind": "chapter", "body": cast}]
    for chapter in builder.chapters:
        chapters.append({"title": chapter["title"], "kind": "chapter",
                         "body": "\n\n".join(chapter["paragraphs"])})
    return chapters


# ---------------------------------------------------------------------------------------------
# The pack.
# ---------------------------------------------------------------------------------------------

def revision(page_html):
    return re.search(r'"wgRevisionId":(\d+)', page_html).group(1)


def read(pages_dir, name):
    with open(f"{pages_dir}/{name}.html", encoding="utf-8") as handle:
        return handle.read()


def entry(**fields):
    base = {
        "author": "William Shakespeare",
        "author_died": 1616,
        "language": "ro",
        "kind": "play",
        "category": "plays",
        "original_language": "en",
        "translation_rights": "public_domain",
    }
    base.update(fields)
    return base


def main(pages_dir, out_path):
    visul_html = read(pages_dir, "Visul_unei_nopți_de_vară")
    othello_pages = {"cast": read(pages_dir, "Tragedia_lui_Othello")}
    for act in range(1, 6):
        othello_pages[act] = read(pages_dir, f"Tragedia_lui_Othello~Actul_{ROMAN[act]}")
    works = [
        entry(
            id="tr-ro-visul-unei-nopti-de-vara",
            title="Visul unei nopți de vară",
            rating="all_ages",
            first_published=1910,
            blurb="Patru tineri atenieni fug în pădurea zânelor, unde Puck încurcă iubirile, iar "
                  "Titania se îndrăgostește de un țesător cu cap de măgar.",
            source_title="Wikisource, CC BY-SA 4.0; formatting adapted; translated by Ștefan Octavian Iosif",
            source_url=SOURCE + revision(visul_html),
            hidden_in_countries=[],
            genres=["plays", "romantic_comedy"],
            tags=["love", "magic", "humour", "16th century"],
            translator_name="Ștefan Octavian Iosif",
            translator_died_year=1913,
            chapters=convert_visul(visul_html),
        ),
        entry(
            id="tr-ro-tragedia-lui-othello",
            title="Tragedia lui Othello",
            rating="13_plus",
            first_published=1943,
            blurb="Generalul maur Othello se însoară în taină cu Desdemona, iar Iago, stegarul lui, "
                  "îl face să creadă că ea îl înșală.",
            source_title="Wikisource, CC BY-SA 4.0; formatting adapted; translated by Dragoș "
                         "Protopopescu (Fundația Regală pentru Literatură și Artă, 1943)",
            source_url=SOURCE + revision(othello_pages["cast"]),
            hidden_in_countries=OTHELLO_BLOCKED,
            free_from=OTHELLO_FREE_FROM,
            genres=["plays"],
            tags=["jealousy", "betrayal", "love", "17th century"],
            translator_name="Dragoș Protopopescu",
            translator_died_year=1948,
            chapters=convert_othello(othello_pages),
        ),
    ]
    with gzip.open(out_path, "wt", encoding="utf-8") as out:
        for work in works:
            out.write(json.dumps(work, ensure_ascii=False) + "\n")
    print(f"{len(works)} works written to {out_path}")


if __name__ == "__main__":
    main(*sys.argv[1:3])
