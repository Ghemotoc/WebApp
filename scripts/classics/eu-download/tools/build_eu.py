"""Build one work JSON per downloaded European classic (CONTENT thread, 27 Nov 2026).

Usage: build_eu.py <lang> [<lang> ...]. Reads eu/rows.json (the research list), raw/eu/<lang>/*.json
(the Wikisource pages) and eu/meta/<lang>.tsv (id, rating, blurb written for this load), and writes
works_eu/<id>.json plus works_eu/_report_<lang>.json (built, too short, missing).
Rules: only the author's text (convert_ws drops notes, editors' pages and Wikisource's own header);
Russian pre-1918 spelling is brought to modern spelling where no modern copy exists, and the credit says so.
"""
import csv, glob, json, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import convert_ws

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KIND = {"novel": "novel", "novella": "novel", "poetry": "poem", "poem": "poem", "epic": "poem", "play": "play",
        "short stories": "short_story", "children": "novel", "folk tales": "fairy_tale", "essay": "essay"}
CATEGORY_OF_KIND = {"poem": "poetry", "essay": "nonfiction_essays", "play": "plays"}  # Plays: FORMS-1, 27 Nov 2026
PART_WORD = {"ru": "часть", "pl": "część", "fr": "partie", "de": "Teil", "es": "parte", "it": "parte", "pt": "parte", "nl": "deel"}
# "Formatting adapted" in each language, after the CC BY-SA credit.
ADAPTED = {"ru": "оформление изменено", "pl": "formatowanie dostosowane", "fr": "mise en forme adaptée",
           "de": "Formatierung angepasst", "es": "formato adaptado", "it": "formattazione adattata",
           "pt": "formatação adaptada", "nl": "opmaak aangepast"}
MODERN_SPELLING = "оформление и дореформенная орфография изменены"
DROP_SUBPAGES = re.compile(r"^(ДО|Весь текст|Полный текст|Full text|Texte entier|Texte intégral|Volltext|Gesamttext|"
                           r"całość|cały tekst|tekst całości|texto completo|texto integral|testo completo|"
                           r"testo integrale|volledige tekst)$", re.I)
# Wikisource's licence line at the foot of a page ("Tekst jest własnością publiczną ..."), not the author's text.
# Only a site's notice, in its known wordings, goes: a line is never removed just because the words
# "public domain" stand in it. The rule before 25 Dec 2026 took any line with them in its first 80
# characters, and with it the authors' own sentences ("Siendo del dominio público la razón...",
# "O fato está no domínio público..."); test_licence_line.py keeps them.
_NOTICE = (
    r"(Tekst|Muzyka) (jest|lub tłumaczenie polskie jest) \**własnością publiczną|Ten tekst nie podlega pod prawa autorskie|"
    r"La teksto estas \**publika havaĵo|"
    r"(Ця|Цей|Робота|Автор)[^\n]{0,120}суспільному надбанні|"
    r"Th(is|e) (work|text|translation|file)[^\n]{0,80} in the \**public domain|"
    r"(Universal )?\(?CC0 1\.0\)? Public Domain Dedication|"
    r"(Ce texte|Cette (œuvre|traduction))[^\n.]{0,40} (est|sont) dans le domaine public|"
    r"(Dieses|Das) (Werk|Text)[^\n.]{0,40} ist \**gemeinfrei|"
    r"Esta obra[^\n.]{0,40} (está|se encuentra|es) (en el |de )?\**dominio público|"
    r"(Tódalas|Todas as) obras[^\n]{0,80}dominio público|As traducións poden[^\n]{0,30}dominio público|"
    r"(Questo testo|Quest'opera)[^\n.]{0,40} è (nel|di) \**pubblico dominio|"
    r"(Esta obra|Este (texto|trabalho))[^\n.]{0,40} (está|é|encontra-se) (em|no|de) \**domínio público|"
    r"Por ser obra oficial[^\n]{0,120}domínio público|"
    r"Dit werk[^\n.]{0,40} publiek domein|"
    r"(Это )?[Пп]роизведение[^\n.]{0,60} (находится|перешло) в общественно[ем] достояни|"
    r"(Овај|Ово) (текст|дело)[^\n]{0,40}јавном власништву|(Ovaj|Ovo) (tekst|djelo|delo)[^\n]{0,40}javnom vlasništvu"
)
# A notice line, or a bare label ("Public domain", "Publiek domein", "Public domainPublic domainfalsefalse").
LICENCE_LINE = re.compile(r"^[ \t*#>_]*(?:(?:" + _NOTICE + r")[^\n]{0,600}|"
                          r"(public domain|domaine public|gemeinfrei|dominio p[úu]blico|pubblico dominio|dom[íi]nio p[úu]blico|"
                          r"publiek domein)(public domain|false|true|[^\w\n]){0,12})$\n?", re.I | re.M)
# Serbian and Ukrainian Wikisource print their public-domain notice on every page; with tables kept
# (1 Dec 2026) it came through on every chapter and made whole works look like two editions mixed.

# Lines that name where the text came from, not the author's words: a scan note, a source or
# "original here" line, an illustrator credit, a collected-works reference, a printer's imprint.
SOURCE_LINE = re.compile(r"^\**\s*(Fonte\s*:|Source\s*:|Quelle\s*:|Fuente\s*:|Bron\s*:|Источник( текста)?\s*:|Оригинал здесь|Иллюстрации художника|Skan zawiera grafikę|"
                         r"Издательство\s|Тип\.\s|Типография\s|Р\. Ц\.|Тираж\s|Prim\.?$|Впервые[:\s]|#*\s*={5,}|"
                         r"(М|Л|СПб|Мн|М\., Л)\.,?:? .{0,60}\d{4}[;.)]?\s*(\(.*\))?$)|"
                         r"Собрание сочинений в \d|Избранные произведения в \d|Полное собрание сочинений в \d|"
                         r"Эл\. версия|Корректура .{0,40}выполнена|печатается по тексту|опубликован впервые|впервые опубликован|"
                         r"/ Сост\.|послесл\.|\d+ с\.,? ил\.|— \d+ с\. —|"
                         r"[^\n]{0,80}\bХуд\. [А-ЯЁ]", re.I)  # last: a picture's caption ("Пир. Худ. В. Васнецов")
# A heading that opens an editor's notes or commentary: everything from it to the chapter's end goes.
NOTES_HEADING = re.compile(r"^#+\s*\**\s*(Примечани|Комментари|Варианты|Przypis|Objaśnieni|Notes?\b|Anmerkung|Erläuterung|"
                           r"Note\b|Notas?\b|Aantekening|Toelichting)", re.I)
# "Prim." is the Polish/Czech abbreviation that opens the notes; it must stand alone, or an
# Italian or Portuguese paragraph opening "Prima…", "Primo…" or "Primeiro…" cut the book there
# (Verga's Nedda lost three quarters of its text, 1 Dec 2026).
# "Prim." (a note's mark) only with its full stop or alone on its line: a verse opening "Prim, prim"
# (Proux's Breton "Bombard Kerne", 1 Dec 2026) cut the book at its fifth poem.
NOTES_START = re.compile(r"^(Prim(\.|\s*$)|ст\. \d)", re.I)
# A heading that opens a short word from the editors ("От редакции"): it goes up to the next heading.
# Only a magazine's own word ("От редакции"): an "editor's" or "publisher's" foreword in a novel
# (Pushkin's Belkin, Laclos) is often the author's fiction, so those stay.
EDITOR_HEADING = re.compile(r"^#+\s*\**\s*(От редакции|Od redakcji|Nota della redazione|Note de la rédaction|"
                            r"Anmerkung der Redaktion|Nota de la redacción)", re.I)
# Leftovers of a page's contents list: bare numbers, roman numerals, "•" or "I · II · III".
# Lines the site prints under a page, never the author's words (see chapters_of).
WIKISOURCE_BOILERPLATE = re.compile(r"^Toto jsou redakční poznámky projektu Wikizdroje, které se v původním textu nenacházejí\.?$")
NUMERALS_ONLY = re.compile(r"^[\s\d:.*•·IVXLC]*$")
# A chapter that is an edition's variant readings or notes, not the work.
NOTES_TITLE = re.compile(r"^(Печатные варианты|Варианты|Примечани|Комментари|Przypisy|Objaśnienia|Notes?$|Anmerkungen|"
                         r"Notas?$|Aantekeningen|"
                         # An edition's own pages: title pages, appendices, contents, glossaries, errata, a
                         # portrait caption, a historical note by the editor (CONTENT, 27 Nov 2026).
                         r"Frontespizio|Appendice\b|Tavola$|Nota storica|Ritratto$|Catalogo cronologico|Glossario|"
                         r"Correzioni e aggiunte|Nomi propri|Indice\b|Errata|Table des matières|Table générale|"
                         r"Table de concordances|Glossaire|Inhaltsverzeichnis|Índice\b|Inhoud$|Table$|Liste des souscripteurs|Souscripteurs?$|"
                         r"Audio$|Concordance|Notice$|Variantes|Opinion de la presse|Editionsrichtlinien|Literaturverzeichnis|"
                         r"Bibliographie|Bibliografía|Bibliografia|Bibliografie)", re.I)

# "Anmerkungen von Wikisource:" and the like: Wikisource's own notes, to the chapter's end.
WIKISOURCE_NOTES = re.compile(r"^\**\s*(Anmerkungen|Notes|Note|Notas|Aantekeningen)\s+(von|de|di|da|van)\s+Wikisource", re.I)
# Any paragraph naming Wikisource was written by its editors, not the author (27 Nov 2026).
NAMES_WIKISOURCE = re.compile(r"wikisource|wikiźródła|wikizdroje|викитека", re.I)

def fix_wiki_leftovers(body):
    """Templates typed wrongly in the source show as text ("{Razr|Name}}", "{{indent|2|"): keep their words."""
    body = body.replace("{{подст:ударение}}", "́")
    body = re.sub(r"\{\{?\s*(?:razr|rem|indent\|\d+|bold|i|lang\|\w+|smaller|small|larger|asc|sc|c|d|center|right)\|", "", body, flags=re.I)
    # A citation link pasted into the text by a transcriber ("cita:https://…").
    body = re.sub(r"\s*cita:\s*https?://\S+", "", body)
    return body.replace("}}", "").replace("}\\]", "")

def only_authors_text(body):
    """Drop what an editor or the source added inside a chapter: source lines, notes to the end,
    an editors' foreword, and a leading run of bare numbers (a contents list's leftovers)."""
    kept, skipping_editor = [], False
    for paragraph in fix_wiki_leftovers(body).split("\n\n"):
        line = paragraph.strip()
        if NOTES_HEADING.match(line) or NOTES_START.match(line) or WIKISOURCE_NOTES.match(line): break
        if EDITOR_HEADING.match(line): skipping_editor = True; continue
        if skipping_editor and line.startswith("#"): skipping_editor = False
        if skipping_editor or SOURCE_LINE.search(line): continue
        if not kept and (NUMERALS_ONLY.match(line) or line in ("Примечания", "Przypisy", "Notes")): continue
        # A poem's number in a collected edition ("340\\. БОРОДИНО", before 1 Jan 2027 "\\340.") isn't part of its title.
        if not kept: paragraph = re.sub(r"^\\?\d{2,4}\\?\. (?=\S)", "", paragraph)
        kept.append(paragraph)
    while kept and kept[-1].strip() in ("* * *", "\\* \\* \\*", "***", "* * * *"): kept.pop()
    return "\n\n".join(kept).strip()

def page_did_not_render(body):
    """A page Wikisource couldn't draw ("template include size too large") shows only its own name."""
    text = body.strip()
    if len(text) < 400 and re.match(r"^[^\n]*\([^()\n]+\)/[^\n]*$", text): return True
    # The same failure without a bracket in the name ("Les Trois Mousquetaires/Chapitre 2").
    return len(text) < 200 and "\n" not in text and bool(re.match(r"^[^/]{2,}/[^/]+(/[^/]+)*$", text)) and not text.endswith((".", "!", "?"))

# A page listing a work's several editions instead of the work itself (27 Nov 2026).
EDITIONS_PAGE = re.compile(r"propose plusieurs éditions|mehrere Ausgaben|varias ediciones|diverse edizioni|"
                           r"várias edições|meerdere edities|kilka wydań", re.I)

def repeated_paragraphs(chapters):
    """How many long paragraphs appear twice or more: two editions of one work mixed together."""
    seen, repeats = set(), 0
    for _, body in chapters:
        for paragraph in body.split("\n\n"):
            paragraph = paragraph.strip()
            if len(paragraph) <= 200: continue
            # A row of dots or dashes (an ellipsis line in verse) repeats by nature: not a second edition.
            if len(re.sub(r"\W", "", paragraph)) < 20: continue
            if paragraph in seen: repeats += 1
            seen.add(paragraph)
    return repeats

def paragraphs(body):
    """The longer paragraphs of a chapter, used to spot a chapter that repeats others."""
    return {p.strip() for p in body.split("\n\n") if len(p.strip()) > 80}

def drop_repeats(chapters):
    """Drop a chapter whose text mostly repeats other chapters (a "whole text" page next to the
    chapter pages): the longest such chapter goes first, until none repeats the rest."""
    chapters = list(chapters)
    while len(chapters) > 1:
        sets = [paragraphs(body) for _, body in chapters]
        repeated = []
        for index, own in enumerate(sets):
            if len(own) < 3: continue
            others = set().union(*(sets[:index] + sets[index + 1:]))
            if len(own & others) / len(own) >= 0.6: repeated.append(index)
        if not repeated: break
        longest = max(repeated, key=lambda i: len(chapters[i][1]))
        del chapters[longest]
    return chapters
LATE_TITLES = re.compile(r"^(Эпилог|Epilog|Épilogue|Epilogue|Epílogo|Epilogo|Epiloog)\b", re.I)

def modern_russian(text):
    """Bring pre-1918 Russian spelling to modern spelling (the 1918 reform's letter changes)."""
    if not re.search(r"[ѣѢіІѳѲѵѴ]", text): return text, False
    text = text.replace("ѣ", "е").replace("Ѣ", "Е").replace("і", "и").replace("І", "И")
    text = text.replace("ѳ", "ф").replace("Ѳ", "Ф").replace("ѵ", "и").replace("Ѵ", "И")
    text = re.sub(r"(?<=[бвгджзклмнпрстфхцчшщБВГДЖЗКЛМНПРСТФХЦЧШЩ])[ъЪ](?![а-яёА-ЯЁ])", "", text)
    return text, True

def page_decisions():
    """Per-work page decisions from the word-for-word check of the new packs (new-pack-pages.csv).

    keep: a page the converter takes for an editor's that is the author's own (Boccaccio's
    introductions, Verdaguer's notes); Robert, 30 Nov 2026: classics keep the author's own text,
    notes and appendices. main_before / main_after: the author's text on the work's main page,
    before or after its subpages, from the item starting "from" up to the one starting "until";
    "split" marks the blocks that start a chapter there.
    skip: a page listing a work's parts whose own words are an editor's (convert_ws.parent_page_text).
    Returns: {work_id: {"keep": set of page names, "skip": set of page names, "main": [row, ...]}}.
    """
    path = os.path.join(BASE, "new-pack-pages.csv")
    decisions = {}
    if not os.path.exists(path):
        return decisions
    for row in csv.DictReader(open(path, encoding="utf-8")):
        entry = decisions.setdefault(row["id"], {"keep": set(), "skip": set(), "main": []})
        if row["action"] == "keep":
            entry["keep"].add(row["page"])
        elif row["action"] == "skip":
            # A parts page whose own words are an editor's, not the author's.
            entry["skip"].add(row["page"])
        elif row["action"] in ("main_before", "main_after"):
            entry["main"].append(row)
    return decisions

PAGE_DECISIONS = page_decisions()

def main_page_text(record, row, title):
    """The author's text on a work's main page, cut to the decision row's "from"/"until" items.

    Lines that only name one of the work's parts (the contents list) are dropped; a block that
    matches the row's "split" pattern becomes a chapter heading.
    Returns: a list of (title, body) chapters.
    """
    items = convert_ws.page_items(record.get("html", ""))
    text_of = lambda item: (item[1] if item[0] == "block" else item[2]).strip(" *#")
    start = next((i for i, item in enumerate(items) if text_of(item).startswith(row["from"])), None)
    if start is None:
        raise SystemExit(f"{record.get('title')}: main-page text '{row['from']}' not found")
    end = len(items)
    if row["until"]:
        end = next((i for i, item in enumerate(items) if i > start and text_of(item).startswith(row["until"])), None)
        if end is None:
            raise SystemExit(f"{record.get('title')}: main-page end '{row['until']}' not found")
    part_names = {s["title"].split("/")[-1].strip().lower() for s in record.get("subpages", [])}
    kept = []
    for item in items[start:end]:
        if item[0] == "block" and text_of(item).lower() in part_names:
            continue
        if item[0] == "block" and row["split"] and re.search(row["split"], text_of(item)):
            item = ("heading", 2, text_of(item))
        kept.append(item)
    return convert_ws.chapters_from_items(kept, title)

def chapters_of(record, title, language):
    record = dict(record)
    decision = PAGE_DECISIONS.get(record.get("work_id"), {"keep": set(), "skip": set(), "main": []})
    record["keep_pages"] = tuple(decision["keep"])
    record["skip_pages"] = tuple(decision["skip"])
    subs = record.get("subpages", [])
    # A "whole text" page goes only when the chapter pages are there too (Treny has only "Całość").
    kept = [s for s in subs if not DROP_SUBPAGES.match(s["title"].split("/")[-1].strip())]
    if kept: subs = kept
    # Old-spelling copies under ".../ДО/..." go when a modern copy of the work is there too.
    if any("/ДО/" not in s["title"] for s in subs):
        subs = [s for s in subs if "/ДО/" not in s["title"]]
    # Pages fetched from a contents list carry the author in brackets ("Ворона и Лисица (Крылов)").
    if record.get("listed"):
        subs = [dict(s, title=re.sub(r"\s*\([^()]*\)$", "", s["title"].split("/")[-1])) for s in subs]
    record["subpages"] = subs
    chapters = convert_ws.convert(record, title, PART_WORD.get(language, "part"))
    # The author's text on the main page, where a decision row places it (new-pack-pages.csv).
    for row in decision["main"]:
        main_chapters = main_page_text(record, row, title)
        chapters = main_chapters + chapters if row["action"] == "main_before" else chapters + main_chapters
    if any(page_did_not_render(b) for _, b in chapters):
        return None, False
    # Chapters that come from a page a person kept as the author's own are not cut at a notes
    # heading and keep their title, even when it reads like an editor's ("Notas", "Notice").
    kept_titles = set()
    if decision["keep"]:
        kept_only = {**record, "subpages": [s for s in subs if s["title"].split("/")[-1].strip() in decision["keep"]]}
        kept_titles = {t for t, _ in convert_ws.convert(kept_only, title, PART_WORD.get(language, "part"))}
    chapters = [(t, LICENCE_LINE.sub("", b) if t in kept_titles else only_authors_text(LICENCE_LINE.sub("", b)))
                for t, b in chapters]
    chapters = [(t, b) for t, b in chapters
                if t in kept_titles or (not NUMERALS_ONLY.match(b) and not NOTES_TITLE.match(t.strip()))]
    # A short chapter that names Wikisource is an editor's page (an introduction, an overview of
    # printings, a category list): it goes whole. In a long chapter only the paragraphs that name
    # Wikisource go, so one editor's line can't take a whole act with it (Emilia Galotti, 1 Dec 2026).
    # The site's own boilerplate line goes first, so it can't take a short poem with it: Czech
    # pages close with "Toto jsou redakční poznámky projektu Wikizdroje…" under every poem
    # (Šimáček's "Polední idylka" and Dyk's dedication were lost to it, 1 Dec 2026).
    chapters = [(t, "\n\n".join(p for p in b.split("\n\n") if not WIKISOURCE_BOILERPLATE.match(p.strip())))
                for t, b in chapters]
    chapters = [(t, b) for t, b in chapters if not (NAMES_WIKISOURCE.search(b) and len(b.split()) < 800)]
    chapters = [(t, "\n\n".join(p for p in b.split("\n\n") if not NAMES_WIKISOURCE.search(p)))
                for t, b in chapters]
    # A footnotes page at the end of a part ("Deel 2, Voetnoot").
    chapters = [(t, b) for t, b in chapters if not re.search(r"(Voetnoot|Voetnoten|Fußnoten|Footnotes?)$", t.strip(), re.I)]
    chapters = [(t, b) for t, b in chapters if not b.lstrip().upper().startswith("ВАРИАНТЫ ТЕКСТА")]
    chapters = drop_repeats([(t, b) for t, b in chapters if b])
    # An epilogue linked first (from the page header) belongs at the end.
    if len(chapters) > 2 and LATE_TITLES.match(chapters[0][0]):
        chapters = chapters[1:] + chapters[:1]
    modernised = False
    if language == "ru":
        fixed = []
        for chapter_title, body in chapters:
            body, changed_body = modern_russian(body)
            # Notes headings in the old spelling ("Примѣчанія") only match once modernised.
            if changed_body: body = only_authors_text(body)
            chapter_title, changed_title = modern_russian(chapter_title)
            modernised = modernised or changed_body or changed_title
            fixed.append((chapter_title, body))
        chapters = fixed
    return chapters, modernised

def safe_text(text):
    """Escape a "<" that would read as an HTML tag ("<III>"), so the site's check_chapter_text() takes it (rule 8)."""
    # Wikisource's own error lines ("Ошибка цитирования: ...") are not the author's text.
    text = re.sub(r"^.*(?:Ошибка цитирования|Cite error|Błąd rozszerzenia cite|Erreur de référence|Fehler bei Referenz|Error en la cita|Errore nell'uso del tag|Erro de citação).*$\n?", "", text, flags=re.M)
    # Leave a "<" that is already escaped ("\\<мире\\>", an editor's conjecture) as it is.
    return re.sub(r"(?<!\\)<(?=[^\W\d_]|[/!?])", r"\\<", text)

def link_share(html):
    """How much of a page's text sits inside links, once the header and notes are dropped."""
    from bs4 import BeautifulSoup
    soup = convert_ws.clean(html)
    root = soup.select_one(".mw-parser-output") or soup
    total = len(root.get_text(" ", strip=True)) or 1
    linked = sum(len(a.get_text(" ", strip=True)) for a in root.select("a"))
    return linked / total

MINIMUM_LENGTH = {"novel": 15000, "play": 15000, "epic": 15000, "novella": 8000}

# Works checked by hand and held back: what came out isn't the work (CONTENT thread, 27 Nov 2026).
HELD_BACK = {
    "ru-poems": "only poem titles and anthology references came out, not the poems",
    "ru-evening-lights": "only the contents list came out, not the poems",
    "ru-let-us-be-like-the-sun": "only the contents list came out, not the poems",
    "ru-poems-in-prose": "only the contents list came out, not the poems",
    "ru-evenings-on-a-farm-near-dikanka": "only the preface and the glossary came out, not the eight stories",
    "ru-red-cavalry": "only the first few stories of the cycle came out",
    "fr-the-song-of-roland": "a scholarly edition came out (foreword, glossary, concordance, a modern translation beside the Old French) and some pages did not render",
    "fr-paris-spleen": "only a few of the fifty prose poems came out",
    "fr-the-flowers-of-evil": "only a few poems came out, not the collection",
    "es-songs-of-life-and-hope": "only the first poem came out, not the collection",
    "es-tabare": "only the opening came out, not the poem",
    "es-facundo": "only the opening page came out",
    "it-the-novellino-of-masuccio": "only a few pages came out, not the fifty tales",
    "it-gli-asolani": "only the opening page came out",
    "de-the-smile-of-the-mona-lisa": "only the contents note came out, not the essays",
    "de-gallows-songs": "only a handful of the songs came out",
    "it-the-new-life": "an editor's critical study of the manuscripts came out, with only part of the text",
    "it-roman-sonnets": "only the glossary, corrections and empty contents pages came out, not the sonnets",
    "it-poems-sonnets-and-odes": "only the editor's foreword and empty contents pages came out",
    "it-the-life-of-vittorio-alfieri": "the chapters came out out of order, with the book's epochs lost",
    "ru-the-little-humpbacked-horse": "only the 1834 magazine printing of part one came out, with the editor's word",
    # The new packs' word-for-word check (1 Dec 2026):
    "sr-stradia": "the saved pages hold parts one and two of three; part three is missing",
    "pt-erotic-burlesque-and-satirical-poems": "only the editor's notes came out, not the poems",
    "uk--599": "the same book as uk-witty-verses (Rudansky's Spivomovky), packed twice",
    "cs-czech-folk-songs-and-rhymes": "Wikisource is still transcribing it; only some of the songs are there",
    "pt-clean-blood": "only the prologue is on Wikisource; the drama's acts are missing",
    "pt-works-of-alvares-de-azevedo": "the saved pages hold only the prefaces and two letters, not the poems, Noite na Taverna or Macário",
}
# Where a work's own text starts, when the page opens with a modern edition's front matter (editor's
# word, contents, imprint), and where it ends, when a modern note follows it.
START_AT = {
    "ru-notes-of-a-schoolgirl": "Моим дорогим подругам",
    "ru-years-of-childhood": "*Внучке моей Ольге",
    "ru-scarlet-sails": "НИНЕ НИКОЛАЕВНЕ ГРИН",  # after the 1923 title page
}
# Chapters that are only a printed edition's title page and contents (the magazine and the 1928 book).
DROP_CHAPTERS = {
    "ru-the-twelve-chairs": {"30 дней", "ЗиФ 1928"},
    # The 1760 edition's front matter: the printer's word, Rota's life of the poet, other writers'
    # praise and a list of editions; none of it is Colonna's (new-pack check, 1 Dec 2026).
    "it-rhymes-817": {"A' leggitori", "La vita di Vittoria Colonna Marchesana di Pescara", "Testimonianze",
                      "Catalogo delle principali edizioni delle Rime di Vittoria Colonna"},
}
# A modern edition's contents list inside chapter 1: removed from the first text up to the second.
DROP_BETWEEN = {
    "ru-years-of-childhood": ("**Содержание**", "**К ЧИТАТЕЛЯМ**"),
}
# An editor's footnote mark left in the text ("\[1\]"); the notes themselves are already gone.
FOOTNOTE_MARK = re.compile(r" ?\\\[\d{1,3}\\\]")
# Small fixes of how a page was typeset, (wrong, right) per work: words run together at a line break.
RETYPESET = {
    "ru-scarlet-sails": [("1922 г.АВТОР.", "1922 г.  \nАВТОР.")],
}
CUT_FROM = {
    "ru-the-tale-of-the-dead-princess-and-the-seven-knight": "«Сказка о мертвой царевне и семи богатырях» — одна",
}

def trim_ends(work_id, chapters):
    """Apply DROP_CHAPTERS, DROP_BETWEEN, START_AT, RETYPESET and CUT_FROM for one work, and drop
    footnote marks; each entry was checked by hand in the CONTENT thread."""
    # An author's note kept by convert_ws carries a word joiner inside its mark ("[\u2060" + "1]"), so the
    # mark survives this step; the joiner goes right after (27 Dec 2026).
    chapters = [(title, FOOTNOTE_MARK.sub("", body).replace("\u2060", "")) for title, body in chapters
                if title not in DROP_CHAPTERS.get(work_id, set())]
    if work_id in DROP_BETWEEN:
        first, last = DROP_BETWEEN[work_id]
        title, body = chapters[0]
        start, end = body.find(first), body.find(last)
        if start < 0 or end < start: raise SystemExit(f"{work_id}: DROP_BETWEEN text not found")
        chapters[0] = (title, body[:start] + body[end:])
    if work_id in START_AT:
        title, body = chapters[0]
        at = body.find(START_AT[work_id])
        if at < 0: raise SystemExit(f"{work_id}: START_AT text not found")
        chapters[0] = (title, body[at:])
    for wrong, right in RETYPESET.get(work_id, []):
        chapters = [(title, body.replace(wrong, right)) for title, body in chapters]
    if work_id in CUT_FROM:
        title, body = chapters[-1]
        at = body.find(CUT_FROM[work_id])
        if at < 0: raise SystemExit(f"{work_id}: CUT_FROM text not found")
        body = body[:at].rstrip()
        while body.endswith("* * *"): body = body[:-5].rstrip()
        chapters[-1] = (title, body)
    return chapters

def main(languages):
    out_dir = os.path.join(BASE, "works_eu"); os.makedirs(out_dir, exist_ok=True)
    rows = json.load(open(os.path.join(BASE, "eu/rows.json")))
    for language in languages:
        meta_path = os.path.join(BASE, "eu/meta", language + ".tsv")
        meta = {}
        if os.path.exists(meta_path):
            for line in open(meta_path, encoding="utf-8"):
                if line.strip() and not line.startswith("#"):
                    work_id, rating, blurb = line.rstrip("\n").split("\t")[:3]
                    meta[work_id] = (rating, blurb)
        report = {"built": [], "short": [], "missing": [], "no_meta": []}
        # Start from an empty set for this language, so a work held back since the last build
        # doesn't stay behind and get packed.
        for old in glob.glob(os.path.join(out_dir, language + "-*.json")): os.remove(old)
        for work_id, host, page, author, row in rows[language]:
            raw = os.path.join(BASE, "raw/eu", language, work_id + ".json")
            if not os.path.exists(raw): report["missing"].append([work_id, "not downloaded yet"]); continue
            if work_id in HELD_BACK: report["short"].append([work_id, "held back: " + HELD_BACK[work_id]]); continue
            record = json.load(open(raw))
            if record.get("missing"):
                report["missing"].append([work_id, "scan index only" if record.get("scan_index") else "page not found"]); continue
            # A download stopped by the page limit is an incomplete book (tools/move_capped.py, 1 Dec 2026).
            # Files saved before the "capped" mark existed are judged by their size.
            saved_under_old_limit = "capped" not in record and len(record.get("subpages", [])) >= 400
            if record.get("capped") or (not record.get("from_scans") and saved_under_old_limit):
                report["short"].append([work_id, "held back: the download stopped at the page limit"]); continue
            title = row["title_original"].strip()
            # A contents page that only links to other pages (Крылов's Басни): fetch those pages first.
            if not record.get("subpages") and not record.get("listed") and link_share(record["html"]) > 0.5:
                report["short"].append([work_id, "contents page", record["title"]]); continue
            chapters, modernised = chapters_of({**record, "work_id": work_id}, title, language)
            if chapters is None: report["short"].append([work_id, "a page did not render on Wikisource", record["title"]]); continue
            if not re.search(r"\d{3,4}", row["author_death_year"] or ""):
                report["short"].append([work_id, "no author death year (anonymous)", record["title"]]); continue
            chapters = trim_ends(work_id, chapters)
            if any(EDITIONS_PAGE.search(body) for _, body in chapters):
                report["short"].append([work_id, "a list of editions came out, not the work", record["title"]]); continue
            if repeated_paragraphs(chapters) > 3:
                report["short"].append([work_id, "two editions mixed: the text repeats", record["title"]]); continue
            length = sum(len(body) for _, body in chapters)
            if length < (400 if row["kind"] == "poem" else 1500): report["short"].append([work_id, length, record["title"]]); continue
            # A novel, play or epic is never this short: only part of it came out (27 Nov 2026).
            if length < MINIMUM_LENGTH.get(row["kind"], 0):
                report["short"].append([work_id, f"only {length} characters came out, too short for a {row['kind']}", record["title"]]); continue
            if work_id not in meta: report["no_meta"].append(work_id); continue
            rating, blurb = meta[work_id]
            kind = KIND.get(row["kind"], "novel")
            year = re.search(r"\d{3,4}", row["first_published_year"] or "")
            died = re.search(r"\d{3,4}", row["author_death_year"] or "")
            work = dict(id=work_id, title=title[:120], author=row["author"].strip(), author_died=int(died.group()) if died else None,
                        language=language, kind=kind, category=CATEGORY_OF_KIND.get(kind, "fiction"), rating=rating,
                        first_published=int(year.group()) if year else None, blurb=blurb,
                        source_title=f"Wikisource, CC BY-SA 4.0; {MODERN_SPELLING if modernised else ADAPTED.get(language, 'formatting adapted')}",
                        source_url=f"https://{host}/w/index.php?oldid={record['revid']}",
                        chapters=[{"title": t[:120], "body": safe_text(b)} for t, b in chapters])
            json.dump(work, open(os.path.join(out_dir, work_id + ".json"), "w"), ensure_ascii=False)
            report["built"].append([work_id, len(chapters), length])
        json.dump(report, open(os.path.join(out_dir, f"_report_{language}.json"), "w"), ensure_ascii=False, indent=1)
        print(language, {k: len(v) for k, v in report.items()})

if __name__ == "__main__":
    main(sys.argv[1:])
