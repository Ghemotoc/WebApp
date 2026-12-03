"""Build the Arabic and Persian packs from the Wikisource download, with a word-for-word check (Job 2, 1 Dec 2026).

What it does, per work in work/plan.json:
  1. Takes the raw record from raw/ws/<lang>/<id>.json (tools/fetch_ws.py).
  2. Converts each page separately with the first download's converter (../eu-download/tools/convert_ws.py),
     so each page can be checked on its own: the words of the page as Wikisource shows it, minus the
     site's furniture (the header box, footnote marks and notes, page numbers, pictures, edit links,
     categories), must equal the words that came out. Furniture is counted per kind for the report.
  3. Pages that are only a contents list, or an editor's page, are left out and listed.
  4. Many tiny pages (one poem each) are joined into chapters of about 30,000 characters, each poem
     under its own ### heading (mdtools.group_small); long pages are split (mdtools.split_long).
  5. Chapter kinds from Arabic and Persian titles (مقدمة / مقدمه = introduction, and so on).
  6. Old works (in ../eu-download/out/<lang>.jsonl.gz) keep their text when the page's revision is
     unchanged and their text still passes the word check; otherwise the new text replaces it.
Works that fail a check go to the report's "short" list with the reason, never to the pack.

Who calls it: a person, after tools/fetch_ws.py:
    python3 tools/build_ws.py ar fa
Output: work/built/<lang>.jsonl.gz (before cleaning), work/built/_report_<lang>.json and work/rows.json
(the id -> research row map add_country_blocks.py reads).
What comes next (tools/pack_ws.sh): ../eu-download/tools/clean_packs.py, then add_country_blocks.py,
which write out/<lang>.jsonl.gz.
"""
import difflib
import urllib.parse
import gzip
import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import wsapi_arfa  # noqa: E402,F401  (sets the path to ../eu-download/tools)
import convert_ws  # noqa: E402
import fetch_ws  # noqa: E402  (contents_share: how much of a page is links, tables included)
import build_eu  # noqa: E402
from mdtools import group_small  # noqa: E402
from bs4 import BeautifulSoup  # noqa: E402

HERE = Path(__file__).resolve().parents[1]
EU = HERE.parent / "eu-download"

# Notes and references headings on ar and fa Wikisource: everything after one is editors' matter,
# not the author's text. Added to the converter's European list for this run only.
ARFA_NOTES = (r"حواش|مراجع|المراجع|المصادر|مصادر|هوامش|الهوامش|حواشي|الحواشي|ملاحظات|انظر أيضا|انظر أيضًا|وصلات خارجية|"
              r"منابع|پانویس|پانوشت|یادداشت‌ها|یادداشتها|جستارهای وابسته|پیوند به بیرون|پیوندهای بیرونی|"
              r"توضیحات|منبع")
convert_ws.NOTE_HEADINGS = re.compile(r"^(" + ARFA_NOTES + r"|" + convert_ws.NOTE_HEADINGS.pattern[2:], re.I)
# The converter joins letter-spaced words ("S p a c e d" -> "Spaced"), a European printing habit.
# In Arabic, letters set apart are a word's root ("مادّة خ ل ل"), so they stay as written.
convert_ws.join_spaced_letters = lambda soup: None
NOTES_HEADING_ONLY = re.compile(r"^(" + ARFA_NOTES + r")\s*:?$")

# The site's furniture, by kind: what is removed from a page before its words are counted.
FURNITURE = {
    "header": ["#headertemplate", ".headertemplate", ".wst-header", ".ws-header", ".ws-noexport", ".noprint",
               "#ws-data", "#textquality", ".licenseContainer", ".licence", ".navbox", "#toc", ".toc",
               ".interProject", "#interProject", ".metadata", ".ws-summary"],
    "footnotes": ["sup.reference", ".reference", "ol.references", ".mw-references-wrap", ".mw-cite-backlink"],
    "page_numbers": [".ws-pagenum", ".pagenum", ".PageNumber", ".numeropagina"],
    "pictures": ["img", "figure", ".thumb", ".gallery"],
    "edit_links": [".mw-editsection", ".catlinks", "style", "script", "link", ".mw-empty-elt"],
}

KIND = {"novel": "novel", "novella": "novel", "poetry": "poem", "poem": "poem", "epic": "poem", "play": "play",
        "short stories": "short_story", "children": "novel", "folk tales": "fairy_tale", "essay": "essay"}
CATEGORY_OF_KIND = {"poem": "poetry", "essay": "nonfiction_essays", "play": "plays"}
SOURCE_TITLE = "Wikisource, CC BY-SA 4.0; formatting adapted"

# Chapter kinds from Arabic and Persian titles (the CHAPTER-KINDS list of clean_packs.py has the
# European words). Checked in order; the first match wins.
CHAPTER_KIND = [
    ("preface", r"^(ال)?(ديباجة|دیباچه|ديباچه)"),
    ("foreword", r"^(ال)?(تصدير|توطئة|پیشگفتار|پيشگفتار|سرآغاز)"),
    ("introduction", r"^(ال)?(مقدمة|مقدمه|تمهيد|مدخل|درآمد)"),
    ("afterword", r"^(ال)?(خاتمة|خاتمه|پایان‌سخن|پسگفتار|پس‌گفتار)"),
    ("appendix", r"^(ال)?(ملحق|ملاحق|ذيل|پیوست|ضمیمه)"),
    ("glossary", r"^(ال)?(معجم الألفاظ|فرهنگ واژه|واژه‌نامه)"),
    ("prologue", r"^(ال)?(استهلال|پیش‌درآمد)"),
]


# A word: letters and digits, with the vowel marks and joiners Arabic and Persian write inside words
# (a mark is not a letter to Python, so without this "أَمِنْ" would count as three words).
WORD = re.compile(r"(?:[^\W_]|[\u0300-\u036F\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u200c\u200d])+")


def words(text):
    """The words of a text, without Markdown marks or punctuation."""
    return [token for token in WORD.findall(text) if re.search(r"[^\W_]", token)]


def strip_furniture(html):
    """The page's visible text without the site's furniture; returns (text, {kind: words removed})."""
    soup = BeautifulSoup(html, "lxml")
    convert_ws.drop_hidden_text(soup)
    removed = {}
    # Style sheets and scripts hold no visible words.
    for node in soup.select("style, script, link"):
        node.decompose()
    # Footnote marks ("Damnah¹") and verse line numbers set in the margin: the converter drops them
    # as the editors' (convert_ws.drop_footnote_marks, drop_line_numbers), so they are counted as
    # furniture here too (Job 3, 1 Dec 2026).
    before = len(words(soup.get_text(" ")))
    convert_ws.drop_line_numbers(soup)
    convert_ws.drop_footnote_marks(soup)
    marks = before - len(words(soup.get_text(" ")))
    if marks:
        removed["footnote_marks_and_line_numbers"] = marks
    for kind, selectors in FURNITURE.items():
        for selector in selectors:
            for node in soup.select(selector):
                if node.decomposed:
                    continue
                count = len(words(node.get_text(" ")))
                if count:
                    removed[kind] = removed.get(kind, 0) + count
                node.decompose()
    # Tables the converter drops as the site's (navigation, a contents list); verse and other
    # layout tables are opened up by the converter and stay. Same test as convert_ws.clean().
    convert_ws.unwrap_verse_tables(soup)
    for table in soup.find_all("table"):
        if table.decomposed:
            continue
        count = len(words(table.get_text(" ")))
        if count:
            removed["navigation"] = removed.get("navigation", 0) + count
        table.decompose()
    # Everything from a notes heading to the page's end is editors' matter.
    for heading in soup.find_all(["h1", "h2", "h3", "h4", "h5", "h6"]):
        if heading.decomposed:
            continue
        if NOTES_HEADING_ONLY.match(heading.get_text(" ", strip=True)) or convert_ws.NOTE_HEADINGS.match(heading.get_text(" ", strip=True)):
            after = []
            container = heading.find_parent(class_="mw-heading") or heading
            for sibling in list(container.find_next_siblings()):
                after.append(sibling)
            count = len(words(container.get_text(" "))) + sum(len(words(s.get_text(" "))) for s in after)
            removed["notes"] = removed.get("notes", 0) + count
            for node in after:
                node.decompose()
            container.decompose()
            break
    root = soup.select_one(".mw-parser-output") or soup.body or soup
    # Headings are compared on their own (a heading becomes a chapter title or a ### line, so its
    # place in the text changes with formatting): their text is kept apart, in page order.
    headings = []
    for heading in root.find_all(["h1", "h2", "h3", "h4", "h5", "h6"]):
        if not heading.decomposed:
            headings.append(convert_ws.heading_text(heading))
            heading.decompose()
    removed["_headings"] = headings
    return block_text(root), removed


BLOCKS = ["p", "div", "br", "li", "dd", "dt", "td", "th", "tr", "h1", "h2", "h3", "h4", "h5", "h6", "blockquote", "center", "pre"]


def block_text(root):
    """The text as a reader sees it: a break after each block, none inside a word split by markup
    ("وال<b>صفنة</b>" is one word; get_text(" ") would make it two)."""
    for node in root.find_all(BLOCKS):
        node.append("\n")
    return root.get_text("")


def link_share(html):
    """Share of the page's text inside links: a contents list is mostly links."""
    return build_eu.link_share(html)


def chapter_kind(title):
    """The chapter's kind from an Arabic or Persian title; None lets clean_packs.py decide."""
    plain = re.sub(r"[*_#\\]", "", title).strip()
    plain = re.sub(r"[ً-ْ]", "", plain)  # vowel marks
    for kind, pattern in CHAPTER_KIND:
        if re.match(pattern, plain):
            return kind
    return None


def page_name(page, listed):
    """A page's chapter title: the last part of a subpage's name; a listed page keeps its own title.
    A part named only by a number ("العقد الفريد/الجزء الثاني/1") takes its parent's name too."""
    if listed:
        return re.sub(r"\s*\([^()]*\)$", "", page["title"]).strip()
    parts = page["title"].split("/")
    name = parts[-1].strip()
    if re.fullmatch(r"[\d٠-٩۰-۹]+", name) and len(parts) > 2:
        return f"{parts[-2].strip()}، {name}"
    return name


def verse_rows(html):
    """Set each verse of a two-column verse table as one line pair (formatting only, every word kept).

    ar.wikisource sets classical poems in a table, one verse per row, a half-verse in each cell.
    The converter opens such tables cell by cell, so each half-verse became a paragraph of its own;
    here a row of two filled cells becomes one paragraph: first half, line break, second half.
    """
    if "<table" not in html:
        return html
    soup = BeautifulSoup(html, "lxml")
    changed = False
    # fa.wikisource wraps its verse tables in <span class="poem">; as a span it read as one line of
    # text, so the last word of a verse ran into the first of the next ("راتا"). It is a block.
    for holder in soup.select("span.poem"):
        if holder.find(["table", "div", "p"]):
            # A div without the "poem" class: the converter reads a "poem" block as one run of
            # lines and would join the verses again; each verse is its own paragraph below.
            holder.name = "div"
            del holder["class"]
            changed = True
    for table in soup.find_all("table"):
        if table.decomposed or table.find("table") or not convert_ws.is_layout_table(table):
            continue
        rows = table.find_all("tr")
        verses = []
        for row in rows:
            cells = [cell for cell in row.find_all(["td", "th"]) if cell.get_text(strip=True)]
            verses.append(cells)
        if not verses or not all(len(cells) == 2 for cells in verses if cells):
            continue
        holder = soup.new_tag("div")
        for cells in verses:
            if not cells:
                continue
            paragraph = soup.new_tag("p")
            for position, cell in enumerate(cells):
                if position:
                    paragraph.append(soup.new_tag("br"))
                for child in list(cell.children):
                    paragraph.append(child.extract())
            holder.append(paragraph)
        table.replace_with(holder)
        changed = True
    return str(soup) if changed else html


def convert_page(page, name, part_word):
    """One page -> (chapters, out_words, source_words, furniture removed).

    The page's words as Wikisource shows it (minus furniture) are compared with the words of the
    chapters that came out, chapter titles the converter took from the page's own headings included.
    """
    page = dict(page, html=verse_rows(page["html"]))
    source_text, removed = strip_furniture(page["html"])
    # Markup typed as text on the source page ("</ref>", "<br>"): the converter drops it (convert_ws.convert).
    source_text, typed = re.subn(r"</?\s*(nowiki|ref|red|poem)\s*/?>|<br\s*/?>?", " ", source_text, flags=re.I)
    if typed:
        removed["typed_markup"] = removed.get("typed_markup", 0) + typed
    chapters = convert_ws.convert({"html": page["html"]}, name, part_word)
    items = convert_ws.page_items(page["html"])
    headings = {item[2] for item in items if item[0] == "heading"}
    # The converter names a one-chapter page after the page, so the page's own top heading
    # ("باب الأسد والشغبر الناسك") would be lost: it goes back at the top as a ### heading.
    top_level = min((item[1] for item in items if item[0] == "heading"), default=None)
    top_headings = [item[2] for item in items if item[0] == "heading" and item[1] == top_level and item[2]]
    # A top heading straight after another one ("باب جامع الآداب" then "أدب الله لنبيه") starts an
    # empty section, and the converter drops its name: it goes back above the next chapter's text.
    lost_before = {}
    for position, item in enumerate(items[:-1]):
        following = items[position + 1]
        if item[0] == "heading" and item[1] == top_level and item[2] and following[0] == "heading" \
                and following[1] == top_level:
            lost_before.setdefault(following[2], []).append(item[2])
    if lost_before and len(chapters) > 1:
        fixed = []
        for title, body in chapters:
            before = lost_before.pop(title, [])
            fixed.append((title, "\n\n".join([f"### {lost}" for lost in before] + [body])))
        chapters = fixed
    if len(chapters) == 1 and len(top_headings) == 1 and top_headings[0] != chapters[0][0] \
            and f"### {top_headings[0]}" not in chapters[0][1]:
        chapters = [(chapters[0][0], f"### {top_headings[0]}\n\n{chapters[0][1]}")]
    chapters = restore_lost_headings(chapters, items)
    # Robert's double check: the text, word by word and in order, and the headings, each kept once
    # (as a chapter title or a ### line), must be the page's own.
    source_headings = removed.pop("_headings", [])
    out_words, out_headings = [], []
    for title, body in chapters:
        split = re.match(r"^(.*) \(\S+ (\d+)\)$", title)
        base = split.group(1) if split else title
        if base in headings and not (split and split.group(2) != "1") and not body.lstrip().startswith(f"### {base}\n"):
            out_headings.append(base)
        for line in body.split("\n"):
            if line.startswith("### "):
                out_headings.append(line[4:].strip())
            else:
                out_words.extend(words(line))
    source_words = words(source_text)
    difference = first_difference(source_words, out_words)
    heading_words = sorted(" ".join(words(h)) for h in source_headings if words(h))
    out_heading_words = sorted(" ".join(words(h)) for h in out_headings if words(h))
    if difference is None and heading_words != out_heading_words:
        missing = sorted(set(heading_words) - set(out_heading_words)) or sorted(set(out_heading_words) - set(heading_words))
        difference = {"at_word": 0, "context": "headings", "source": " | ".join(heading_words[:6]),
                      "pack": " | ".join(out_heading_words[:6]), "not_matched": missing[:3]}
    total_source = len(source_words) + sum(len(words(h)) for h in source_headings)
    total_out = len(out_words) + sum(len(words(h)) for h in out_headings)
    return chapters, total_out, total_source, removed, difference


def first_difference(source_words, out_words):
    """None when the two word lists are identical; otherwise the first passage that differs.

    Robert's double check (1 Dec 2026): every chapter must match its source word for word, in order,
    apart from the listed furniture. Vowel marks are kept, so a changed haraka counts as a difference.
    """
    if source_words == out_words:
        return None
    # The same letters in the same order, split differently ("nightNight" / "night Night", where a
    # tag in the source joins two words without a space): a spacing difference, which is formatting.
    if "".join(source_words) == "".join(out_words):
        return None
    matcher = difflib.SequenceMatcher(None, source_words, out_words, autojunk=False)
    for tag, source_start, source_end, out_start, out_end in matcher.get_opcodes():
        if tag != "equal":
            before = " ".join(source_words[max(0, source_start - 6):source_start])
            return {"at_word": source_start, "context": before,
                    "source": " ".join(source_words[source_start:min(source_end, source_start + 12)]),
                    "pack": " ".join(out_words[out_start:min(out_end, out_start + 12)])}
    return None


def restore_lost_headings(chapters, items):
    """Put back a heading of the page the converter dropped, just above the text that follows it.

    The converter joins a short opening into the next chapter and names a one-chapter page after
    the page, and either can drop a heading of the author's ("في عهد العباسيين"). A heading counts as
    kept when it is a chapter title or a "### heading" line; a dropped one goes back above the first
    words of the block that follows it on the page.
    """
    def kept(heading):
        return any(re.sub(r" \(\S+ \d+\)$", "", title) == heading or f"### {heading}" in body
                   for title, body in chapters)

    for position, item in enumerate(items):
        if item[0] != "heading" or not item[2] or kept(item[2]):
            continue
        following = next((later for later in items[position + 1:] if later[0] == "block"), None)
        if following is None:
            continue
        opening = following[1].strip()[:60]
        for index, (title, body) in enumerate(chapters):
            at = body.find(opening)
            if at >= 0 and opening:
                chapters[index] = (title, body[:at] + f"### {item[2]}\n\n" + body[at:])
                break
    return chapters


def is_contents_only(page, all_titles):
    """A part that only lists its own parts (each fetched on its own): a site contents page.
    Mostly links, or (when its list is a table the converter drops) under twenty words of its own."""
    has_children = any(t.startswith(page["title"] + "/") for t in all_titles)
    return has_children and (link_share(page["html"]) > 0.5 or len(words(strip_furniture(page["html"])[0])) < 20)

# Ordinal words in part names ("الجزء الثاني", "دفتر سوم"), so parts the contents list does not link
# can still be put in reading order.
ORDINALS = {}
for number, word in enumerate(["الأول", "الثاني", "الثالث", "الرابع", "الخامس", "السادس", "السابع", "الثامن", "التاسع",
                               "العاشر", "الحادي عشر", "الثاني عشر", "الثالث عشر", "الرابع عشر", "الخامس عشر",
                               "السادس عشر", "السابع عشر", "الثامن عشر", "التاسع عشر", "العشرون"], 1):
    ORDINALS[word] = number
for number, word in enumerate(["اول", "دوم", "سوم", "چهارم", "پنجم", "ششم", "هفتم", "هشتم", "نهم", "دهم",
                               "یازدهم", "دوازدهم"], 1):
    ORDINALS[word] = number
ORDINALS.update({"الأولى": 1, "الثانية": 2, "الثالثة": 3, "الرابعة": 4, "الخامسة": 5, "نخست": 1, "یکم": 1})
DIGITS = str.maketrans("٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹", "01234567890123456789")


def part_number(name):
    """The number in a part's name ("12", "١٢", "الجزء الثاني", "دفتر سوم"), or None."""
    name = name.translate(DIGITS).strip()
    found = re.search(r"\d+", name)
    if found:
        return int(found.group())
    for word, number in sorted(ORDINALS.items(), key=lambda pair: -len(pair[0])):
        if re.search(r"(^|\s)" + re.escape(word) + r"$", name):
            return number
    return None


def text_key(page):
    """A page's words, to spot two titles showing the same text (a redirect under another spelling)."""
    if "_key" not in page:
        page["_key"] = " ".join(words(strip_furniture(page["html"])[0]))
    return page["_key"]


def order_pages(record, collection=False):
    """Put a work's parts in reading order; returns (pages, problems, duplicates).

    The contents list gives the order of the parts it links. Parts it does not link (found through
    the wiki's list of subpages) are only placed when every sibling's name carries a number or an
    ordinal; otherwise the order is unknown and the work is held. A part whose text repeats an
    earlier one (a redirect under another spelling) is dropped.
    """
    pages = record["subpages"]
    by_title = {page["title"]: page for page in pages}
    linked_from = {record["title"]: set(wsapi_arfa.wsapi_eu.children(record["host"], record["title"], record["html"]))}
    for page in pages:
        linked_from[page["title"]] = set(wsapi_arfa.wsapi_eu.children(record["host"], page["title"], page["html"]))
    children = {}
    for page in pages:  # fetched order: link order first
        parent = page["title"].rsplit("/", 1)[0]
        if parent not in by_title and parent != record["title"]:
            parent = record["title"]
        children.setdefault(parent, []).append(page["title"])
    problems, ordered, seen_text, duplicates = [], [], {}, []

    def visit(parent):
        names = children.get(parent, [])
        numbers = [part_number(name.split("/")[-1]) for name in names]
        unlinked = [name for name in names if name not in linked_from.get(parent, set())]
        if names and all(number is not None for number in numbers) and len(set(numbers)) == len(numbers):
            names = [name for _, name in sorted(zip(numbers, names))]
        elif unlinked:
            problems.append(f"{len(unlinked)} parts under {parent} are not in its contents list and their order is unknown")
        for name in names:
            text = text_key(by_title[name])
            if text in seen_text:
                duplicates.append([name, f"repeats {seen_text[text]} (a redirect)"])
            else:
                seen_text[text] = name
                ordered.append(by_title[name])
            visit(name)
    # The pages' own "next" links (the header's ← link) give the reading order of the whole book
    # when they chain through every part; that wins over names and the contents list.
    chained = next_chain(record, pages)
    if chained:
        chain, left_out = chained
        problems = []
        ordered, seen_text, duplicates = [], {}, list(left_out)
        for page in chain:
            if text_key(page) in seen_text:
                duplicates.append([page["title"], f"repeats {seen_text[text_key(page)]} (a redirect)"])
            else:
                seen_text[text_key(page)] = page["title"]
                ordered.append(page)
        return ordered, problems, duplicates
    # Otherwise the contents lists: the main page's links in order, a linked contents page
    # ("دیوان حافظ/فهرست غزلیات") opened in place, each part's own subpages after it.
    linked, leftovers = link_order(record, pages)
    # A collection of separate poems (a divan) whose contents list misses a few poems: they are
    # added at the end, after every linked poem, and listed in the report. A book read in order
    # with parts the contents list does not place is held instead (their place is unknown).
    if leftovers and collection and len(leftovers) <= 0.1 * len(pages):
        linked = linked + leftovers
        added_at_end = [[page["title"], "a poem the contents list does not link: added at the end"]
                        for page in leftovers if text_key(page) not in {text_key(p) for p in linked[:-len(leftovers)]}]
        leftovers = []
    else:
        added_at_end = []
    if not leftovers:
        ordered, seen_text, duplicates = [], {}, []
        for page in linked:
            if text_key(page) in seen_text:
                duplicates.append([page["title"], f"repeats {seen_text[text_key(page)]} (a redirect)"])
            else:
                seen_text[text_key(page)] = page["title"]
                ordered.append(page)
        return ordered, [], duplicates + added_at_end
    visit(record["title"])
    return ordered, problems, duplicates


def link_order(record, pages):
    """The parts in the order the contents lists link them; None when some part is linked from nowhere."""
    by_title = {page["title"]: page for page in pages}
    order, seen = [], {record["title"]}

    def walk(title, html):
        for target in fetch_ws.content_links(record["host"], title, html):
            if target in by_title and target not in seen:
                seen.add(target)
                order.append(by_title[target])
                target_html = by_title[target]["html"]
                # Open a contents page in place, and a part's own subpages right after it.
                if fetch_ws.contents_share(target_html) > 0.5:
                    walk(target, target_html)
                else:
                    own = [t for t in fetch_ws.content_links(record["host"], target, target_html)
                           if t.startswith(target + "/") and t in by_title]
                    if own:
                        walk(target, target_html)
    walk(record["title"], record["html"])
    # A part under another spelling with the same text ("باب دوّم" beside "باب دوم") is a redirect twin.
    placed_texts = {text_key(page) for page in order}
    # Editors' and contents pages ("فهرست") are left out of the work anyway, so they need no place.
    leftovers = [page for page in pages if page["title"] not in seen and text_key(page) not in placed_texts
                 and not EDITOR_PAGE.match(page["title"].split("/")[-1].strip())]
    return order, leftovers


def header_link(host, html, selector):
    """The page a header link points to (selector "#headernext a" or "#headerprevious a"), or None."""
    node = BeautifulSoup(html, "lxml").select_one(selector)
    if node is None or not node.get("href"):
        return None
    return wsapi_arfa.wsapi_eu.link_target(host, node["href"])


def next_chain(record, pages):
    """The pages in the order of their "next" links, from the first part.

    Returns (ordered pages, pages left out) or None when the chain covers under 80% of the parts.
    A part the chain misses but the contents list links goes in after the part before it in the
    contents list; a part neither links (an older copy such as "الصفحة الأولى") is left out and listed.
    """
    if not pages:
        return None
    by_title = {page["title"]: page for page in pages}
    following = {}
    for page in pages:
        target = header_link(record["host"], page["html"], "#headernext a, .next-span a")
        if target in by_title:
            following[page["title"]] = target
    chain, on_chain, current = [], set(), pages[0]["title"]
    while current and current not in on_chain:
        chain.append(current)
        on_chain.add(current)
        current = following.get(current)
    # Redirect twins share their text with a page on the chain; they are not missing.
    texts = {text_key(by_title[title]) for title in chain}
    off_chain = [page["title"] for page in pages if page["title"] not in on_chain and text_key(page) not in texts]
    if len(chain) < 0.8 * len(pages):
        return None
    linked = set(wsapi_arfa.wsapi_eu.children(record["host"], record["title"], record["html"]))
    for page in pages:
        linked |= set(wsapi_arfa.wsapi_eu.children(record["host"], page["title"], page["html"]))
    fetched_order = [page["title"] for page in pages]
    left_out = []
    for title in off_chain:
        if title not in linked:
            left_out.append([title, "not in the contents list nor in the pages' next-page links"])
            continue
        # After the part that comes before it in the contents (fetched) order.
        before = fetched_order[:fetched_order.index(title)]
        anchor = next((t for t in reversed(before) if t in chain), None)
        chain.insert(chain.index(anchor) + 1 if anchor else 0, title)
    twins = [page for page in pages if page["title"] not in chain and page["title"] not in [t for t, _ in left_out]]
    return [by_title[title] for title in chain] + twins, left_out


# Works checked by hand and held back (1 Dec 2026): what came out is not this work alone.
HELD_BACK = {
    "ar-the-travels-of-ibn-battuta-tuhfat-al-nuzzar": "held back after CONTENT read-through: chapters out of order, 87 page-number titles, about 11,000 inline page links and contents tables; rebuild on Friday 4 Dec",
    "fa-rudaki-surviving-poems-part-1": "part of Rudaki's surviving poems, part 7 missing; not complete for now (Robert, 1 Dec 2026, 18:12 Stockholm); revisit Friday 4 Dec",
    "fa-rudaki-surviving-poems-part-2": "part of Rudaki's surviving poems, part 7 missing; not complete for now (Robert, 1 Dec 2026, 18:12 Stockholm); revisit Friday 4 Dec",
    "fa-rudaki-surviving-poems-part-3": "part of Rudaki's surviving poems, part 7 missing; not complete for now (Robert, 1 Dec 2026, 18:12 Stockholm); revisit Friday 4 Dec",
    "fa-rudaki-surviving-poems-part-4": "part of Rudaki's surviving poems, part 7 missing; not complete for now (Robert, 1 Dec 2026, 18:12 Stockholm); revisit Friday 4 Dec",
    "fa-rudaki-surviving-poems-part-5": "part of Rudaki's surviving poems, part 7 missing; not complete for now (Robert, 1 Dec 2026, 18:12 Stockholm); revisit Friday 4 Dec",
    "fa-rudaki-surviving-poems-part-6": "part of Rudaki's surviving poems, part 7 missing; not complete for now (Robert, 1 Dec 2026, 18:12 Stockholm); revisit Friday 4 Dec",
    "fa-rudaki-surviving-poems-part-8": "part of Rudaki's surviving poems, part 7 missing; not complete for now (Robert, 1 Dec 2026, 18:12 Stockholm); revisit Friday 4 Dec",
    # Taken out after review (commit 4d569fab, 1 Dec 2026): classics must be by an author who died in
    # 1955 or earlier AND first published before 1931; two came down as fragments.
    "ar-the-will-to-live": "removed after review: first published 1933",
    "ar-the-ruins": "removed after review: first published 1934",
    "ar-the-book-of-ethics": "removed after review: only a 411-word fragment (the contents list) came down",
    "fa-divan-of-parvin-e-tesami-scan": "removed after review: first published 1935",
    "fa-the-blind-owl": "removed after review: first published 1936",
    "fa-three-drops-of-blood": "removed after review: first published 1932",
    "fa-divan-of-bahar-volume-1-scan": "removed after review: first published 1956",
    "fa-another-birth": "removed after review: author died 1967, first published 1964",
    "fa-divan-e-shams-ghazals-index-of-14-parts": "removed after review: only 4 of the 14 parts came down",
    # Shahnameh (extra pass, 1 Dec 2026). Edition rule (research notes, 30 Nov 2026): the author and any
    # named editor of the edition died in 1955 or earlier. Saadi's Kolliyat is built by tools/saadi_ws.py.
    "fa-the-shahnameh-book-of-kings": "the pages under شاهنامه name no edition, so its editor can't be checked, and their "
                                      "223 parts are not in any contents list (reading order unknown)",
    "fa-the-shahnameh-turner-macan-edition": "Wikisource marks it unfinished: 74 parts, the opening up to Manuchehr only",
    "fa-the-shahnameh-jules-mohl-edition": "Wikisource marks it unfinished, and 278 parts are not in its contents list, so "
                                           "the reading order is unknown (printing of 1345/1354 SH: Mohl's text, d. 1876, with "
                                           "his preface translated by Jahangir Afkari, whose dates were not checked)",
    # Excerpts from single long masnavis (coordinator for Robert, 1 Dec 2026).
    "fa-amir-khusrau-selections-from-the-masnavis": "excerpt of a longer work; whole works only (Robert, 1 Dec 2026)",
    "fa-the-alexandrine-mirror-selection": "excerpt of a longer work; whole works only (Robert, 1 Dec 2026)",
    "fa-hasht-bihisht-eight-paradises-selection": "excerpt of a longer work; whole works only (Robert, 1 Dec 2026)",
    "fa-shirin-and-khusrau-selection": "excerpt of a longer work; whole works only (Robert, 1 Dec 2026)",
    "fa-majnun-and-layla-selection": "excerpt of a longer work; whole works only (Robert, 1 Dec 2026)",
    "fa-matla-al-anwar-selection": "excerpt of a longer work; whole works only (Robert, 1 Dec 2026)",
    # Selections and episodes (Robert, 1 Dec 2026: whole works only).
    "fa-amir-khusrau-selected-ghazals": "a selection, not the whole work; whole works only (Robert, 1 Dec 2026)",
    "fa-amir-khusrau-selected-qasidas": "a selection, not the whole work; whole works only (Robert, 1 Dec 2026)",
    "fa-the-falcon-s-excuse-from-the-conference-of-the-birds": "excerpt of a longer work; whole works only (Robert, 1 Dec 2026)",
    "fa-the-duck-s-excuse-from-the-conference-of-the-birds": "excerpt of a longer work; whole works only (Robert, 1 Dec 2026)",
    "fa-the-nightingale-s-excuse-from-the-conference-of-the-birds": "excerpt of a longer work; whole works only (Robert, 1 Dec 2026)",
    "fa-the-heron-s-excuse-from-the-conference-of-the-birds": "excerpt of a longer work; whole works only (Robert, 1 Dec 2026)",
    "fa-the-finch-s-excuse-from-the-conference-of-the-birds": "excerpt of a longer work; whole works only (Robert, 1 Dec 2026)",
    "fa-the-peacock-s-excuse-from-the-conference-of-the-birds": "excerpt of a longer work; whole works only (Robert, 1 Dec 2026)",
    "fa-the-parrot-s-excuse-from-the-conference-of-the-birds": "excerpt of a longer work; whole works only (Robert, 1 Dec 2026)",
    "fa-the-owl-s-excuse-from-the-conference-of-the-birds": "excerpt of a longer work; whole works only (Robert, 1 Dec 2026)",
    "fa-the-partridge-s-excuse-from-the-conference-of-the-birds": "excerpt of a longer work; whole works only (Robert, 1 Dec 2026)",
    "fa-the-tale-of-the-simorgh-from-the-conference-of-the-birds": "excerpt of a longer work; whole works only (Robert, 1 Dec 2026)",
    "fa-the-homa-s-excuse-from-the-conference-of-the-birds": "excerpt of a longer work; whole works only (Robert, 1 Dec 2026)",
    # Incomplete on Wikisource: the saved contents pages list parts no one has typed in (1 Dec 2026).
    "ar-the-extraction-of-gold-or-an-overview-of-paris": "incomplete on Wikisource: 1 of 48 parts missing; complete works only for now (Robert, 1 Dec 2026); revisit Friday 4 Dec",
    "ar-a-tear-and-a-smile": "incomplete on Wikisource: 3 of 59 parts missing; complete works only for now (Robert, 1 Dec 2026); revisit Friday 4 Dec",
    "ar-the-dictations-al-amali": "incomplete on Wikisource: 1 of 2 parts missing; complete works only for now (Robert, 1 Dec 2026); revisit Friday 4 Dec",
    "ar-readings-in-language-and-literature": "incomplete on Wikisource: 17 of 18 parts missing; complete works only for now (Robert, 1 Dec 2026); revisit Friday 4 Dec",
    "fa-jam-e-jam-the-cup-of-jamshid": "incomplete on Wikisource: 111 of 118 parts missing; complete works only for now (Robert, 1 Dec 2026); revisit Friday 4 Dec",
    "fa-subhat-al-abrar-rosary-of-the-pious-haft-awrang-4": "incomplete on Wikisource: 2 of 31 parts missing; complete works only for now (Robert, 1 Dec 2026); revisit Friday 4 Dec",
    "fa-the-ruba-iyat-of-omar-khayyam-another-version": "incomplete on Wikisource: 6 of 8 parts missing; complete works only for now (Robert, 1 Dec 2026); revisit Friday 4 Dec",
    "fa-the-book-of-affliction-mosibat-nama": "incomplete on Wikisource: 46 of 47 parts missing; complete works only for now (Robert, 1 Dec 2026); revisit Friday 4 Dec",
    "fa-vahshi-bafqi-stanza-poems": "incomplete on Wikisource: 9 of 11 parts missing; complete works only for now (Robert, 1 Dec 2026); revisit Friday 4 Dec",
    "fa-divan-of-manuchehri": "incomplete on Wikisource: 1 of 92 parts missing; complete works only for now (Robert, 1 Dec 2026); revisit Friday 4 Dec",
    "fa-fakhr-al-din-iraqi-ghazals": "incomplete on Wikisource: 1 of 299 parts missing; complete works only for now (Robert, 1 Dec 2026); revisit Friday 4 Dec",
    "fa-the-divan-of-foods-divan-e-at-emeh": "incomplete on Wikisource: 15 of 16 parts missing; complete works only for now (Robert, 1 Dec 2026); revisit Friday 4 Dec",
    "fa-the-vices-of-men-ma-ayeb-al-rejal": "incomplete on Wikisource: 42 of 81 contents entries (printed pages) are red links; complete works only for now (Robert, 1 Dec 2026)",
    "fa-kamal-isfahani-quatrains": "only 2 quatrains are on Wikisource: a selection, not Kamal Isfahani's quatrains; selections wait for Robert's decision",
    "ar-diwan-of-al-khansa": "the 1930 printing on Wikisource also holds Hatim al-Ta'i's diwan (and an introduction); "
                             "it needs splitting by hand before al-Khansa's poems can go on their own",
}
# Chapters found at review to be editors' matter, not the author's (commit 1375c63a, 1 Dec 2026):
# dropped after the word check and listed under removed_chapters_after_review.
DROP_CHAPTERS = {
    "fa-the-ruba-iyat-foroughi-and-ghani-edition": {"مقدمه": "editors' introduction"},
    "ar-the-book-of-misers": {"فهرس": "table of contents (furniture)"},
}
# A volume's own page ("Volume 1", "Tome 02") that has the volume's parts under it holds the printed
# title page and contents, not the author's text; build_tr.py sets this for the translations.
VOLUME_PAGE = None
# Pages left out of one work by hand, with the reason (restart, 3 Dec 2026).
DROP_PAGES = {
    "ar-the-muqaddima": {
        "مقدمة ابن خلدون/الباب الثالث من الكتاب الأول":
            "a second typing of book 1, chapter 3, whose whole text is already in the volume page (الجزء الثالث)",
        "مقدمة ابن خلدون/الباب الثالث من الكتاب الأول (الدول العامة و الملك و الخلافة و المراتب السلطانية)":
            "the same second typing under a longer title",
        "مقدمة ابن خلدون - الجزء الأول": "the volume's contents list (furniture)",
        "مقدمة ابن خلدون - الجزء الثاني": "the volume's contents list under the heading of book 1, chapter 2 (furniture)",
    },
}
PART_WORD = {"ar": "جزء", "fa": "بخش"}
EDITOR_PAGE = re.compile(r"^(مقدمة المحقق|مقدمة الناشر|تقديم الناشر|كلمة الناشر|مقدمه مصحح|مقدمهٔ مصحح|"
                         r"مقدمه ناشر|یادداشت ناشر|فهرست|الفهرس|فهرس|المحتويات|محتويات|فهرست مطالب)", re.I)


def build_work(work, record, language):
    """Convert one raw record into chapters and check it.

    Returns a dict: chapters [(title, body)], problems [reasons to hold it], removed {kind: words},
    pages and source/out word totals. Called once per work by main().
    """
    result = {"chapters": [], "problems": [], "removed": {}, "dropped_pages": [], "source_words": 0, "out_words": 0}
    # Pages left out of this work by hand (DROP_PAGES). A contents page still gives the reading order,
    # so it is taken out once the order is known; any other page (a second copy) goes first.
    drops = DROP_PAGES.get(work["id"], {})
    early = {title: why for title, why in drops.items() if "contents" not in why}
    if early and record.get("subpages"):
        record = dict(record, subpages=[p for p in record["subpages"] if p["title"] not in early])
    listed = bool(record.get("listed")) and fetch_ws.contents_share(record["html"]) > 0.5
    pages = record.get("subpages") or []
    if listed:
        # A link inside a heading ("لائحة بعناوين ديوان [[حاتم الطائي]]") goes to the author's page.
        soup = BeautifulSoup(record["html"], "lxml")
        in_headings = {wsapi_arfa.wsapi_eu.link_target(record["host"], a["href"])
                       for a in soup.select("h1 a[href], h2 a[href], h3 a[href], h4 a[href]")}
        result["dropped_pages"].extend([p["title"], "linked from a heading: the author's page, not the work"]
                                       for p in pages if p["title"] in in_headings)
        pages = [p for p in pages if p["title"] not in in_headings]
    if record.get("listed") and not listed:
        pages = []  # fetched by an older rule: a short poem that links back to its collection
    if not pages:
        pages = [{"title": record["title"], "html": record["html"], "depth": 0}]
        name = work["row"]["title_original"].strip()
    else:
        name = None
        # The contents page's own words besides its list of parts are not taken (a list of section
        # names, an introduction by someone else, a publisher's colophon). Each is listed in the
        # report with its opening words, so the read-through can check none is the author's.
        soup = convert_ws.clean(record["html"])
        for link in soup.select("a"):
            link.decompose()
        own_text = re.sub(r"\s+", " ", soup.get_text(" ")).strip()
        if len(words(own_text)) > 20:
            result["contents_page_text"] = [len(words(own_text)), own_text[:160]]
    # Wikisource's own notice that the transcription is not finished (ar "غير مكتمل", fa "ناقص").
    notice = " ".join(n.get_text(" ") for n in BeautifulSoup(record["html"], "lxml").select(".ambox, .metadata1"))
    if re.search(r"غير مكتمل|ناقص|ناتمام|کامل نیست|incomplete", notice):
        result["problems"].append("Wikisource marks the work as not finished (only part is transcribed)")
    if not listed and record.get("subpages") and pages is record["subpages"]:
        pages, order_problems, duplicates = order_pages(record, collection=work["row"]["kind"] in ("poetry", "poem"))
        result["problems"].extend(order_problems)
        result["dropped_pages"].extend(duplicates)
    if drops:
        pages = [p for p in pages if p["title"] not in drops]
        result["dropped_pages"].extend([title, why] for title, why in drops.items())
    if VOLUME_PAGE is not None and record.get("subpages"):
        every = {p["title"] for p in record["subpages"]}
        # A volume page counts when it has parts under it or links three or more parts (its contents).
        volumes = [p for p in pages if VOLUME_PAGE.match(p["title"].split("/")[-1].strip())
                   and (any(t.startswith(p["title"] + "/") for t in every)
                        or len(set(fetch_ws.content_links(record["host"], p["title"], p["html"])) & every) >= 3)]
        pages = [p for p in pages if p not in volumes]
        result["dropped_pages"].extend([p["title"], "a volume's title page and printed contents"] for p in volumes)
    all_titles = [p["title"] for p in pages]
    for page in pages:
        title = name or page_name(page, listed)
        # Step 1: pages that are not the author's text.
        if is_contents_only(page, all_titles):
            result["dropped_pages"].append([page["title"], "contents page"]); continue
        if EDITOR_PAGE.match(title) or convert_ws.EDITOR_PAGES.match(title):
            result["dropped_pages"].append([page["title"], "editor's or contents page"]); continue
        # Step 2: convert and count.
        chapters, out_count, source_count, removed, difference = convert_page(page, title, PART_WORD[language])
        for kind, count in removed.items():
            result["removed"][kind] = result["removed"].get(kind, 0) + count
        result["source_words"] += source_count
        result["out_words"] += out_count
        if difference:
            result["problems"].append(f"{page['title']}: {source_count} words on the page, {out_count} came out; "
                                      f"first difference after «{difference['context']}»: source «{difference['source']}», "
                                      f"pack «{difference['pack']}»")
            result.setdefault("differences", []).append([page["title"], difference])
        if not chapters:
            result["dropped_pages"].append([page["title"], "empty page"]); continue
        if any(build_eu.page_did_not_render(body) for _, body in chapters):
            result["problems"].append(f"{page['title']}: the page did not render on Wikisource")
        # Several chapters from one short page stay one chapter, with the headings inside it.
        if len(chapters) > 1 and sum(len(b) for _, b in chapters) < 20000 and len(pages) > 1:
            # Every chapter's heading stays, the first too unless it is the page's own name.
            body = "\n\n".join(b if (i == 0 and t == title) else f"### {t}\n\n{b}" for i, (t, b) in enumerate(chapters))
            chapters = [(title, body)]
        result["chapters"].extend(chapters)
    # Step 3: the contents list against what came out.
    if record.get("capped"):
        result["problems"].append("more than 2,000 parts: not all were fetched")
    if not result["chapters"]:
        result["problems"].append("no text came out")
    return result


def finish_chapters(chapters):
    """Join tiny poems into readable chapters, then give each chapter its kind."""
    titles = [t for t, _ in chapters]
    grouped = group_small(chapters) if len(chapters) > 8 else chapters
    finished = []
    for title, body in grouped:
        chapter = {"title": title[:120], "body": build_eu.safe_text(body)}
        kind = chapter_kind(title) if title in titles else None
        if kind:
            chapter["kind"] = kind
        finished.append(chapter)
    return finished


def load_old(language):
    """The first download's works of this language, by id."""
    path = EU / "out" / f"{language}.jsonl.gz"
    return {w["id"]: w for w in (json.loads(line) for line in gzip.open(path, "rt", encoding="utf-8"))}


def load_meta(language):
    """Ratings and blurbs written for the first download (id -> (rating, blurb))."""
    meta = {}
    for line in open(EU / "eu" / "meta" / f"{language}.tsv", encoding="utf-8"):
        if line.strip() and not line.startswith("#"):
            work_id, rating, blurb = line.rstrip("\n").split("\t")[:3]
            meta[work_id] = (rating, blurb)
    return meta


def old_text_still_whole(old, result):
    """True when the old pack's text is, word for word and in order, the text the new conversion
    checked against the source (same revision)."""
    old_words = [w for chapter in old["chapters"] for w in words(chapter["body"])]
    new_words = [w for _, body in result["chapters"] for w in words(body)]
    return old_words == new_words


def grouping_kept_words(before, after):
    """True when joining small chapters changed nothing but the ### headings it added.

    The text lines must be the same words in the same order, and every ### heading the chapters had
    before must still be there (joining adds a heading for each piece, named after its page)."""
    from collections import Counter

    def split(bodies):
        text, headings = [], Counter()
        for body in bodies:
            for line in body.split("\n"):
                if line.startswith("### "):
                    headings[line.strip()] += 1
                else:
                    text.extend(words(line))
        return text, headings
    text_before, headings_before = split(body for _, body in before)
    text_after, headings_after = split(chapter["body"] for chapter in after)
    return text_before == text_after and not (headings_before - headings_after)


def work_record(work, language, chapters, revid, meta, old):
    """The pack line for one work, in the shape of ../eu-download/out/<lang>.jsonl.gz."""
    row = work["row"]
    kind = KIND.get(row["kind"], "novel")
    year = re.search(r"\d{3,4}", row["first_published_year"] or "")
    died = re.search(r"\d{3,4}", row["author_death_year"] or "")
    rating, blurb = meta.get(work["id"], (old.get("rating") if old else None, ""))
    title = (old or {}).get("title") or row["title_original"].strip()
    return {"id": work["id"], "title": title[:120], "author": row["author"].strip(),
            "author_died": int(died.group()) if died else None, "language": language, "kind": kind,
            "category": CATEGORY_OF_KIND.get(kind, "fiction"), "rating": rating,
            "first_published": int(year.group()) if year else None, "blurb": blurb if old or work["id"] in meta else "",
            "source_title": SOURCE_TITLE,
            "source_url": f"https://{work['host']}/w/index.php?oldid={revid}", "chapters": chapters}


def main(languages):
    plan = json.load(open(HERE / "work" / "plan.json"))
    out_dir = HERE / "work" / "built"
    out_dir.mkdir(parents=True, exist_ok=True)
    rows = {}
    for language in languages:
        old_pack, meta = load_old(language), load_meta(language)
        report = {"built": [], "short": [], "missing": [], "removed": {}, "reused_old_text": [], "no_rating": [],
                  "match": {}}
        rows[language] = []
        with gzip.open(out_dir / f"{language}.jsonl.gz", "wt", encoding="utf-8") as pack:
            for work in plan[language]:
                row_for_blocks = dict(work["row"])
                if work.get("found"):
                    # A row with no address in the research list, matched by search: its blocks are
                    # looked up through the page that was accepted (work/worldwide, below).
                    row_for_blocks["wikisource_url"] = f"https://{work['host']}/wiki/{work['title']}"
                rows[language].append([work["id"], work["host"], work.get("title"), work["author"], row_for_blocks])
                # Step 1: rows with no page, and pages that are not there.
                if not work.get("title"):
                    report["missing"].append([work["id"], "no source: no whole edition found on Wikisource by title search",
                                              work["row"]["title_original"]]); continue
                raw = HERE / "raw" / "ws" / language / (work["id"] + ".json")
                if not raw.exists():
                    report["missing"].append([work["id"], "not downloaded yet", work["title"]]); continue
                if work["id"] in HELD_BACK:
                    report["short"].append([work["id"], "held back: " + HELD_BACK[work["id"]], work["title"]]); continue
                record = json.load(open(raw))
                if record.get("missing"):
                    report["missing"].append([work["id"], record.get("reason", "page not found"), work["title"]]); continue
                # Step 2: convert and check, page by page.
                result = build_work(work, record, language)
                removed = dict(result["removed"])
                if result["dropped_pages"]:
                    removed["pages_left_out_or_moved"] = result["dropped_pages"]
                if result.get("contents_page_text"):
                    removed["contents_page_text"] = result["contents_page_text"]
                if removed:
                    report["removed"][work["id"]] = removed
                row = work["row"]
                length = sum(len(b) for _, b in result["chapters"])
                if not result["problems"] and length < build_eu.MINIMUM_LENGTH.get(row["kind"], 0):
                    result["problems"].append(f"only {length} characters came out, too short for a {row['kind']}")
                if not result["problems"] and not re.search(r"\d{3,4}", row["author_death_year"] or ""):
                    result["problems"].append("no author death year (anonymous)")
                if result.get("differences"):
                    report["match"][work["id"]] = {"match": "no", "first_difference": result["differences"][0]}
                if result["problems"]:
                    report["short"].append([work["id"], "; ".join(result["problems"][:5]) +
                                            (f" (and {len(result['problems']) - 5} more)" if len(result["problems"]) > 5 else ""),
                                            record["title"]]); continue
                # Step 2b: chapters dropped by hand after review (DROP_CHAPTERS).
                for title, why in DROP_CHAPTERS.get(work["id"], {}).items():
                    if any(t == title for t, _ in result["chapters"]):
                        result["chapters"] = [(t, b) for t, b in result["chapters"] if t != title]
                        report.setdefault("removed_chapters_after_review", []).append(
                            {"id": work["id"], "chapter": title, "why": why})
                # Step 3: an old work keeps its text when the page is unchanged and the text is whole.
                old = old_pack.get(work["id"])
                if old and old["source_url"].endswith(f"oldid={record['revid']}") and old_text_still_whole(old, result):
                    line = dict(old)
                    report["reused_old_text"].append(work["id"])
                else:
                    finished = finish_chapters(result["chapters"])
                    if not grouping_kept_words(result["chapters"], finished):
                        report["short"].append([work["id"], "joining small chapters changed the text", record["title"]])
                        continue
                    line = work_record(work, language, finished, record["revid"], meta, old)
                report["match"][work["id"]] = {"match": "yes"}
                if not line.get("rating"):
                    report["no_rating"].append(work["id"])
                pack.write(json.dumps(line, ensure_ascii=False) + "\n")
                report["built"].append([work["id"], len(line["chapters"]), sum(len(c["body"]) for c in line["chapters"]),
                                        result["out_words"], work["origin"]])
        json.dump(report, open(out_dir / f"_report_{language}.json", "w"), ensure_ascii=False, indent=1)
        print(language, {k: len(v) for k, v in report.items()})
    write_worldwide(plan)
    previous = HERE / "work" / "rows.json"
    all_rows = json.load(open(previous)) if previous.exists() else {}
    all_rows.update(rows)
    json.dump(all_rows, open(previous, "w"), ensure_ascii=False)


def write_worldwide(plan):
    """Copies of the research lists for add_country_blocks.py, with the accepted page's address
    filled in for rows that had none (nothing else changes: status, blocks and dates as researched)."""
    import csv
    accepted = {}
    for works in plan.values():
        for work in works:
            if work.get("found"):
                accepted[(work["row"]["language_code"], work["row"]["title_original"], work["row"]["author"])] = \
                    f"https://{work['host']}/wiki/{work['title']}"
    folder = HERE / "work" / "worldwide"
    folder.mkdir(parents=True, exist_ok=True)
    for list_path in (HERE / "lists").glob("*.csv"):
        with open(list_path, encoding="utf-8") as handle:
            reader = csv.DictReader(handle)
            fields, list_rows = reader.fieldnames, list(reader)
        for row in list_rows:
            key = (row.get("language_code"), row.get("title_original"), row.get("author"))
            # Rows with no address, or one naming an author's page ("مؤلف:الخنساء"), take the accepted page.
            if key in accepted and (not row.get("wikisource_url") or "/wiki/مؤلف:" in urllib.parse.unquote(row["wikisource_url"]) or "/wiki/پدیدآورنده:" in urllib.parse.unquote(row["wikisource_url"])):
                row["wikisource_url"] = accepted[key]
        with open(folder / list_path.name, "w", encoding="utf-8", newline="") as handle:
            writer = csv.DictWriter(handle, fieldnames=fields)
            writer.writeheader()
            writer.writerows(list_rows)


if __name__ == "__main__":
    main(sys.argv[1:])
