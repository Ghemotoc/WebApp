"""Wikisource page view HTML -> chapters (CONTENT thread, 26 Nov 2026).

Keeps only the work's text, as content/classics/texts/README.md asks: the Wikisource header and its
notes, navigation tables, licence boxes, images, footnote markers and footnote sections are dropped,
so nothing Wikisource contributors wrote is kept. A single page is cut into chapters at its top
heading level; a work spread over subpages gets one chapter per subpage (the index page is skipped).
"""
import json, re, sys, warnings
from bs4 import BeautifulSoup, Tag, NavigableString, XMLParsedAsHTMLWarning
warnings.filterwarnings("ignore", category=XMLParsedAsHTMLWarning)
sys.path.insert(0, __import__("os").path.dirname(__file__))
from mdtools import inline, tidy_paragraph, split_long

DROP_SELECTORS = ["#interProject", ".interProject", ".ws-noexport", ".wst-header", "#headertemplate", ".headertemplate", "table", "style",
    "link", "sup.reference", ".reference", "ol.references", ".mw-references-wrap", "#textquality",
    ".noprint", ".mw-editsection", "#ws-data", ".ws-pagenum", ".pagenum", ".PageNumber", ".numeropagina", "figure", "img", ".mw-empty-elt",
    ".thumb", ".gallery", ".navbox", ".metadata", ".licenseContainer", ".licence", ".mw-heading .mw-editsection",
    "script", ".catlinks", "#toc", ".toc", ".ws-summary", ".prp-pages-output > .pagetext-link", ".mw-cite-backlink",
    # Russian Wikisource's typo-fix template keeps the misprint in a tooltip ("Исправлена опечатка: …"):
    # the corrected word is the text (18 Dec 2026).
    ".errortiptext"]
NOTE_HEADINGS = re.compile(r"^(note|note de subsol|referințe|referinte|bibliografie|notes|references|footnotes|"
                           r"fodnoter|noter|anmärkningar|noter och kommentarer|kilder|källor|vezi și|примечания|комментарии|сноски|"
                           r"przypisy|uwagi|altri progetti|voci correlate|autres projets|articles connexes|andere projekte|otros proyectos|outros projetos|andere projecten|anmerkungen|fußnoten|fussnoten|einzelnachweise|notas|nota|noten|voetnoten|"
                           r"aantekeningen|notes de l'éditeur|commentaires|см\. также|ссылки|декламация|zobacz też|linki zewnętrzne|"
                           r"voir aussi|liens externes|siehe auch|weblinks|véase también|enlaces externos|vedi anche|"
                           r"collegamenti esterni|ver também|ligações externas|zie ook|externe links)(?!\w)", re.I)
# Prologues and epilogues stay chapters of their own (Robert, 30 Nov 2026: the site shows them as their own kind of chapter).
PROLOGUE_OR_EPILOGUE = re.compile(r"^\W*(prolog|prologue|prólogo|prologo|proloog|пролог|epilog|epilogue|épilogue|epílogo|epilogo|epiloog|эпилог|epilogul|prologul)\b", re.I)
CAST_LIST = re.compile(r"^(personaj|persoane|persoanele|personajele|personer|personerne|personene|personerna|dramatis)", re.I)
HEADINGS = ["h1", "h2", "h3", "h4", "h5", "h6"]

# Tables that are the site's own furniture, never the work's text.
FURNITURE_TABLE = re.compile(r"nav|header|infobox|metadata|toc(?!colours)|footer|ws-|prettytable|wikitable|sisterproject", re.I)


def is_layout_table(table):
    """True for a table used only to lay out the work's own text (1 Dec 2026, word-for-word check).

    German and Spanish Wikisource set verse in two columns and plays in tables (*Max und
    Moritz* lost every right-hand couplet). Tables were dropped as navigation, so such a table
    is now opened up like a verse table when it is not the site's furniture (a navigation,
    header or data table), holds at least twelve words and is not mostly links (a contents list).
    """
    marks = " ".join(table.get("class", [])) + " " + (table.get("id") or "")
    if FURNITURE_TABLE.search(marks) or table.find_parent(class_=FURNITURE_TABLE):
        return False
    text = table.get_text(" ", strip=True)
    # A table of one cell sets a short quotation apart (the couplet Lebedev quotes in The Idiot,
    # 1 Dec 2026), so any length counts; a bigger table needs twelve words to be the book's text.
    one_cell = len(table.find_all(["td", "th"])) == 1
    # A play set one speech per table ("efraim | ¿Què hi ha?") is short but all text; a short
    # table is dropped only when it holds a link (a "previous / next" row), 1 Dec 2026: Catalan
    # plays lost every line under twelve words.
    if not text or (len(text.split()) < 12 and not one_cell and table.find("a")):
        return False
    return is_mostly_text(table)


def is_mostly_text(table):
    """True when less than half of a table's text is links (a contents list is mostly links)."""
    text = table.get_text(" ", strip=True)
    linked = sum(len(link.get_text(" ", strip=True)) for link in table.find_all("a"))
    return linked < 0.5 * len(text)


def unwrap_verse_tables(soup):
    """Swedish Wikisource sets many poems in a layout table (class "dikttabell"), sometimes
    with the verse in one cell and a translation or melody note in another. Tables are
    otherwise dropped as navigation, so a table that holds verse becomes plain divs first:
    each cell in reading order, so the poem survives."""
    for table in soup.find_all("table"):
        classes = " ".join(table.get("class", []))
        # A table inside a poem block holds its verse (Malombra's two-line song, 1 Dec 2026).
        in_poem = table.find_parent(class_="poem") is not None
        # A small table inside a layout table already opened up holds the next lines of the same
        # verse (Max und Moritz: "Eben geht mit einem Teller / Witwe Bolte in den Keller," in a
        # two-cell table of its own, 1 Dec 2026), unless it is mostly links.
        in_opened = (table.find_parent(attrs={"data-opened-table": "1"}) is not None and is_mostly_text(table)
                     and not FURNITURE_TABLE.search(classes + " " + (table.get("id") or "")))
        if "dikt" not in classes and not in_poem and not in_opened and not table.select(".poem") and not is_layout_table(table):
            continue
        holder = soup.new_tag("div")
        holder["data-opened-table"] = "1"
        # Only this table's own cells: a cell holding a nested table keeps its whole content
        # (a page laid out in one big table holds the verse beside small nested tables, and
        # skipping that cell lost whole chapters). Nested tables are unwrapped or dropped later.
        for cell in table.find_all(["td", "th"]):
            if cell.find_parent("table") is not table:
                continue
            block = soup.new_tag("div")
            for child in list(cell.children):
                block.append(child.extract())
            holder.append(block)
        table.replace_with(holder)

def drop_line_numbers(soup):
    """Verse line numbers ("5", "10", "30") printed beside a poem are the editor's, not the
    author's: a span holding only a number, floated to the margin or carrying the number as
    its id (pl.wikisource), is dropped so the number doesn't start a line of the poem."""
    for span in soup.find_all("span"):
        number = span.get_text().replace("\xa0", " ").strip()
        if not number.isdigit():
            continue
        style = span.get("style", "").replace(" ", "").lower()
        classes = span.get("class") or []
        span_id = span.get("id") or ""
        # ru.wikisource marks them <span class="linenum" id="line10">, the others float them.
        if ("float:right" in style or "float:left" in style or span_id == number
                or "linenum" in classes or span_id == "line" + number
                # it.wikisource: <span class="numeroriga" id="riga16">16</span> (27 Nov 2026).
                or "numeroriga" in classes or span_id == "riga" + number
                # en.wikisource: <span class="wst-pline wst-pline-r">10</span> (27 Dec 2026).
                or "wst-pline" in classes):
            span.decompose()
    # Krylov's fables on ru.wikisource: "<br /><small>10</small>" opens a line with its number.
    for small in soup.find_all("small"):
        number = small.get_text().replace("\xa0", " ").strip()
        before = small.find_previous_sibling()
        if number.isdigit() and int(number) % 5 == 0 and (before is None or before.name == "br"):
            small.decompose()

FOOTNOTE_MARK = re.compile(r"^[\[(]?([0-9]+|[*†‡§]+)[\])]?$")


def drop_footnote_marks(soup):
    """Drop superscripts that are footnote markers, keep the ones that are the author's words.

    A raised "1", "[2]" or "*", or one that links to a note on the page, is a marker for a note
    the editor or Wikisource added. Other raised text is part of the book: French "M^me^",
    "M^lle^" and "1^er^" lost their endings when every superscript was dropped (Madame Bovary
    read "M Bovary"; word-for-word check, 1 Dec 2026), so those letters now stay in the line.
    """
    for sup in soup.find_all("sup"):
        text = sup.get_text().replace("\xa0", " ").strip()
        links_to_note = any((link.get("href") or "").startswith("#") for link in sup.find_all("a"))
        if links_to_note or not text or FOOTNOTE_MARK.match(text):
            close_space_before(sup)
            sup.decompose()


def close_space_before(sup):
    """A mark that goes takes with it the space the page set before it, when a comma or a full stop follows
    ("pasadas» [1]." is "pasadas»."; España en 1492, coordinator 1 Jan 2027). Other signs keep their space
    (French sets one before ; : ! ? and inside « »)."""
    after = sup.next_sibling
    while after is not None and not isinstance(after, NavigableString):
        if getattr(after, "name", None) == "sup" and not after.get_text().strip(): after = after.next_sibling; continue
        after = None
    if not (isinstance(after, NavigableString) and re.match(r"[,.](?!\.)", str(after))):
        return
    before = sup.previous_sibling
    if isinstance(before, NavigableString) and str(before).rstrip(" \u00a0") != str(before) and str(before).strip():
        before.replace_with(NavigableString(str(before).rstrip(" \u00a0")))


DROP_INITIAL = re.compile(r"dropinitial|drop-initial|lettrine|initial", re.I)


def join_drop_initials(soup):
    """Join a book's big first letter to the rest of its word (word-for-word check, 1 Dec 2026).

    fr.wikisource sets a chapter's first letter as a large floated letter in its own span,
    often with a space after it ("N " + "ous étions"), which printed as "N ous". The letter is
    kept, with the space taken off, so the word reads "Nous" as the author wrote it.
    """
    for span in soup.find_all(["span", "div"], class_=DROP_INITIAL):
        letter = span.get_text().replace("\xa0", " ").strip()
        span.replace_with(NavigableString(letter))


# Letter-spaced type (German Sperrsatz, Russian разрядка, Italian title lines): the letters of a word
# one space apart, the words themselves two or more spaces apart.
SPACED_WORD = re.compile(r"(?<!\w)[^\W\d_](?:[ \xa0][^\W\d_]){3,}(?!\w)")


def join_spaced_letters(soup):
    """Set letter-spaced words as plain words (word-for-word check, 1 Dec 2026).

    A printer spaced out letters for emphasis ("der S t r u w w e l p e t e r"); on the page that
    is formatting, not words, and it printed as a row of one-letter words. Each run of four or more
    single letters one space apart becomes one word; a wider gap still separates the words.
    """
    for text in soup.find_all(string=SPACED_WORD):
        if text.find_parent(["script", "style"]):
            continue
        text.replace_with(NavigableString(SPACED_WORD.sub(lambda match: joined_if_spaced(match, text), text)))


def joined_if_spaced(match, text):
    """The run of letters joined, when it reads as letter-spaced type rather than short words.

    Short words can also stand in a row ("de p y p y w y se", a spelled-out joke in Clarín), so a
    run is joined only when it is in capitals, or when a wider gap, a line edge or punctuation
    stands on at least one side of it: letter-spaced type is set apart from its neighbours.
    """
    run = match.group(0)
    before = text[:match.start()]
    after = text[match.end():]
    apart_before = before == "" or re.search(r"(\s\s|[^\w\s]\s?)$", before.replace("\xa0", " "))
    apart_after = after == "" or re.match(r"(\s\s|\s?[^\w\s])", after.replace("\xa0", " "))
    if run.replace(" ", "").replace("\xa0", "").isupper() or apart_before or apart_after:
        return re.sub(r"[ \xa0]", "", run)
    return run


# display:none too: pl.wikisource prints a misprint and its correction side by side, the misprint
# hidden ("rapirem" hidden, "rapierem" shown), and both were kept as "rapiremrapierem" in about a
# hundred Polish books until 1 Dec 2026 (live check).
HIDDEN_STYLE = re.compile(r"(^|;)(visibility:hidden|color:transparent|display:none)")


def drop_hidden_text(soup):
    """Text a page hides is not the author's text: fr.wikisource staggers a broken verse line
    by repeating its first half in a hidden span (Mallarmé's Faune: "Je tiens la reine !" /
    "[Je tiens la reine !] Ô sûr châtiment…"), and the {{phantom}} templates pad lines the same
    way. Spans styled invisible or transparent are dropped, so no words are printed twice."""
    for node in soup.find_all(style=True):
        if node.decomposed:  # inside a hidden node already dropped
            continue
        style = node.get("style", "").replace(" ", "").lower()
        # A property of its own, never "background-color:transparent" (ru.wikisource sets
        # whole poems on a transparent background; that text is shown).
        if HIDDEN_STYLE.search(style):
            node.decompose()

def drop_editing_notes(soup):
    """German Wikisource's box of editing rules ("Als Grundlage dienen die Editionsrichtlinien ...",
    "Gesperrter Text wird kursiv wiedergegeben") is the editors', not the author's. Since verse in
    tables is kept (1 Dec 2026), the box came through into the text, so it is removed here."""
    for table in soup.find_all("table"):
        if "Editionsrichtlinien" in table.get_text(" "):
            table.decompose()

# A footnote the page itself marks as the author's own ("Прим. автора", "Note de l'auteur",
# "Anmerkung des Verfassers"...) stays with the text: our rule is that the author's notes stay
# (coordinator, 27 Dec 2026). Every other footnote (an editor's, a translator's, a volunteer's,
# or one with no sign of who wrote it) still goes: in doubt a note stays out.
AUTHOR_NOTE = re.compile(
    r"прим(ечание|еч)?\.?\s*(автора|авт\.?)(?!\w)|авторское примечание|примітка автора|прим\.\s*авт|"
    r"note de l['’]auteur|\(\s*n\.\s*d\.\s*a\.\s*\)|author['’]s note|nota (del|dell['’]) ?autore|nota del autor|"
    r"nota do autor|nota autorului|anm(erkung)?\.?\s*d(es)?\.?\s*(verf(assers)?|autors|dichters)\b|forfatterens anm|"
    r"författarens anm|przyp(is)?\.?\s*aut(ora)?\b|uwaga autora|noot van de (schrijver|auteur)|σημείωση του συγγραφέα|"
    r"作者(原)?注|著者注|"
    # widened (coordinator, 1 Jan 2027): short signs of the author's or the translator's own note
    r"\(\s*n\.\s*(del|d\.|de l['’]|do|da)?\s*[at]\.\s*\)|\bn\.\s*del\s*[at]\.|\bn\.\s*d\.\s*[at]\.(?=\W*$)|"
    r"\(\s*n\.\s*(tr|trad|aut)\.\s*\)|note du traducteur|nota del traductor|nota do tradutor|nota del traduttore|"
    r"nota traducătorului|translator['’]s note|anm(erkung)?\.?\s*d(es)?\.?\s*übers(etzers)?\b|"
    r"прим(ечание|еч)?\.?\s*перев(одчика|\.)?|примітка перекладача|przyp(is)?\.?\s*tłum(acza)?\b|uwaga tłumacza|"
    r"مترجم|原注|自注|譯者注|译者注|訳注|\bd\.\s*(vf|verf|übers)\.(?=\W*$)", re.I)
NOTES_LOG = []  # (kept, note text) for every footnote seen: the build reports what was kept and left out


def keep_author_footnotes(soup):
    """Put the author's own footnotes back: the mark stays in the text as "[1]" and the note
    follows the paragraph that carries it, as "[1] text" (the decnotes layout, 25 Dec 2026). The mark
    carries a word joiner until build_eu has dropped the other marks, so it is not taken for one."""
    notes = {}
    for li in soup.select("ol.references > li[id]"):
        text_node = li.select_one(".reference-text") or li
        notes[li["id"]] = text_node
    if not notes:
        return
    number = 0
    for sup in soup.select("sup.reference"):
        link = sup.find("a", href=True)
        target = link["href"].split("#", 1)[-1] if link else ""
        note = notes.get(target)
        if note is None:
            continue
        text = " ".join(note.get_text(" ").split())
        kept = bool(AUTHOR_NOTE.search(text) or AUTHOR_NOTE.search(sup.get_text(" ")))
        NOTES_LOG.append((kept, text))
        if not kept:
            continue
        number += 1
        block = sup.find_parent(["p", "dd", "li"]) or sup.find_parent(class_="poem") or sup.parent
        sup.replace_with(NavigableString(f"[\u2060{number}]"))
        paragraph = soup.new_tag("p")
        paragraph.string = f"[\u2060{number}] {text}"
        anchor = block
        while anchor.next_sibling is not None and getattr(anchor.next_sibling, "get", lambda *_: None)("data-author-note"):
            anchor = anchor.next_sibling
        paragraph["data-author-note"] = "1"
        anchor.insert_after(paragraph)


def clean(html):
    soup = BeautifulSoup(html, "lxml")
    keep_author_footnotes(soup)
    drop_editing_notes(soup)
    drop_hidden_text(soup)
    join_drop_initials(soup)
    join_spaced_letters(soup)
    unwrap_verse_tables(soup)
    drop_line_numbers(soup)
    drop_footnote_marks(soup)
    mark_paragraph_indents(soup)
    for selector in DROP_SELECTORS:
        for node in soup.select(selector): node.decompose()
    return soup

# Polish Wikisource sets a whole-text page's paragraphs as lines, each opening with an indent
# span ("<br><span class=_tb> </span>Jasna smuga…"). Each such span starts a paragraph; it
# becomes this mark, and page_items() cuts the block there (Trędowata, 1 Dec 2026).
PARAGRAPH_MARK = "\ue000"  # a private-use character: never in a book, and not whitespace (\\s+ would eat it)

def mark_paragraph_indents(soup):
    """Turn each prose paragraph-indent span into PARAGRAPH_MARK (verse keeps its indents)."""
    for span in soup.select("span._tb"):
        if span.find_parent(class_="poem") is None:
            span.replace_with(NavigableString(PARAGRAPH_MARK))

def split_marked_paragraphs(items):
    """Cut blocks at PARAGRAPH_MARK into one block per paragraph, line breaks at the cut removed."""
    out = []
    for item in items:
        if item[0] != "block" or PARAGRAPH_MARK not in item[1]:
            out.append(item); continue
        for piece in item[1].split(PARAGRAPH_MARK):
            piece = re.sub(r"^(?:\s*  \n)+|(?:  \n\s*)+$", "", piece).strip()
            if piece: out.append(("block", piece))
    return out

def poem_blocks(div):
    """A <div class=poem>: stanzas are <p> (or <br><br> runs); each line ends with a line break."""
    # A play in verse puts each speaker's name in its own <div> inside the poem (Le Misanthrope):
    # the name ends its line, in bold, or "Alceste" ran into his words ("AlcesteNe me parlez pas",
    # 1 Dec 2026).
    holder = BeautifulSoup("<br/>", "lxml")
    for inner in div.find_all("div"):
        for speaker in inner.find_all("span", class_="personnage"):
            speaker.name = "b"
        inner.insert_after(holder.new_tag("br"))
    text = inline(div)
    stanzas = re.split(r"(?:\s*  \n\s*){2,}|\n\s*\n", text)
    out = []
    for stanza in stanzas:
        lines = [line.strip() for line in re.split(r"  \n|\n", stanza)]
        lines = [l for l in lines if l]
        if lines: out.append("  \n".join(lines))
    return out

def heading_text(node):
    """A heading's words, without a footnote number stuck to the last word ("Апрель1")."""
    text = " ".join(node.get_text(" ").split())
    return re.sub(r"(?<=[^\W\d_])\d{1,2}$", "", text)

# Tags that start a new paragraph. Anything else (a styled name, italics, a link) is part of the
# sentence around it, so a run of them with the plain text beside them stays one paragraph. Without
# this, a stage direction such as "Входят <span>Варя</span> и <span>Яша</span>." fell apart into
# five paragraphs (book-by-book check, 27 Nov 2026).
BLOCK_TAGS = set(HEADINGS) | {"p", "div", "section", "center", "blockquote", "ul", "ol", "dl", "hr", "table",
    "main", "article", "body", "html", "pre", "figure"}

# A row of links to a work's parts ("I • II • III • Примечания"): Wikisource navigation.
NAVIGATION_LINE = re.compile(r"^[^•|·\n]{1,30}(?:\s*[•|·]\s*[^•|·\n]{1,30}){2,}$")
# Only short lines can be a navigation row; testing a long paragraph made the pattern backtrack for
# minutes on a novel set as one page (Le Rouge et le Noir, 27 Nov 2026).
NAVIGATION_LINE_MAX = 400

def is_inline(child):
    """True for text and for an inline tag that holds no paragraph of its own."""
    if isinstance(child, NavigableString):
        return child.__class__.__name__ not in ("Comment", "Doctype")
    if not isinstance(child, Tag) or child.name in BLOCK_TAGS: return False
    if "poem" in child.get("class", []): return False
    return not child.find(list(BLOCK_TAGS))

def flush_run(run, items):
    """Turn a run of inline siblings into paragraphs; two line breaks in a row end a paragraph."""
    holder = BeautifulSoup("<div></div>", "lxml").div
    for node in run: holder.append(node.__copy__() if isinstance(node, Tag) else NavigableString(str(node)))
    for piece in re.split(r"(?:  \n\s*){2,}", inline(holder)):
        text = tidy_paragraph(piece)
        if text and not (len(text) <= NAVIGATION_LINE_MAX and NAVIGATION_LINE.match(text)): items.append(("block", text))
    run.clear()

def roman(number):
    out = ""
    for value, sign in ((1000, "M"), (900, "CM"), (500, "D"), (400, "CD"), (100, "C"), (90, "XC"), (50, "L"),
                        (40, "XL"), (10, "X"), (9, "IX"), (5, "V"), (4, "IV"), (1, "I")):
        while number >= value: out += sign; number -= value
    return out

def list_marks(listing):
    """The numbers a reader sees before the items of a numbered list ("1\\. "), or "" for each item.

    Until 19 Dec 2026 they were lost: the number is not in the text, the browser draws it.
    Lists of footnotes and one-item lists (a stray "#" in the wiki text) get none.
    """
    points = listing.find_all("li", recursive=False)
    style = (listing.get("style") or "") + " " + " ".join(listing.get("class", []))
    if listing.name != "ol" or "references" in style or len(points) < 2 or re.search(r"list-style(-type)?:\s*none", style):
        return [""] * len(points)
    kind = listing.get("type") or {"lower-alpha": "a", "lower-latin": "a", "upper-alpha": "A", "upper-latin": "A",
        "lower-roman": "i", "upper-roman": "I"}.get((re.search(r"(?:lower|upper)-(?:alpha|latin|roman)", style) or [""])[0], "1")
    number = int(listing["start"]) if re.fullmatch(r"-?\d+", listing.get("start") or "") else 1
    marks = []
    for li in points:
        if re.fullmatch(r"\d+", li.get("value") or ""): number = int(li["value"])
        if kind in "aA" and 0 < number < 27: mark = chr((97 if kind == "a" else 65) + number - 1)
        elif kind in "iI" and number > 0: mark = roman(number).lower() if kind == "i" else roman(number)
        else: mark = str(number)
        marks.append(mark + "\\. "); number += 1
    return marks

def walk(node, items):
    """Flatten the content into ('heading', level, text) and ('block', markdown) items in order."""
    run = []
    for child in list(node.children):
        if is_inline(child):
            run.append(child); continue
        if run: flush_run(run, items)
        if not isinstance(child, Tag): continue
        name, classes = child.name, child.get("class", [])
        if name in HEADINGS:
            items.append(("heading", int(name[1]), heading_text(child))); continue
        if name == "div" and "mw-heading" in classes:
            heading = child.find(HEADINGS)
            if heading: items.append(("heading", int(heading.name[1]), heading_text(heading)))
            continue
        if "poem" in classes:
            items.extend(("block", b) for b in poem_blocks(child)); continue
        if name == "p":
            text = tidy_paragraph(inline(child))
            if text: items.append(("block", text))
        elif name == "hr":
            items.append(("block", "* * *"))
        elif name in ("ul", "ol"):
            marks = list_marks(child)
            for li, mark in zip(child.find_all("li", recursive=False), marks):
                text = tidy_paragraph(inline(li))
                if text: items.append(("block", mark + text if mark and not re.match(r"[\W_]*\d", text) else text))
        elif name in ("dl",):
            definition_list_blocks(child, items)
        else:
            # A container (div, center, blockquote, or an inline tag holding paragraphs): look inside.
            walk(child, items)
    if run: flush_run(run, items)
    return items

def definition_list_blocks(definition_list, items):
    """Add the lines of a <dl> (Wikisource's indented verse and speeches) to items, in reading order.

    A <dd> often holds its own line and then a nested <dl> with the indented next line
    ("Tous les matins, quand je m'lève, / <dl><dd>J'ai l'cœur sens sus d'sous ;</dd></dl>").
    Both are the book's words, so the dd's own text is kept before the nested list is read.
    Until 1 Dec 2026 such a dd was skipped whole, which lost every other line of the songs in
    L'Assommoir and of verse set this way in many books (live check, 1 Dec 2026).
    """
    for part in definition_list.find_all(["dt", "dd"], recursive=False):
        run = []
        for child in list(part.children):
            if is_inline(child):
                run.append(child); continue
            if run: flush_dl_run(run, part.name, items)
            if isinstance(child, Tag) and child.name == "dl":
                definition_list_blocks(child, items)
            elif isinstance(child, Tag):
                walk(BeautifulSoup(f"<div>{child}</div>", "lxml").div, items)
        if run: flush_dl_run(run, part.name, items)

def flush_dl_run(run, tag_name, items):
    """Turn the inline text of one dt or dd into a block (a dt, a speaker's name, in bold)."""
    holder = BeautifulSoup("<div></div>", "lxml").div
    for node in run: holder.append(node.__copy__() if isinstance(node, Tag) else NavigableString(str(node)))
    text = tidy_paragraph(inline(holder))
    if text: items.append(("block", f"**{text}**" if tag_name == "dt" else text))
    run.clear()

def inline_text(text):
    from mdtools import escape_text
    return escape_text(re.sub(r"\s+", " ", text))

def merge_loose(items):
    """Join runs of short loose fragments (text split around <br> outside <p>) into paragraphs."""
    return [i for i in items if i[0] == "heading" or i[1].strip()]

def without_second_copy(items):
    """A page that holds the whole work twice (Unamuno's La tía Tula, 1 Dec 2026) keeps the first copy.

    The second copy starts where a long paragraph repeats an earlier one and the next ten long
    paragraphs repeat it in the same order; the cut goes back over the short lines (the title,
    the author) that repeat just before it.
    """
    # Only paragraphs of real words count: a cast list's dot leaders (". . . . .") repeat on every
    # line and once cut Baró's La tramontana down to its title page (1 Dec 2026).
    long_blocks = [(index, item[1]) for index, item in enumerate(items)
                   if item[0] == "block" and len(item[1]) > 200 and len(re.findall(r"[^\W\d_]{2,}", item[1])) >= 30]
    first_seen = {}
    for position, (index, text) in enumerate(long_blocks):
        if text in first_seen:
            earlier = first_seen[text]
            following = long_blocks[position:position + 11]
            expected = long_blocks[earlier:earlier + 11]
            if len(following) == 11 and [t for _, t in following] == [t for _, t in expected]:
                cut, back = index, long_blocks[earlier][0]
                while back > 0 and cut > back and items[cut - 1] == items[back - 1]:
                    cut, back = cut - 1, back - 1
                # The second copy may open with a slightly different prologue: when the page's
                # first line (the author, the title) comes again shortly before, cut there.
                for earlier_line in range(cut - 1, max(cut - 60, 0), -1):
                    if items[earlier_line] == items[0]:
                        cut = earlier_line
                        break
                return items[:cut]
        first_seen.setdefault(text, position)
    return items


def page_items(html, author_notes=False):
    soup = clean(html)
    root = soup.select_one(".mw-parser-output") or soup.body
    # A page re-rendered in pieces (repair_ws.py) can close its first block early in the parser:
    # then the block holds a sliver of the page (Juliette vol. 4, 1,700 of 70,000 words, 17 Dec 2026).
    if root is not soup.body and soup.body is not None and \
            len(root.get_text(" ").split()) < 0.5 * len(soup.body.get_text(" ").split()):
        root = soup.body
    items = without_second_copy(split_marked_paragraphs(merge_loose(walk(root, []))))
    # German Wikisource opens a work with its editors' introduction and editing notes, then a
    # heading "Text" where the author's words begin (Emilia Galotti, 1 Dec 2026): everything
    # before that heading is the editors', so it goes, with the heading itself.
    for index, item in enumerate(items):
        if item[0] == "heading" and item[2].strip().lower() == "text":
            items = items[index + 1:]
            break
    # A page a person found is the author's own notes (Hugo's "NOTE." after Ruy Blas,
    # live-additions.csv) is kept whole: its own heading is not the start of footnotes.
    if author_notes:
        return items
    # Stop at the first notes/references heading.
    for index, item in enumerate(items):
        if item[0] == "heading" and NOTE_HEADINGS.match(item[2]):
            return items[:index]
    return items

def chapters_from_items(items, fallback_title):
    levels = [i[1] for i in items if i[0] == "heading"]
    top = min(levels) if levels else None
    chapters, title, blocks = [], fallback_title, []
    for item in items:
        if item[0] == "heading" and item[1] == top:
            if blocks: chapters.append((title, "\n\n".join(blocks)))
            title, blocks = item[2] or fallback_title, []
        elif item[0] == "heading":
            blocks.append(f"### {item[2]}" if item[2] else "")
        else:
            blocks.append(item[1])
    if blocks: chapters.append((title, "\n\n".join(b for b in blocks if b)))
    # A short opening before the first heading (a motto, a dedication) joins the first chapter.
    # A prologue is never joined: when the opening starts with the word "Prologue" (in any language), it stays a chapter named after it.
    opening_is_prologue = bool(chapters) and chapters[0][0] == fallback_title and bool(PROLOGUE_OR_EPILOGUE.match(chapters[0][1].lstrip("#* ")))
    if len(chapters) > 1 and opening_is_prologue:
        first_line, _, rest = chapters[0][1].lstrip("#* ").partition("\n")
        chapters[0] = (first_line.strip(" *#"), rest.strip() or chapters[0][1])
    if len(chapters) > 1 and not opening_is_prologue and chapters[0][0] == fallback_title and len(chapters[0][1]) < 1500:
        chapters[1] = (chapters[1][0], chapters[0][1] + "\n\n" + chapters[1][1]); chapters.pop(0)
    # A play's cast list ("Personajele") goes at the top of the first act, under its own small heading.
    if len(chapters) > 1 and CAST_LIST.match(chapters[0][0]) and len(chapters[0][1]) < 5000:
        chapters[1] = (chapters[1][0], f"### {chapters[0][0]}\n\n{chapters[0][1]}\n\n* * *\n\n{chapters[1][1]}"); chapters.pop(0)
    # One chapter only: it takes the work's title.
    if len(chapters) == 1:
        chapters[0] = (fallback_title, (f"### {chapters[0][0]}\n\n" if CAST_LIST.match(chapters[0][0]) else "") + chapters[0][1])
    return chapters

# Subpages written by editors, not the author: notes, commentaries, editors' introductions (27 Nov 2026).
EDITOR_PAGES = re.compile(r"^(примечани|комментари|сноски|от редакц|вступительная статья|przypisy|wstęp\b|"
                          r"od wydawcy|przedmowa wydawcy|einleitung|anmerkungen|nachwort des herausgebers|"
                          r"introduction|notes|notice|avertissement de l'éditeur|introducción|notas|nota del editor|"
                          r"introduzione|note|nota dell'editore|introdução|notas do editor|pref[aá]cio do editor|inleiding|aantekeningen|"
                          r"noten|index|inhalt|spis treści|содержание|оглавление|table des matières|índice|indice)", re.I)

def is_index_page(sub, all_titles, items):
    """A subpage that only lists its own subpages (Том I), which are fetched on their own."""
    has_children = any(t.startswith(sub["title"] + "/") for t in all_titles)
    text = sum(len(i[1]) for i in items if i[0] == "block")
    return has_children and text < 4000


# A page named for the printing it copies, not for a part of the work.
EDITION_NAME = re.compile(r"^(Édition|Edition|Edizione|Edición|Edição|Ausgabe|Editie|Wydanie)\b", re.I)

# A site line that is no part of the author's text: the licence and a failed template's error.
SITE_LINE = re.compile(r"(Errore Lua|Lua error|Помилка Lua|Chyba Lua|јавном власништву|суспільному надбанні|"
                       r"public domain|domaine public|pubblico dominio)", re.I)


def parent_page_text(sub, all_titles, items):
    """The author's own words on a page that also lists its parts, or nothing.

    A page such as "Decameron/Giornata seconda" lists its ten tales and also holds Boccaccio's
    frame between two days; "Una partita a scacchi/Atto unico" holds the stage setting. Until
    1 Dec 2026 any such page was skipped as a contents list and those words were lost.
    The blocks naming a part and the site's lines go; what is left counts only when one block is
    a sentence of fifteen words or more (a bare list of titles has no punctuation).
    Returns: the items to keep (possibly empty).
    """
    children = {t.split("/")[-1].strip().lower() for t in all_titles if t.startswith(sub["title"] + "/")}
    kept = []
    for item in items:
        text = (item[1] if item[0] == "block" else item[2]).strip(" *#").lower()
        # A part's name, a line naming an editor's page ("Notice de l'éditeur…") or a site line.
        if text in children or EDITOR_PAGES.match(text) or (item[0] == "block" and SITE_LINE.search(item[1])):
            continue
        kept.append(item)
    has_sentence = any(i[0] == "block" and len(i[1].split()) >= 15 and re.search(r"[.,;:!?]", i[1]) for i in kept)
    return kept if has_sentence else []

VOLUME_TITLES = re.compile(r"^(tom|volume|vol\.|band|tome|tomo|deel|том|часть)\s+[\divxlc]+\b", re.I)

def is_volume_title_page(sub, items):
    """A volume's title page ("Tom I": the printer, the year, the subscribers' list) holds no
    text of the author's; a short subpage named only for its volume is skipped."""
    name = sub["title"].split("/")[-1].strip()
    letters = sum(len(re.sub(r"\W", "", i[1])) for i in items if i[0] == "block")
    return bool(VOLUME_TITLES.match(name)) and letters < 400

def main_page_opening(html, all_titles):
    """The author's own text on a work's main page, above the list of its parts.

    The page starts with the printed title page (short lines: the title, "in sieben
    Streichen", the year), then may hold an opening such as Busch's "Vorwort". The title page
    is skipped up to the first block of eight words or more; a short bold line just before it
    is the opening's heading. Blocks that only name a part (the contents list) are dropped.
    Returns: a list with one (title, body) chapter, or nothing.
    """
    part_names = {title.split("/")[-1].strip().lower() for title in all_titles}
    blocks = [item[1] for item in page_items(html) if item[0] == "block"]
    blocks = [b for b in blocks if re.sub(r"[*\\\[\]]", "", b).strip().lower() not in part_names]
    blocks = [b for b in blocks if not re.fullmatch(r"\\\[\*\*[\dIVXLC]+\*\*\\\]", b.strip())]
    first = next((i for i, b in enumerate(blocks) if len(b.split()) >= 8), None)
    if first is None:
        # Only short lines: a dedication set line by line (Vallès' "À tous ceux…") or a cast list
        # (Lermontov's Masquerade). They are kept whole for a person to place through
        # live-additions.csv, since nothing on the page tells them from a list of parts.
        first = 0
    if sum(len(b.split()) for b in blocks[first:]) < 20:
        return []
    heading = blocks[first - 1] if first > 0 and re.fullmatch(r"\*\*[^*]{1,60}\*\*", blocks[first - 1].strip()) else None
    title = heading.strip("* ") if heading else "Vorwort"
    return [(title, "\n\n".join(blocks[first:]))]


def in_reading_order(subpages):
    """Subpages with each page's own subpages right after it (1 Dec 2026, word-for-word check).

    The fetcher lists a work's pages level by level: every "Giornata" of the Decameron, then the
    "Conclusione dell'autore", and only then each day's tales, so the conclusion came second.
    A page's children now follow it, in the order the fetcher found them.
    """
    titles = [s["title"] for s in subpages]
    def parent_of(title):
        # The nearest other subpage whose title is this one's path prefix.
        best = None
        for other in titles:
            if other != title and title.startswith(other + "/") and (best is None or len(other) > len(best)):
                best = other
        return best
    children = {}
    for page in subpages:
        children.setdefault(parent_of(page["title"]), []).append(page)
    ordered = []
    def visit(parent):
        for page in children.get(parent, []):
            ordered.append(page)
            visit(page["title"])
    visit(None)
    return ordered


def page_title(sub, all_titles, root):
    """A chapter's title from its page name: the last part, or the path below the work when that
    last part repeats ("Giornata prima, Novella prima", not ten chapters called "Novella prima")."""
    last = sub["title"].split("/")[-1].strip()
    if sum(1 for t in all_titles if t.split("/")[-1].strip() == last) > 1:
        below = sub["title"][len(root) + 1:] if root and sub["title"].startswith(root + "/") else sub["title"].split("/", 1)[-1]
        return ", ".join(part.strip() for part in below.split("/"))
    return last


def convert(record, work_title, part_word="partea"):
    chapters = []
    if record.get("subpages"):
        record = {**record, "subpages": in_reading_order(record["subpages"])}
        all_titles = [s["title"] for s in record["subpages"]]
        root = record.get("title", "")
        # The main page can hold the author's own opening (Busch's "Vorwort" to *Max und
        # Moritz*) above the list of its parts; keep it unless the page is only that list.
        if record.get("keep_main_text"):
            chapters.extend(main_page_opening(record.get("html", ""), all_titles))
        for sub in record["subpages"]:
            page_name = sub["title"].split("/")[-1].strip()
            # An editor's page is left out, unless a person found it is the author's own
            # (Manzoni's "Introduzione", live-additions.csv; the rebuild passes its name).
            if EDITOR_PAGES.match(page_name) and page_name not in record.get("keep_pages", ()): continue
            items = page_items(sub["html"], author_notes=page_name in record.get("keep_pages", ()))
            if is_index_page(sub, all_titles, items):
                # Keep the author's words a parts page may hold (parent_page_text), unless a
                # person found them to be an editor's (new-pack-pages.csv, "skip").
                items = parent_page_text(sub, all_titles, items) if page_name not in record.get("skip_pages", ()) else []
                if not items: continue
            if not any(i[0] == "block" for i in items): continue
            if is_volume_title_page(sub, items): continue
            sub_title = re.sub(r"(?<=[^\W\d_])(\d{1,2})$", r" \1", page_title(sub, all_titles, root))
            # A parts page named for its edition ("Édition Louandre, 1910") whose kept words open
            # with their own short heading in capitals ("PERSONNAGES") takes that heading.
            if items and items[0][0] == "block" and EDITION_NAME.match(page_name):
                first_line, _, rest = items[0][1].partition("\n")
                if len(first_line.split()) <= 3 and first_line.strip(" *").isupper():
                    sub_title = first_line.strip(" *").capitalize()
                    items = ([("block", rest.strip())] if rest.strip() else []) + items[1:]
            sub_chapters = chapters_from_items(items, sub_title)
            # A page kept as the author's own notes is one chapter, named by its first heading
            # when it has one ("Notes et éclaircissements"), never split into a chapter per note.
            if page_name in record.get("keep_pages", ()) and len(sub_chapters) > 1:
                first_heading = sub_chapters[0][0] if sub_chapters[0][0] != sub_title else ""
                body = "\n\n".join((f"### {t}\n\n{b}" if t != sub_title and i > 0 else b) for i, (t, b) in enumerate(sub_chapters))
                chapters.append((first_heading.strip(" .") or sub_title, body))
            elif len(sub_chapters) == 1 or sum(len(c[1]) for c in sub_chapters) < 20000:
                body = "\n\n".join((f"### {t}\n\n{b}" if t != sub_title and i > 0 else b) for i, (t, b) in enumerate(sub_chapters))
                chapters.append((sub_title, body))
            else:
                chapters.extend((f"{sub_title}, {t}" if t != sub_title else t, b) for t, b in sub_chapters)
    else:
        chapters = chapters_from_items(page_items(record["html"]), work_title)
    out = []
    for title, body in chapters:
        # A broken template on the source page shows only its name ("Format:Poem"); drop it.
        body = re.sub(r"\n*^Format:\w+$\n*", "\n\n", body, flags=re.M).strip()
        # A template that failed on the source page prints its error ("Errore Lua in Modulo:…").
        body = re.sub(r"^.*(Errore Lua|Lua error|Erreur Lua|Lua-Fehler|Error de Lua|Erro Lua) in [^\n]*$\n?", "", body, flags=re.M)
        # Footnote and nowiki tags typed wrongly in the source show as text: a note's words go with
        # its tags (notes are dropped everywhere else too), a nowiki tag alone.
        body = re.sub(r"\\?<(ref|red)\\?>.*?\\?</ref\\?>", "", body, flags=re.S)
        body = re.sub(r"\\?</?(nowiki|ref|red)\s*/?\\?>", "", body)
        # A line break typed as text in the source ("\\<br"): it was meant as a space.
        body = re.sub(r"\\<br\s*/?\\?>?\s*", " ", body)
        # Unresolved relative links from navigation ("[[../Глава II|Глава II]]") are not text.
        body = re.sub(r"\[\[\.\./[^\]]*\]\]\s*(?:→)?", "", body).strip()
        # A row of stars typed in the source is a scene break, not escaped text.
        body = re.sub(r"^(?:\\\* ?){3}$", "* * *", body, flags=re.M)
        # A <poem> tag typed wrongly in the source shows as text ("\\</poem\\>"); drop it.
        body = re.sub(r"\\?</?\s*poem\s*\\?>", "", body, flags=re.I)
        if body: out.extend(split_long(title[:120], body, part_word))
    return out

def edition_year(record):
    match = re.search(r'id="header-year-text"[^>]*>\s*(\d{4})', record.get("html", ""))
    return int(match.group(1)) if match else None

if __name__ == "__main__":
    record = json.load(open(sys.argv[1]))
    for title, body in convert(record, sys.argv[2]):
        print("=====", title, len(body)); print(body[:int(sys.argv[3]) if len(sys.argv) > 3 else 400])
