"""Turn François-Victor Hugo's French Shakespeare (fr.wikisource, Pagnerre 1865-1872) into pack chapters.

What it is for: the French edition of every Shakespeare play (Robert, 12 Dec 2026: "all of
Shakespeare", then translations). F.-V. Hugo died in 1873, so his translation is in the public
domain everywhere. Wikisource holds each play as one page, "<Titre> (trad. Hugo)", built from the
scanned volumes; this script reads a saved copy of that page.
Who calls it: build_hugo_fr_pack.py (one call per play), or a person checking one page:
python3 -I scripts/classics/shakespeare/build_hugo_fr.py <page.html>
What it calls: BeautifulSoup only.

Formatting only (Robert's rule: the words are the source's):
- the cast list ("PERSONNAGES") becomes the first chapter, one "- Name, description" line each;
- every "SCÈNE n." (Hugo numbers the scenes straight through, with no acts), "PROLOGUE" and
  "ÉPILOGUE" starts a chapter; The Two Noble Kinsmen keeps its acts ("Acte I, scène I");
- a speaker line ("LE DUC, à part.") becomes "**Le duc,** *à part.*" before the speech, with the
  name in sentence case instead of small capitals;
- a stage direction (the smaller centred, left or right lines) is one italic paragraph;
- songs and letters keep their line breaks.
Left out, because they are not Shakespeare's words: the translated title pages of the old quartos
that Hugo printed before some plays, the publisher's preface of Troilus, Hugo's notes and their
numbered markers, the scanned page numbers and the closing "FIN DE …" line.
"""
import re
import sys
from collections import Counter

from bs4 import BeautifulSoup, NavigableString, Tag

BLOCK = {"p", "div", "h1", "h2", "h3", "h4", "h5", "h6", "table", "ul", "ol", "dl", "center", "blockquote"}
ROMAN = re.compile(r"^[IVXLC]+$")
HEADING = re.compile(r"^(SC[ÈE]NE|ACTE|PROLOGUE|[ÉE]PILOGUE|CH[ŒO]E?UR)\b\s*([IVXLC]*)", re.I)
NOTE_MARK = re.compile(r"\s*\(\s*\d{1,3}\s*\)")


class PlayError(Exception):
    """The page doesn't look like a whole play (missing cast list, no closing line, odd block)."""


def escape(text):
    """Escape what the Markdown subset would read as markup ([ ] * _ < >)."""
    return re.sub(r"([*_`\[\]<>\\])", r"\\\1", text)


def squash(text):
    """One line of text: the page's line wraps and runs of spaces become one space."""
    text = re.sub(r"\s+", " ", text.replace("\u200c", "").replace("\ufeff", "")).strip()
    # A name drawn in small capitals sits in its own span, so the page has "Égéon , un"; the
    # space before the comma or full stop is the span's, not the text's.
    return re.sub(r" ([,.](?:\s|$))", r"\1", text + " ").strip()


def clean(element):
    """Take out page numbers, Hugo's note markers and markup that carries no words (in place)."""
    for node in element.find_all(["style", "link", "script"]):
        node.decompose()
    for node in element.find_all("span", class_="pagenum"):
        node.decompose()
    for node in element.find_all(id=re.compile(r"_haut_")):
        node.decompose()
    for node in element.find_all("sup", class_="reference"):
        node.decompose()


def leaves(element):
    """The page's smallest blocks in reading order: ("poem"|"block"|"text", node)."""
    for child in element.children:
        if isinstance(child, NavigableString):
            if str(child).strip():
                yield ("text", child)
            continue
        if not isinstance(child, Tag):
            continue
        if child.name in ("br", "hr"):
            continue
        if child.name == "div" and "poem" in (child.get("class") or []):
            yield ("poem", child)
        elif child.name in BLOCK and child.name not in ("table", "ul", "ol", "dl") and any(
            isinstance(grand, Tag) and grand.name in BLOCK for grand in child.children
        ):
            yield from leaves(child)
        elif child.name in BLOCK or child.name == "figure":
            yield ("block", child)
        elif child.get_text(strip=True):
            yield ("text", child)


def style_of(node):
    """The block's inline style without spaces, so 'font-size: 90%' and 'font-size:90%' match."""
    return (node.get("style") or "").replace(" ", "") if isinstance(node, Tag) else ""


def font_size(node):
    """The block's font size in per cent, or 100 when it sets none."""
    match = re.search(r"font-size:(\d+)", style_of(node))
    return int(match.group(1)) if match and int(match.group(1)) > 0 else 100


def inline_text(node):
    """A block's words with italics kept (as *…*), Hugo's note markers dropped."""
    parts = []
    for child in node.children if isinstance(node, Tag) else [node]:
        if isinstance(child, NavigableString):
            parts.append(escape(str(child)))
        elif isinstance(child, Tag) and child.name == "br":
            parts.append("\n")
        elif isinstance(child, Tag) and child.name in ("i", "em") and child.get_text(strip=True):
            inner = squash(inline_text(child))
            parts.append(f" *{inner}* " if inner else "")
        elif isinstance(child, Tag):
            parts.append(inline_text(child))
    return NOTE_MARK.sub("", "".join(parts))


def one_line(node):
    """inline_text() as one line, italics tidied ("* word*" never happens)."""
    text = squash(inline_text(node).replace("\n", " "))
    text = re.sub(r"\*\s+([^*]+?)\s+\*", r"*\1*", text)
    return text.replace("( *", "(*").replace("* )", "*)")


def verse_lines(node):
    """A song or letter set as verse: its lines, joined with Markdown hard breaks. The page
    indents a line with an invisible U+FEFF; here an indent is four no-break spaces."""
    lines = [
        ("\u00a0" * 4 if line.strip(" ").startswith("\ufeff") else "") + squash(line.replace("\ufeff", ""))
        for line in inline_text(node).split("\n")
    ]
    return "  \n".join(line for line in lines if line)


class NameCase:
    """Sentence case for names printed in capitals: a word keeps a capital only where the play's
    own running text writes it with one (Égéon, Éphèse) and not where it doesn't (duc, le)."""

    def __init__(self, running_text):
        self.counts = Counter()
        self.anywhere = Counter()
        # Mid-sentence words only: the first word of a sentence is capitalised whatever it is.
        for match in re.finditer(r"(?<=[a-zà-ÿ,;:] )([A-ZÀ-Ýa-zà-ÿœŒ]+)", running_text):
            word = match.group(1)
            self.counts[(word.lower(), word[0].isupper())] += 1
        # Any use at all, plural and feminine forms included, for words the first count misses.
        for word in re.findall(r"[A-ZÀ-Ýa-zà-ÿœŒ]+", running_text):
            self.anywhere[(word.lower(), word[0].isupper())] += 1

    def seen_lower(self, lower):
        return any(self.anywhere[(form, False)] for form in (lower, lower + "s", lower + "e", lower + "es", lower.rstrip("s")))

    SMALL = {"le", "la", "les", "l", "de", "du", "des", "d", "et", "un", "une", "à", "au", "aux", "en", "sir", "lord", "lady"}

    # Ordinals and plain nouns that the page sometimes capitalises in stage directions.
    NEVER = {"premier", "première", "deuxième", "second", "seconde", "troisième", "quatrième", "cinquième",
             "sixième", "assassins", "spectres", "convives", "gentleman", "gentlemen", "serviteurs"}

    def word(self, word):
        lower = word.lower()
        if re.fullmatch(r"[ivx]{2,4}", lower):
            return lower.upper()  # Henry VI
        if lower in self.NEVER:
            return lower
        capital, small = self.counts[(lower, True)], self.counts[(lower, False)]
        # A word the text never writes in lower case is a name ("Lenox", "Martius").
        if capital > small or (capital == small == 0 and lower not in self.SMALL and not self.seen_lower(lower)):
            return lower[:1].upper() + lower[1:]
        return lower

    def __call__(self, name):
        pieces = re.split(r"([\s’'\-]+)", name)
        out = "".join(self.word(piece) if piece.strip(" ’'-") else piece for piece in pieces)
        return out[:1].upper() + out[1:]


def heading_title(text, act):
    """A chapter title from a heading line, or None when the line isn't a scene heading."""
    match = HEADING.match(text)
    if not match:
        return None
    word, number = match.group(1).upper(), match.group(2)
    if word.startswith("SC"):
        return f"Acte {act}, scène {number}" if act else f"Scène {number}"
    if word.startswith("ACTE"):
        return "ACT:" + number
    if word.startswith("PRO"):
        return "Prologue"
    if word.startswith("CH"):
        return "Chœur"
    return "Épilogue"


def is_speaker(node):
    """A speaker line: a centred block of normal size holding the name in its own span."""
    style = style_of(node)
    span = node.find("span") if node.name == "div" else None
    return (
        span is not None
        and "text-align:center" in style
        and font_size(node) == 100
        and not node.get("class")
        # "Entre Maria." is centred too, with the name in a span, but it starts with a verb;
        # a long centred line ("Fanfare d'alarme. Les Français…") is a stage direction.
        and squash(node.get_text(" ")).startswith(squash(span.get_text(" "))[:3])
        and len(squash(span.get_text(" "))) <= 45
    )


def is_heading_block(kind, node):
    """Scene, act, prologue and epilogue headings are centred and larger (110 % or more);
    a speech that happens to start with "Acte de…" is a plain paragraph."""
    if kind != "block" or node.name not in ("div", "h2", "h3", "h4", "h5", "h6"):
        return False
    return node.name != "div" or ("text-align:center" in style_of(node) and font_size(node) >= 110)


def is_direction(node):
    """A stage direction: a smaller line, centred, left or right, or one marked as such."""
    classes = node.get("class") or []
    if "didascalie" in classes:
        return True
    return node.name == "div" and font_size(node) < 100 and "alineanegatif" not in classes


def speaker_parts(node, name_case):
    """'LE DUC , à part.' -> ('Le duc', 'à part.'); the name is the first span."""
    span = node.find("span")
    name = squash(span.get_text(" ")).rstrip(".,;: ").strip()
    rest = squash(node.get_text(" ")[len(span.get_text(" ")) :] if node.get_text(" ").startswith(span.get_text(" ")) else node.get_text(" ").replace(span.get_text(" "), "", 1))
    rest = rest.lstrip(" ,").strip()
    if not re.search(r"\w", rest):
        rest = ""  # "CHANSON ." has no direction, only the span's full stop
    return name_case(name), rest


class PlayBuilder:
    """Walks the page's blocks once and collects the chapters."""

    def __init__(self, name_case):
        self.name_case = name_case
        self.chapters = []
        self.blocks = None
        self.pending_speaker = None
        self.act = None
        self.prologue_open = False
        self.unknown = []

    def start(self, title, kind="chapter"):
        self.flush_speaker()
        self.blocks = []
        self.chapters.append({"title": title, "kind": kind, "blocks": self.blocks})

    def flush_speaker(self):
        """A speaker line with no speech after it (rare) stays as its own line."""
        if self.pending_speaker and self.blocks is not None:
            self.blocks.append(self.pending_speaker.strip())
        self.pending_speaker = None

    def speech(self, text):
        if self.pending_speaker:
            text = self.pending_speaker + text
            self.pending_speaker = None
        self.blocks.append(text)

    def cast_line(self, text):
        """One cast entry; names printed in capitals ("DROMION DE SYRACUSE") take sentence case.
        Entries follow each other as one list, like the English plays' Dramatis Personae."""
        text = squash(text)
        if not text:
            return
        parts = [
            self.name_case(part.strip()) if part.strip() and part.upper() == part and re.search(r"[A-ZÀ-Ý]", part) else part.strip()
            for part in text.split(",")
        ]
        # "L’HÔTESSE d’une taverne": only the name at the start is in capitals.
        lead = re.match(r"^([A-ZÀ-ÝŒ][A-ZÀ-ÝŒ’'\- ]{2,}?)(?= [a-zà-ÿ])", parts[0])
        if lead:
            parts[0] = self.name_case(lead.group(1)) + parts[0][lead.end() :]
        line = "- " + escape(", ".join(parts))
        if self.blocks and self.blocks[-1].startswith("- "):
            self.blocks[-1] += "\n" + line
        else:
            self.blocks.append(line)


def body_range(output):
    """The blocks from the cast list to the closing 'FIN DE …' line (both left out)."""
    started, ended, chosen = False, False, []
    for kind, node in leaves(output):
        text = squash(node.get_text(" ") if isinstance(node, Tag) else str(node))
        if not started:
            if text.upper().startswith("PERSONNAGES"):
                started = True
                chosen.append((kind, node, text))
            continue
        if re.match(r"^fin d", text, re.I) and len(text) < 80 and isinstance(node, Tag) and node.name == "div":
            ended = True
            break
        chosen.append((kind, node, text))
    if not started:
        raise PlayError("no PERSONNAGES heading")
    if not ended:
        raise PlayError("no closing FIN DE line: the page is only partly typed in")
    return chosen


def convert(page_html):
    """Chapters [{title, kind, body}] for one saved '(trad. Hugo)' page."""
    soup = BeautifulSoup(page_html, "html.parser")
    root = soup.select_one("#mw-content-text > .mw-parser-output")
    output = root.select_one(".prp-pages-output")
    clean(output)
    chosen = body_range(output)
    running = " ".join(
        text for kind, node, text in chosen if isinstance(node, Tag) and (node.name == "p" or is_direction(node))
    )
    builder = PlayBuilder(NameCase(running))
    in_cast = True
    for kind, node, text in chosen:
        if not text:
            continue
        if text.upper().startswith("PERSONNAGES"):
            # Taming of the Shrew has two cast lists (the prologue's and the comedy's).
            if not builder.chapters:
                builder.start("Personnages")
                if text.upper().rstrip(" :;") != "PERSONNAGES":
                    builder.blocks.append("**" + escape(text.rstrip(" :;").capitalize()) + "**")
            else:
                builder.blocks.append("**" + escape(text.rstrip(" :;").capitalize()) + "**")
            in_cast = True
            continue
        title = heading_title(text, builder.act) if is_heading_block(kind, node) else None
        if title and title.startswith("ACT:"):
            builder.act = title[4:]
            continue
        if title:
            in_cast = False
            kind_name = {"Prologue": "prologue", "Épilogue": "epilogue"}.get(title, "chapter")
            if title == "Prologue":
                builder.prologue_open = True
            elif title.startswith("Scène") and builder.prologue_open:
                # The Taming of the Shrew's prologue has scenes of its own (Hugo: "PROLOGUE",
                # "SCÈNE I", "SCÈNE II", then the comedy from "SCÈNE I" again). Any other
                # prologue is one speech, so the first scene after it starts the play.
                prologue_scenes = [c for c in builder.chapters if c["title"].startswith("Prologue, scène")]
                bare = builder.chapters[-1]["title"] == "Prologue" and not builder.chapters[-1]["blocks"]
                if bare or (prologue_scenes and not title.endswith(" I")):
                    if bare:
                        builder.chapters.pop()
                    title, kind_name = "Prologue, " + title[0].lower() + title[1:], "prologue"
                else:
                    builder.prologue_open = False
            builder.start(title, kind_name)
            continue
        if in_cast:
            if kind == "block" and node.name == "table":
                for row in node.find_all("tr"):
                    builder.cast_line(re.sub(r"\s*[{}]\s*", " ", row.get_text(" ")))
            elif kind == "block" and is_direction(node) and "alineanegatif" not in (node.get("class") or []):
                builder.blocks.append("*" + one_line(node) + "*")
            else:
                line = one_line(node) if isinstance(node, Tag) else squash(str(node))
                line = re.sub(r"\s*\}\s*", " ", line)
                builder.cast_line(line.replace("\\", ""))
            continue
        if builder.blocks is None:
            raise PlayError("text before the first scene: " + text[:60])
        if kind == "poem":
            builder.speech(verse_lines(node))
        elif kind == "text":
            builder.speech(squash(escape(str(node) if isinstance(node, NavigableString) else node.get_text(" "))))
        elif is_speaker(node):
            builder.flush_speaker()
            name, rest = speaker_parts(node, builder.name_case)
            label = f"**{escape(name)}.** " if not rest else f"**{escape(name)},** *{escape(rest)}* "
            builder.pending_speaker = label
        elif is_direction(node):
            builder.flush_speaker()
            builder.blocks.append("*" + one_line(node).replace("*", "") + "*")
        elif node.name in ("p", "div", "dl", "blockquote", "center"):
            if node.find("br") is not None and node.name == "div":
                builder.speech(verse_lines(node))
            else:
                builder.speech(one_line(node))
        elif node.name in ("h2", "h3", "h4", "h5", "h6"):
            builder.unknown.append(("heading", text[:60]))
            builder.blocks.append("*" + escape(text) + "*")
        elif node.name == "table":
            builder.speech("  \n".join(squash(escape(row.get_text(" "))) for row in node.find_all("tr")))
        else:
            builder.unknown.append((node.name, text[:60]))
            builder.speech(one_line(node))
    builder.flush_speaker()
    chapters = [
        {"title": c["title"], "kind": c["kind"], "body": "\n\n".join(b for b in c["blocks"] if b.strip())}
        for c in builder.chapters
    ]
    return chapters, builder.unknown, [text for kind, node, text in chosen]


if __name__ == "__main__":
    chapters, unknown, _ = convert(open(sys.argv[1], encoding="utf-8").read())
    for chapter in chapters:
        print(chapter["title"], chapter["kind"], len(chapter["body"].split()))
    print("unknown blocks:", unknown)
    if len(sys.argv) > 2:
        print(chapters[int(sys.argv[2])]["body"][:3000])


def convert_poem(page_html, sonnet_group=0):
    """Chapters for one of Hugo's poem pages (Vénus et Adonis, Lucrèce, the Sonnets and the rest).

    Hugo turned the poems into prose, one paragraph per stanza, under a Roman numeral; the
    numerals stay as small headings ("### XII"). Shakespeare's own dedications and the Argument of
    Lucrèce get chapters of their own, as in the English edition. With sonnet_group set, the
    Sonnets are cut into chapters of that many sonnets ("Sonnets I – XL").
    """
    soup = BeautifulSoup(page_html, "html.parser")
    root = soup.select_one("#mw-content-text > .mw-parser-output")
    output = root.select_one(".prp-pages-output")
    clean(output)
    blocks = list(leaves(output))
    first_title = next(i for i, (kind, node) in enumerate(blocks) if isinstance(node, Tag) and node.name == "h3")
    work_title = squash(blocks[first_title][1].get_text(" "))
    chapters, current, address, ended, numerals = [], None, [], False, 0

    def start(title):
        chapter = {"title": title, "kind": "chapter", "blocks": []}
        chapters.append(chapter)
        return chapter

    for kind, node in blocks[first_title + 1 :]:
        text = squash(node.get_text(" ") if isinstance(node, Tag) else str(node))
        if not text:
            continue
        if re.match(r"^fin d", text, re.I) and len(text) < 80:
            ended = True
            break
        centred = isinstance(node, Tag) and ("text-align:center" in style_of(node) or node.name == "h3")
        if centred and text.upper() == work_title.upper():
            current = start(work_title[:1] + work_title[1:].lower())
            continue
        if centred and text.rstrip(".").upper() == "ARGUMENT":
            current = start("Argument")
            continue
        if isinstance(node, Tag) and node.name == "h4" and ROMAN.match(text.rstrip(". ")):
            numeral = text.rstrip(". ")
            if sonnet_group and numerals % sonnet_group == 0:
                current = start(f"Sonnets {numeral}")
            numerals += 1
            if current is None:
                current = start(work_title[:1] + work_title[1:].lower())
            current["blocks"].append("### " + numeral)
            current["last_numeral"] = numeral
            continue
        if current is None:
            current = start("Dédicace")
        if centred and node.name == "div" and font_size(node) >= 100 and current["title"] == "Dédicace" and not current["blocks"]:
            address.append(escape(text))
            continue
        if address:
            current["blocks"].append("**" + "  \n".join(address) + "**")
            address = []
        current["blocks"].append(verse_lines(node) if kind == "poem" else one_line(node))
    if not ended:
        raise PlayError("no closing FIN DE line: the page is only partly typed in")
    out = []
    for chapter in chapters:
        title = chapter["title"]
        if sonnet_group and title.startswith("Sonnets "):
            title = f"{title} – {chapter['last_numeral']}"
        out.append({"title": title, "kind": chapter["kind"], "body": "\n\n".join(b for b in chapter["blocks"] if b.strip())})
    return out
