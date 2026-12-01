"""Rebuild the live classics from their saved sources and keep each rebuild that is closer to the source.

What it is for: Robert's rule (30 Nov 2026) that every live classic is word for word its source,
with only the formatting changed. tools/fetch_live_sources.py saved each live work's source in
out/live-sources/; this rebuilds the work from it (convert_se.py for Standard Ebooks,
convert_ws.py for Wikisource), measures both texts against the source, and writes the rebuilt
work only when it keeps more of the source and adds nothing the source lacks.
Who calls it: the cloud session, by hand:
    python3 tools/rebuild_live.py --packs ../../../content/classics/bulk-2026-11 --out <dir>
What it writes: <dir>/<pack>.jsonl.gz holding only the works it replaced (with every other field
of the live work kept), and <dir>/_rebuild.csv with every work's numbers before and after.
"""
import argparse, csv, glob, gzip, json, os, re, sys, warnings

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
warnings.filterwarnings("ignore")
from bs4 import BeautifulSoup
import convert_se, convert_ws
from clean_packs import clean_work
import live_blocks
import live_fixes
from build_eu import DROP_SUBPAGES
from mdtools import group_small, split_long

HERE = os.path.dirname(os.path.abspath(__file__))
SOURCES = os.path.join(HERE, "..", "out", "live-sources")
WORD = re.compile(r"\w+", re.U)
SHINGLE = 5
# Sections an author wrote around the story itself: kept even if the live copy had lost them.
AUTHOR_TYPES = ("dedication", "epigraph", "prologue", "epilogue", "z3998:dramatis-personae")


def words(text):
    """Lower-case words of a text, numbers left out (page and verse numbers differ by edition)."""
    return [word.lower() for word in WORD.findall(text) if not word.isdigit()]


def shingles(word_list):
    """Every run of five words, the unit the texts are compared in."""
    return {tuple(word_list[i:i + SHINGLE]) for i in range(len(word_list) - SHINGLE + 1)}


def work_words(chapters):
    """All the words of a work's chapters, titles included."""
    return words(" ".join((chapter.get("title") or "") + " " + chapter["body"] for chapter in chapters))


def overlap(text_shingles, other):
    """Share of a text's shingles also found in another set."""
    return len(text_shingles & other) / max(1, len(text_shingles))


def select_se(converted, live_set, live_titles):
    """Pick the Standard Ebooks sections that belong to this live work.

    The body is kept whole unless the source is a collection (the live work is a few stories
    of it): then only body sections the live work holds are kept. Front and back matter (an
    editor's introduction, the author's afterword) is kept when the live work had it, and the
    author's own dedication, epigraph, prologue, epilogue and cast list are always kept.
    """
    body = [chapter for chapter in converted if chapter["matter"] == "body"]
    body_set = shingles(words(" ".join(chapter["body"] for chapter in body)))
    # A collection: the live work holds little of the body and few of its chapter titles
    # (This Side of Paradise had lost half its text but kept every chapter title).
    titled = sum(1 for chapter in body if chapter["title"] in live_titles)
    is_collection = overlap(body_set, live_set) < 0.6 and titled < len(body) / 2
    kept = []
    for chapter in converted:
        share = overlap(shingles(words(chapter["body"])), live_set)
        if chapter["matter"] == "body":
            keep = share >= 0.3 if is_collection else True
        else:
            keep = share >= 0.5 or (not is_collection and any(t in AUTHOR_TYPES for t in chapter["types"]))
        if keep:
            kept.append(chapter)
    return kept


def rebuild_se(path, live_set, part_word, live_titles):
    """Rebuild a Standard Ebooks work: convert, select, group small pieces, split long ones.

    Small pieces (single poems, aphorisms) are grouped only when the live work grouped them
    too (it has far fewer chapters than pieces), so readers keep the chapters they know.
    """
    converted = convert_se.convert(gzip.open(path, "rt", encoding="utf-8").read())
    chosen = select_se(converted, live_set, live_titles)
    live_count = len(live_titles)
    pairs = [(chapter["title"], chapter["body"]) for chapter in chosen]
    if len(pairs) > 1.3 * live_count:
        pairs = group_small(pairs)
    kinds = {chapter["title"]: chapter["kind"] for chapter in chosen}
    out = []
    for title, body in pairs:
        for piece_title, piece in split_long(title, body, part_word):
            out.append({"title": piece_title, "body": piece, "kind": kinds.get(title, "chapter")})
    return out


def needs_whole_text(work_id):
    """True when a live-additions.csv row for this work takes its chapter from a "whole text" page."""
    rows = csv.DictReader(open(ADDITIONS, encoding="utf-8"))
    return any(row["id"] == work_id and DROP_SUBPAGES.match(row["rebuilt_title"].split(",")[0].strip())
               for row in rows)


def rebuild_ws(path, work, part_word, keep_whole_text=False):
    """Rebuild a Wikisource work from its saved pages with the same converter the packs use.

    keep_whole_text keeps a "whole text" subpage (left out by default, as the packs leave it out).
    """
    record = json.load(gzip.open(path, "rt", encoding="utf-8"))
    record = {**record, "html": record["main"]["html"], "keep_main_text": True}
    if record.get("subpages"):
        # A "whole text" subpage repeats every chapter on one page; the packs leave it out
        # (build_eu.DROP_SUBPAGES), so the rebuild does too and each chapter finds its twin.
        record["subpages"] = [{"title": s["title"], "html": s["html"]} for s in record["subpages"]
                              if keep_whole_text or not DROP_SUBPAGES.match(s["title"].split("/")[-1].strip())]
    from clean_packs import chapter_kind, clean_work
    chapters = [{"title": title, "body": body, "kind": chapter_kind(title)}
                for title, body in convert_ws.convert(record, work["title"], part_word)]
    # The same clean-up the new packs get: page numbers, banners, navigation lines, editors' chapters.
    cleaned, _ = clean_work({**work, "chapters": chapters})
    return cleaned["chapters"]


def merge_ws(live_chapters, rebuilt, source_set):
    """Repair a Wikisource work chapter by chapter, keeping the live work's choice of chapters.

    The live packs went through build_eu.py's own choices (editors' introductions, notes and
    contents pages left out), which a plain rebuild would undo. So each live chapter is matched
    with its rebuilt twin (same title, or the rebuilt chapter holding most of its words) and
    takes the rebuilt text only when that text keeps all the live words and adds source words.
    Returns: (chapters, rebuilt chapters no live chapter matched, for a person to look at).
    """
    def key(title):
        return re.sub(r"\W+", " ", (title or "").lower()).strip()
    # Titles can repeat ("01" in each part of Madame Bovary), so each title keeps its chapters in
    # order and a live chapter takes the first one with that title not yet taken.
    by_title = {}
    for chapter in rebuilt:
        by_title.setdefault(key(chapter["title"]), []).append(chapter)
    used, merged = set(), []
    source_vocabulary = {word for run in source_set for word in run}
    rebuilt_sets = [shingles(words(chapter["body"])) for chapter in rebuilt]
    for chapter in live_chapters:
        live_set = shingles(words(chapter["body"]))
        twin = next((c for c in by_title.get(key(chapter["title"]), []) if id(c) not in used), None)
        if twin is None and live_set:
            # No twin by title: the rebuilt chapter that holds most of this chapter's words.
            best = max(range(len(rebuilt)), key=lambda i: len(live_set & rebuilt_sets[i]), default=None)
            if best is not None and overlap(live_set, rebuilt_sets[best]) >= 0.5:
                twin = rebuilt[best]
        if twin is not None:
            used.add(id(twin))
            twin_set = shingles(words(twin["body"]))
            keeps_live = overlap(live_set, twin_set) >= 0.98
            live_words = words(chapter["body"])
            if len(live_words) < SHINGLE:
                # A live chapter shorter than one shingle (a poem whose old copy held only its
                # title, "STABAT NUDA ÆSTAS.", Alcyone) is kept when its words open the twin's text.
                keeps_live = " ".join(words(twin["body"])).startswith(" ".join(live_words))
            adds_source = len(twin_set & source_set) > len(live_set & source_set) + 2
            only_source = overlap(twin_set - live_set, source_set) >= 0.98
            if not only_source and overlap(twin_set - live_set, source_set) >= 0.85:
                # The new runs not in the source are only joins (a cast list's heading moved into
                # the chapter title, Revizor): every word of the twin is still a source word.
                only_source = set(words(twin["body"])) <= source_vocabulary
            # Or the rebuilt text drops words the source never had (text a page hides, printed
            # twice by the old converter) while keeping every source word the live text had.
            keeps_source = overlap(live_set & source_set, twin_set) >= 0.995
            drops_extra = len(twin_set - source_set) < len(live_set - source_set)
            if (keeps_live and adds_source and only_source) or (keeps_source and drops_extra and only_source):
                merged.append({**chapter, "body": twin["body"]})
                continue
        merged.append(chapter)
    unmatched = [chapter for chapter in rebuilt if id(chapter) not in used]
    return merged, unmatched


ADDITIONS = os.path.join(HERE, "..", "live-additions.csv")


ROMAN_LINE = re.compile(r"^(?:[IVXLC]+)\.?$", re.M)


def whole_book(rebuilt):
    """A work rebuilt whole from one long page: one copy only, cut into its own chapters.

    *La tía Tula*'s page holds the novel twice (a transcluded copy below the text), and its
    chapters are only a Roman numeral on a line. So the text is cut where its opening comes
    round again, then split at each numeral line; what comes before the first numeral is the
    author's prologue, titled by its own first heading.
    """
    text = "\n\n".join(chapter["body"] for chapter in rebuilt)
    opening = text[:300]
    again = text.find(opening, len(opening))
    if again > 0:
        text = text[:again].rstrip()
    marks = list(ROMAN_LINE.finditer(text))
    if len(marks) < 5:
        return rebuilt
    chapters = []
    front = text[:marks[0].start()].strip()
    if front:
        heading = re.search(r"^(PRÓLOGO|PROLOGUE|PROLOG|PRÓLOGO)\b.*$", front, re.M)
        body = front[heading.start():] if heading else front
        chapters.append({"title": "Prólogo" if heading else "Prologue", "body": body.split("\n\n", 1)[1].strip() if heading else body, "kind": "prologue"})
    for index, mark in enumerate(marks):
        end = marks[index + 1].start() if index + 1 < len(marks) else len(text)
        body = text[mark.end():end].strip()
        if body:
            chapters.append({"title": mark.group(0).rstrip("."), "body": body, "kind": "chapter"})
    return chapters


def apply_additions(work_id, chapters, rebuilt, unmatched):
    """Put back chapters a person found missing from a live work (live-additions.csv).

    Each row names the rebuilt chapter to add, the live chapter it goes after ("^" for the
    start) and its kind; "*" as the rebuilt title takes the whole rebuilt work instead (used
    when the live copy had lost most of the book). Rows were written after reading each
    unmatched chapter: only the author's own text is added, never an editor's page.
    """
    rows = [row for row in csv.DictReader(open(ADDITIONS, encoding="utf-8")) if row["id"] == work_id]
    for row in rows:
        if row["rebuilt_title"] == "*":
            return whole_book(rebuilt)
        source = next((c for c in rebuilt if c["title"] == row["rebuilt_title"]), None)
        if source is None:
            raise ValueError(f"{work_id}: no rebuilt chapter {row['rebuilt_title']!r}")
        added = {**source, "title": row["new_title"] or source["title"], "kind": row["kind"] or "chapter"}
        if row.get("body_file"):
            added["body"] = body_from_file(work_id, row["body_file"], source["body"])
        if row["after_live_title"] == "^":
            chapters = [added] + chapters
            continue
        place = next((i for i, c in enumerate(chapters) if c["title"] == row["after_live_title"]), None)
        if place is None:
            raise ValueError(f"{work_id}: no chapter {row['after_live_title']!r} to add after")
        chapters = chapters[:place + 1] + [added] + chapters[place + 1:]
    return chapters


def body_from_file(work_id, name, rebuilt_body):
    """Read a hand-formatted chapter (live-additions/<name>) and check it adds no word.

    Used where the rebuilt chapter holds the author's text mixed with an editor's lines or
    layout characters (a cast list drawn with brace glyphs): a person formats the author's part
    by hand, and every word of it must appear in the rebuilt chapter, so nothing is invented.
    Errors: ValueError naming the first word the source lacks.
    """
    path = os.path.join(HERE, "..", "live-additions", name)
    body = open(path, encoding="utf-8").read().strip("\n")
    # A word broken over two lines in the scan ("her-" / "moso") counts whole as well.
    joined = re.sub(r"-\s*\n\s*", "", rebuilt_body)
    source = set(words(rebuilt_body)) | set(words(joined))
    extra = [word for word in words(body) if word.lower() not in source]
    if extra:
        raise ValueError(f"{work_id}: {name} has words the source lacks: {extra[:5]}")
    return body


BLOCK_TAGS = ["p", "div", "br", "li", "dd", "dt", "h1", "h2", "h3", "h4", "h5", "h6", "td", "th", "tr",
              "blockquote", "pre", "section", "table", "ul", "ol", "dl", "hr", "center"]


def rendered_text(soup):
    """A page's text as a reader sees it: blocks apart, inline pieces joined.

    get_text(" ") put a space between every inline piece, so "M<sup>me</sup>" read "M me" and a
    big first letter read "N ous" in the source while the book (rightly) reads "Mme" and "Nous";
    the rebuilt text then looked as if it added words the source never had.
    """
    for tag in soup.find_all(BLOCK_TAGS):
        tag.insert_before(" ")
        tag.insert_after(" ")
    # A number set apart in its own span (a page or line number in the margin) is never part of
    # the next word, so it keeps a space on each side ("10" and "e", not "10e").
    for span in soup.find_all("span"):
        if span.get_text().strip().isdigit():
            span.insert_before(" ")
            span.insert_after(" ")
    return soup.get_text("")


def source_words(path):
    """The source's words, without the site's own furniture (same rules as the comparison)."""
    raw = gzip.open(path, "rt", encoding="utf-8").read()
    if path.endswith(".json.gz"):
        record = json.loads(raw)
        # A "whole text" or old-spelling copy ("ДО") repeats the book; the packs leave it out.
        pages = [record["main"]["html"]] + [s["html"] for s in record.get("subpages", [])
                                            if not DROP_SUBPAGES.match(s["title"].split("/")[-1].strip())]
        text = []
        for page in pages:
            soup = BeautifulSoup(page, "lxml")
            # The converter's own rules for hidden text and big first letters, so both sides
            # are read the same way ("N ous" in the source is "Nous" in the book).
            convert_ws.drop_hidden_text(soup)
            convert_ws.join_drop_initials(soup)
            convert_ws.join_spaced_letters(soup)
            convert_ws.drop_footnote_marks(soup)
            convert_ws.drop_line_numbers(soup)
            for selector in (".noprint", ".ws-noexport", ".mw-editsection", ".reference", ".references", ".ws-pagenum", ".pagenum", ".PageNumber", ".numeropagina",
                             "#textdaten", ".ws-header", "style", "script"):
                for node in soup.select(selector):
                    node.decompose()
            text.append(rendered_text(soup))
        return words(" ".join(text))
    soup = BeautifulSoup(raw, "lxml")
    for selector in ("section#titlepage", "section#imprint", "section#colophon", "section#uncopyright",
                     "nav", "section#endnotes", "section#halftitlepage", "head", "style", "script"):
        for node in soup.select(selector):
            node.decompose()
    return words(soup.get_text(" "))


def repair_from_source(work, path, report_row, missing):
    """Rebuild one work from its saved source and keep whichever text is closer to it.

    Inputs: the live work, its source file, the report row to fill and the unmatched list.
    Returns: the chapters to keep (the live ones when the rebuild is no better).
    """
    part_word = "part"
    live_set = shingles(work_words(work["chapters"]))
    source_set = shingles(source_words(path))
    unmatched = []
    # Step 1: rebuild from the saved source.
    if path.endswith(".xhtml.gz"):
        chapters = rebuild_se(path, live_set, part_word, [c["title"] for c in work["chapters"]])
    else:
        rebuilt_ws = rebuild_ws(path, work, part_word)
        chapters, unmatched = merge_ws(work["chapters"], rebuilt_ws, source_set)
        # An addition may come from a "whole text" page when only that page holds it (Huysmans'
        # Notice is printed only on "Texte entier"); those works are rebuilt once more with it.
        if needs_whole_text(work["id"]):
            rebuilt_ws = rebuild_ws(path, work, part_word, keep_whole_text=True)
        chapters = apply_additions(work["id"], chapters, rebuilt_ws, unmatched)
    # Step 2: measure both against the source: how much of it each keeps, and how much of each
    # is found in it. Rebuilt chapters no live chapter matched are listed for a person to read
    # (a lost chapter, or an editor's page rightly left out).
    for chapter in unmatched:
        missing.append([work["id"], chapter["title"], len(chapter["body"].split()),
                        f"{overlap(shingles(words(chapter['body'])), live_set):.2f}", chapter["body"][:200].replace("\n", " ")])
    new_set = shingles(work_words(chapters))
    region = source_set if path.endswith(".json.gz") else (source_set & (new_set | live_set))
    live_kept, new_kept = overlap(region, live_set), overlap(region, new_set)
    live_in, new_in = overlap(live_set, source_set), overlap(new_set, source_set)
    # Better: keeps more of the source and adds nothing it lacks, or keeps as much of it and
    # carries fewer words it lacks (a duplicated or hidden line taken out).
    better = bool(chapters) and (
        (new_kept > live_kept + 0.00005 and new_in >= min(0.99, live_in - 0.002))
        or (new_kept >= live_kept - 0.0002 and new_in > live_in + 0.001))
    report_row.update(source_words=len(source_set), live_words=len(live_set), new_words=len(new_set),
                      live_kept=f"{live_kept:.4f}", new_kept=f"{new_kept:.4f}", live_in_source=f"{live_in:.4f}",
                      new_in_source=f"{new_in:.4f}", decision="rebuilt" if better else "kept")
    return chapters if better else work["chapters"]


COLUMNS = ["id", "pack", "source", "source_words", "live_words", "new_words", "live_kept", "new_kept",
           "live_in_source", "new_in_source", "chapters_before", "chapters_after", "decision", "removed", "fixes",
           "hidden_in_countries", "free_from"]


def main():
    """Repair, clean and block every live work; write the changed ones and the reports."""
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--packs", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--only", nargs="*")
    parser.add_argument("--free-from", help="CSV list of works with free_from (content/classics/free-from.csv)")
    args = parser.parse_args()
    os.makedirs(args.out, exist_ok=True)
    report, missing, free_rows = [], [["id", "rebuilt_title", "words", "share_in_live", "opening"]], []
    for pack_path in sorted(glob.glob(os.path.join(args.packs, "works-*.jsonl.gz"))):
        changed = []
        for line in gzip.open(pack_path, "rt", encoding="utf-8"):
            work = json.loads(line)
            if args.only and work["id"] not in args.only:
                continue
            row = {"id": work["id"], "pack": os.path.basename(pack_path), "chapters_before": len(work["chapters"]),
                   "decision": "no source yet"}
            found = glob.glob(os.path.join(SOURCES, work["id"] + ".*.gz"))
            final = work["chapters"]
            # Step 1: repair the text from its source, where the source can be read.
            if found and found[0].endswith((".xhtml.gz", ".json.gz")):
                row["source"] = os.path.basename(found[0])
                try:
                    final = repair_from_source(work, found[0], row, missing)
                except Exception as error:  # a broken source is reported, never hidden
                    row["decision"] = f"error: {error}"
            elif found:
                row["source"], row["decision"] = os.path.basename(found[0]), "source read by hand"
            # Step 2: the site furniture the new packs lose (scan page numbers, banners,
            # navigation lines, editors' contents pages) comes out of every live work too.
            cleaned, cleaning = clean_work({**work, "chapters": final})
            if cleaning["removed"] and not cleaning["hold"]:
                final = cleaned["chapters"]
                row["decision"] += " and cleaned"
            row["removed"] = "; ".join(f"{name} {count}" for name, count in sorted(cleaning["removed"].items()))
            if cleaning["hold"]:
                row["removed"] += " | check by hand: " + "; ".join(cleaning["hold"])
            # Step 2b: the fixes a person wrote down after reading the book (editors' pages,
            # title pages, contents lists), each listed per book in the report.
            try:
                final, fixes = live_fixes.apply_fixes(work["id"], final)
            except ValueError as error:  # a fix that no longer matches is reported, not skipped quietly
                final, fixes = final, []
                row["decision"] += f" | fix error: {error}"
            if fixes:
                row["decision"] += " and fixed by hand"
                row["fixes"] = " | ".join(fixes)
            # Step 3: the countries where it is still protected, and when each frees it.
            hidden, free_from, everywhere, _reasons = live_blocks.blocks_for(work)
            row.update(hidden_in_countries=";".join(hidden), free_from=free_from, chapters_after=len(final))
            new_work = {**work, "chapters": final}
            if hidden or work.get("hidden_in_countries"):
                new_work["hidden_in_countries"] = hidden
            if free_from:
                new_work["free_from"] = free_from
                free_rows.append([work["id"], work["title"], free_from, everywhere])
            if new_work != work:
                changed.append(new_work)
            report.append(row)
        if changed:
            with gzip.open(os.path.join(args.out, os.path.basename(pack_path)), "wt", encoding="utf-8") as sink:
                for work in changed:
                    sink.write(json.dumps(work, ensure_ascii=False) + "\n")
    with open(os.path.join(args.out, "_rebuild.csv"), "w", newline="", encoding="utf-8") as handle:
        writer = csv.DictWriter(handle, fieldnames=COLUMNS)
        writer.writeheader()
        writer.writerows(report)
    with open(os.path.join(args.out, "_unmatched.csv"), "w", newline="", encoding="utf-8") as handle:
        csv.writer(handle).writerows(missing)
    if args.free_from:
        update_free_from_list(args.free_from, free_rows)


def update_free_from_list(path, rows):
    """Add the live works' free-from dates to the repository list read each 1 January."""
    existing = {}
    if os.path.exists(path):
        with open(path, encoding="utf-8") as handle:
            existing = {row[0]: row for row in csv.reader(handle)}
    header = existing.pop("id", ["id", "title", "free_from", "free_everywhere_from"])
    existing.update({row[0]: row for row in rows})
    with open(path, "w", encoding="utf-8", newline="") as handle:
        writer = csv.writer(handle)
        writer.writerow(header)
        writer.writerows(sorted(existing.values()))


if __name__ == "__main__":
    main()
