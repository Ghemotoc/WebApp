"""Build one work JSON per December classic from the downloads (CLASSICS-BULK-DEC, 16 Dec 2026).

Reuses the earlier converters: Wikisource pages go through eu-download/tools/build_eu.chapters_of
(convert_ws drops Wikisource's header, notes, licence boxes and editors' pages), and every text
ends with mdtools (escape_text, split_long, group_small). New here: the plain-text catalogue,
archive.org OCR and eBible converters, and the anthologies (Romanian themed anthologies, regional
"selected works", carol volumes) built from their member lists.
Usage: python3 build.py <work dir> <list dir> <group> [<group> ...]
Output: <work dir>/works/<pack>/<id>.json (the work, without blurb, rating or tags: meta.py adds
them), and <work dir>/works/<pack>/_report.json (built, dropped with the reason).
Rules: only formatting changes (check.py compares every work's words with its source); only the
author's own notes; a work that can't be built is dropped with a plain reason, never guessed.
"""
import csv
import glob
import gzip
import hashlib
import json
import os
import signal
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "..", "eu-download", "tools"))
from fetch_ws import page_key, address  # noqa: E402
from authors import AuthorYears, Dropped, ROOT  # noqa: E402
import pg_text  # noqa: E402
from pg_text import escape_text  # noqa: E402

CATEGORY_OF_KIND = {"poem": "poetry", "essay": "nonfiction_essays", "play": "plays"}
# "Formatting adapted" after the Wikisource credit, in the work's language where earlier packs had it.
ADAPTED = {"ru": "оформление изменено", "pl": "formatowanie dostosowane", "fr": "mise en forme adaptée",
           "de": "Formatierung angepasst", "es": "formato adaptado", "it": "formattazione adattata",
           "pt": "formatação adaptada", "nl": "opmaak aangepast", "ro": "formatare adaptată",
           "sv": "anpassad formatering", "da": "tilpasset formatering", "nb": "tilpasset formatering",
           "no": "tilpasset formatering"}
PART_WORD = {"ru": "часть", "pl": "część", "fr": "partie", "de": "Teil", "es": "parte", "it": "parte",
             "pt": "parte", "nl": "deel", "ro": "partea"}
# A piece of a "selected works" anthology longer than this becomes a work of its own (the list's
# note: "Longer books inside are split out at packing").
OWN_BOOK_CHARACTERS = 150_000


def ws_credit(language, record):
    return (f"Wikisource, CC BY-SA 4.0; {ADAPTED.get(language, 'formatting adapted')}",
            f"https://{record['host']}/w/index.php?oldid={record['revid']}")


def ws_chapters(work_dir, host, page, title, language):
    """The chapters of one Wikisource page and its subpages, and the saved record."""
    import build_eu
    path = os.path.join(work_dir, "raw", "ws", page_key(host, page) + ".json")
    if not os.path.exists(path):
        raise Dropped("not downloaded")
    record = json.load(open(path, encoding="utf-8"))
    if record.get("missing"):
        raise Dropped(f"Wikisource page not found ({host}/wiki/{page})" + (f": {record['reason']}" if record.get("reason") else ""))
    if record.get("capped"):
        raise Dropped("Wikisource book too long for the downloader (over 3,000 pages)")
    chapters, _ = build_eu.chapters_of({**record, "work_id": page_key(host, page)}, title, language)
    if chapters is None:
        raise Dropped("a page did not render on Wikisource")
    if any(build_eu.EDITIONS_PAGE.search(body) for _, body in chapters):
        raise Dropped("Wikisource page lists editions, not the work")
    chapters = [(t, build_eu.FOOTNOTE_MARK.sub("", b).replace("\u2060", "")) for t, b in chapters]  # kept author's notes: see convert_ws
    chapters = [(t[:120], build_eu.safe_text(b)) for t, b in chapters if b.strip()]
    if not chapters:
        raise Dropped("no text came out of the Wikisource page")
    return chapters, record


def finish(chapters, language):
    """Split chapters past the database's limit and join runs of tiny ones."""
    from mdtools import split_long, group_small
    out = []
    for title, body in chapters:
        out.extend(split_long(title or "Text", body, PART_WORD.get(language, "part")))
    return [(t[:120] or "Text", b) for t, b in group_small(out)]



# Collection pages that repeat pieces listed on their own (an edition's index of the whole works).
SPAIN_COLLECTION = re.compile(r"(?i)^(obras( de| completas|$)|comedias( y entremeses)?$|novelas ejemplares|"
                              r"episodios nacionales$|novelas españolas contemporáneas$|ocho comedias)")


def normal_title(title):
    title = re.sub(r"\s*\((\d{4}(-\d{4})?|primera|segunda|tercera)[^)]*\)\s*$", "", title.strip(), flags=re.I)
    return re.sub(r"\W+", " ", title.lower().replace("quixote", "quijote")).strip()


_LIVE_SPANISH = None


def live_spanish():
    """(author, normalised title) of every Spanish work already in a pack, so a piece loads once."""
    global _LIVE_SPANISH
    if _LIVE_SPANISH is None:
        _LIVE_SPANISH = set()
        for pack in glob.glob(os.path.join(ROOT, "content", "classics", "bulk-2026-11", "works-*.jsonl.gz")):
            for line in gzip.open(pack, "rt", encoding="utf-8"):
                work = json.loads(line)
                if work.get("language") == "es":
                    _LIVE_SPANISH.add(normal_title(work["title"]))
    return _LIVE_SPANISH


def spain_members(list_dir, title):
    """The Spain anthology's pieces: one copy of each title, no whole-works index pages, nothing live."""
    rows = [m for m in csv.DictReader(open(os.path.join(list_dir, "anthology-members-spain.csv"), encoding="utf-8"))
            if m["anthology"] == title and address(m["source"])]
    seen, found = set(live_spanish()), []
    for member in rows:
        key = normal_title(member["piece_title"])
        if key in seen or (len(rows) > 10 and SPAIN_COLLECTION.match(member["piece_title"])):
            continue
        seen.add(key)
        died = int(member["author_died"]) if re.fullmatch(r"-?\d+", member["author_died"] or "") else None
        found.append((*address(member["source"]), member["piece_title"], member["author"], died))
    return found

class Builder:
    def __init__(self, work_dir, list_dir):
        self.work_dir, self.list_dir = work_dir, list_dir
        self.rows = [json.loads(line) for line in open(os.path.join(work_dir, "rows.jsonl"), encoding="utf-8")]
        self.resolved = {}
        path = os.path.join(work_dir, "resolved.jsonl")
        if os.path.exists(path):
            for line in open(path, encoding="utf-8"):
                found = json.loads(line)
                self.resolved[found["id"]] = found["source"]
        self.years = AuthorYears(work_dir, list_dir)

    # ---- one row ------------------------------------------------------------------------------
    def base(self, row, author, died):
        kind = row["kind"] if row["kind"] not in ("", "anthology") else ""
        work = dict(id=row["id"], title=row["title"][:120], author=author, author_died=died,
                    language=row["language"], kind=kind, first_published=row["first_published"],
                    group=row["group"], pack=row["pack"])
        if row["hidden_in_countries"]:
            work["hidden_in_countries"] = row["hidden_in_countries"]
        if row["adult"]:
            work["rating"] = "18_plus"
        return work

    def build(self, row):
        record = self.anthem_record(row)
        if record and record.get("force"):
            # The Wikisource page was a list of versions; the words come from the fetched record.
            return self.anthem(row, record)
        try:
            return self.build_source(row)
        except Dropped:
            if record:
                return self.anthem(row, record)
            raise

    def anthem_record(self, row):
        """The words fetched for an anthem (fetch_anthems.py, fetch_national.py), if any."""
        if row.get("kind_raw") != "anthem":
            return None
        path = os.path.join(self.work_dir, "raw", "anthem", row["id"] + ".json")
        if not os.path.exists(path):
            return None
        record = json.load(open(path, encoding="utf-8"))
        return record if record.get("blocks") and not record.get("reject") else None

    def anthem(self, row, record):
        # The blocks a reader picked as the original words ("pick"); the first block otherwise.
        picked = [record["blocks"][i] for i in record.get("pick", [0]) if i < len(record["blocks"])]
        stanzas = []
        for block in picked:
            # Leftover wiki markup (templates, indents, categories, refs) is formatting, not words.
            block = re.sub(r"(?s)<ref[^>]*/>|<ref[^>]*>.*?</ref>", "", block)
            for _ in range(3):
                block = re.sub(r"\{\{(?:lang|lang-[a-z]+|transl|nowrap|small)\|(?:[^{}|]*\|)*([^{}|]*)\}\}", r"\1", block)
                block = re.sub(r"\{\{[^{}]*\}\}", "", block)
            block = re.sub(r"(?m)^\s*[:;]+\s*", "", block)
            block = re.sub(r"^\s*\d=\s*", "", block)
            block = re.sub(r"(?m)^\s*\[\[[a-z-]+:[^\]]*\]\]\s*$", "", block)
            block = re.sub(r"(?m)^\s*(?:\{\||\|\}|\|-|!).*$", "", block)
            for stanza in re.split(r"\n\s*\n", block):
                lines = [escape_text(line.strip()) for line in stanza.split("\n") if line.strip()]
                if lines:
                    stanzas.append("  \n".join(lines))
        row = dict(row, language=record.get("language_fixed") or row["language"],
                   title=record.get("title_fixed") or row["title"])
        author, died, _ = self.years.author_of(row)
        work = self.base(row, author, died)
        host = record["host"]
        site = "Wikisource" if "wikisource" in host else "Wikipedia"
        work["source_title"] = f"{site}, CC BY-SA 4.0; formatting adapted"
        work["source_url"] = record["url"]
        work["_source"] = [("anthem", row["id"])]
        body = "\n\n".join(stanzas)
        cjk = sum(1 for ch in body if "\u3040" <= ch <= "\u9fff")
        if len(body) < (24 if cjk * 2 > len(body) else 80):  # a CJK anthem such as Kimigayo is short
            raise Dropped(f"only {len(body)} characters of anthem words came out")
        work["chapters"] = [{"title": row["title"][:120], "body": body}]
        return [work]

    def build_source(self, row):
        source = self.resolved.get(row["id"]) or row["source"]
        if source["type"] in ("none", "search", "banned"):
            raise Dropped(source.get("why") or f"no source found for \"{row['source_text']}\"")
        if source["type"] == "anthology":
            return self.anthology(row)
        author, died, translator = self.years.author_of(row)
        work = self.base(row, author, died)
        if translator:
            work.update(translator)
        if source["type"] == "ws":
            # "pages": a work spread over pages that are not subpages of one title (volumes).
            pages = source.get("pages") or [source["page"]]
            chapters, record = [], None
            for page in pages:
                part, part_record = ws_chapters(self.work_dir, source["host"], page, row["title"], row["language"])
                chapters += part
                record = record or part_record
            work["source_title"], work["source_url"] = ws_credit(row["language"], record)
            work["_source"] = [("ws", source["host"], page) for page in pages]
        elif source["type"] == "pg":
            chapters, year = pg_text.book(self.work_dir, source["ids"], row["language"])
            work["source_title"] = f"Source edition: {year}" if year else "Source edition: public domain"
            work["source_url"] = f"https://www.gutenberg.org/ebooks/{source['ids'][0]}"
            work["_source"] = [("pg", number) for number in source["ids"]]
        elif source["type"] in ("ia", "gallica", "dbnl", "cervantes", "runeberg"):
            chapters = pg_text.other(self.work_dir, row["id"], source["type"], row["language"])
            # The year of the edition copied, where the source search recorded it (Gallica, DBNL,
            # Cervantes Virtual); otherwise the work's first publication.
            year = source.get("edition_year") or row["first_published"]
            work["source_title"] = f"Source edition: {year}" if year else "Source edition: public domain"
            work["source_url"] = source["url"] if source.get("url", "").startswith("https://") else \
                f"https://archive.org/details/{source.get('item')}"
            work["_source"] = [(source["type"], row["id"])]
        elif source["type"] == "bible":
            chapters = pg_text.bible(self.work_dir, row["id"])
            work["source_title"] = "eBible.org corpus (public domain)"
            work["source_url"] = source["url"]
            work["_source"] = [("bible", row["id"])]
        else:
            raise Dropped(f"source type {source['type']} not handled")
        chapters = finish(chapters, row["language"])
        length = sum(len(b) for _, b in chapters)
        # The floor counts characters: one Chinese or Japanese character carries about a word, so a whole
        # jueju is 20 to 28 of them (18 Dec 2026). Short poems elsewhere go to the readers, who judge them.
        text = "".join(b for _, b in chapters)
        cjk = len(re.findall(r"[\u3040-\u30ff\u3400-\u9fff\uac00-\ud7af]", text)) > length / 2
        floor = 16 if cjk else (80 if row["kind"] in ("poem", "") else 800)
        if length < floor:
            raise Dropped(f"only {length} characters of text came out")
        work["chapters"] = [{"title": t, "body": b} for t, b in chapters]
        return [work]

    # ---- anthologies --------------------------------------------------------------------------
    def members(self, row):
        """The pieces of an anthology row, in list order: (host, page, title, author, died)."""
        title = row["title"]
        found = []
        if row["group"] == "Romanian anthologies":
            for member in csv.DictReader(open(os.path.join(self.list_dir, "anthology-members-ro.csv"), encoding="utf-8")):
                if member["anthology"] == title and address(member["source"]):
                    found.append((*address(member["source"]), member["piece_title"], member["piece_author"], None))
        elif row["group"] == "Christmas carols":
            language = row["language"]
            for member in csv.DictReader(open(os.path.join(self.list_dir, "carol-members.csv"), encoding="utf-8")):
                if member["language"] == language and address(member["source"]):
                    died = int(member["author_died"]) if re.fullmatch(r"-?\d+", member["author_died"] or "") else None
                    found.append((*address(member["source"]), member["title"], member["author"], died))
        elif row["group"] == "Spain":
            found = spain_members(self.list_dir, title)
        else:
            for member in csv.DictReader(open(os.path.join(self.list_dir, "anthology-members-regions.csv"), encoding="utf-8")):
                if member["anthology"] == title and address(member["source"]):
                    died = int(member["author_died"]) if re.fullmatch(r"-?\d+", member["author_died"] or "") else None
                    found.append((*address(member["source"]), member["piece_title"], member["author"], died))
        return found

    def anthology(self, row):
        pieces = self.members(row)
        if not pieces:
            raise Dropped("the anthology's member list is empty")
        author, died, _ = self.years.author_of(row)
        work = self.base(row, author, died)
        work["anthology"] = True
        own_books, chapters, missing, sources, first_record = [], [], [], [], None
        for host, page, piece_title, piece_author, piece_died in pieces:
            try:
                piece_chapters, record = ws_chapters(self.work_dir, host, page, piece_title, row["language"])
            except Dropped as reason:
                missing.append((piece_title, str(reason)))
                continue
            first_record = first_record or record
            sources.append(("ws", host, page))
            size = sum(len(b) for _, b in piece_chapters)
            if size > OWN_BOOK_CHARACTERS and row["group"] != "Romanian anthologies":
                # A long book inside a "selected works" list is loaded as its own work.
                book = self.base(row, author, died)
                book.update(id=row["id"] + "-" + hashlib.sha1(page.encode()).hexdigest()[:8],
                            title=piece_title[:120], anthology_of=row["id"], _source=[("ws", host, page)])
                book["source_title"], book["source_url"] = ws_credit(row["language"], record)
                book["chapters"] = [{"title": t, "body": b} for t, b in finish(piece_chapters, row["language"])]
                own_books.append(book)
                continue
            # One piece is one chapter, its own chapters under ### headings when it has several.
            if len(piece_chapters) == 1:
                chapters.append((piece_title, piece_chapters[0][1]))
            else:
                body = "\n\n".join(f"### {t}\n\n{b}" for t, b in piece_chapters)
                chapters.append((piece_title, body))
        if not chapters and not own_books:
            raise Dropped(f"none of the anthology's {len(pieces)} pieces came out")
        works = list(own_books)
        if chapters:
            work["source_title"] = (f"Wikisource, CC BY-SA 4.0; selection and "
                                    f"{ADAPTED.get(row['language'], 'formatting adapted')}: Robert Stănescu")
            work["source_url"] = ws_credit(row["language"], first_record)[1] if first_record else ""
            work["chapters"] = [{"title": t, "body": b} for t, b in finish(chapters, row["language"])]
            work["_source"] = sources
            work["missing_pieces"] = missing
            works.insert(0, work)
        return works


class TookTooLong(Exception):
    pass


def _too_long(signum, frame):
    raise TookTooLong("build took over 15 minutes")


def main(work_dir, list_dir, groups):
    signal.signal(signal.SIGALRM, _too_long)
    builder = Builder(work_dir, list_dir)
    for group in groups:
        only = set(filter(None, os.environ.get("ONLY", "").split(",")))  # rebuild just these ids
        rows = [row for row in builder.rows if row["group"] == group and (not only or row["id"] in only)]
        if not rows:
            print(f"{group}: no rows"); continue
        out_dir = os.path.join(work_dir, "works", rows[0]["pack"])
        os.makedirs(out_dir, exist_ok=True)
        report = {"group": group, "rows": len(rows), "built": [], "dropped": []}
        resume = os.environ.get("RESUME") == "1"  # keep works already built in this folder
        for row in rows:
            done = os.path.join(out_dir, row["id"] + ".json")
            if resume and os.path.exists(done):
                work = json.load(open(done))
                report["built"].append([work["id"], len(work["chapters"]), sum(len(c["body"]) for c in work["chapters"])])
                continue
            signal.alarm(900)  # one work may not take more than 15 minutes (a runaway pattern on odd markup)
            try:
                for work in builder.build(row):
                    json.dump(work, open(os.path.join(out_dir, work["id"] + ".json"), "w"), ensure_ascii=False)
                    report["built"].append([work["id"], len(work["chapters"]), sum(len(c["body"]) for c in work["chapters"])])
            except Dropped as reason:
                report["dropped"].append([row["id"], row["title"], row["author"], str(reason)])
            except Exception as error:  # a converter crash on one work is reported, not fatal
                report["dropped"].append([row["id"], row["title"], row["author"], f"build error: {error!r}"[:300]])
            finally:
                signal.alarm(0)
        if only:
            print(report["dropped"]); print(f"{group}: {len(report['built'])} rebuilt"); continue
        json.dump(report, open(os.path.join(out_dir, f"_report_{re.sub(r'[^a-z]+', '-', group.lower())}.json"), "w"),
                  ensure_ascii=False, indent=1)
        print(f"{group}: {len(report['built'])} built, {len(report['dropped'])} dropped", flush=True)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2], sys.argv[3:])
