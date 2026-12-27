"""Word-for-word check of every live classic against its pack (story S1-E5-25, 24 Dec 2026).

What it is for: before the laptop's classics files go, prove that every published chapter of every
public classic on the site holds exactly the text of the pack it was loaded from, after exactly the
loader's own cleaning. It only reads; it changes nothing anywhere.

How it compares, without exporting any text (the CTO's seven conditions, 24 Dec 2026):
1. The database works out an md5 per chapter over its published title, a newline and its published
   body. This script works out the same from the pack, after the loader's cleaning (clean_title and
   clean_body: btrim, Romanian letters, the 120-character title). Only md5s and each work's place
   in its pack file stay in memory; a pack's text is read again only for a chapter that differs,
   and that chapter is read from the database, one at a time, and compared in memory.
2. No book text goes into a log or a file. Output: address, chapter number, result, word counts,
   line counts and the places (word number, line number) of the first difference. Errors are told
   in fixed words; nothing the database says is printed.
3. Only the classics account (public.classics_account_id()), only published, not deleted chapters of
   public, not deleted books, and every chapter query names that limit itself; only the tables stories and chapters, and the account's one profile
   (inside classics_account_id()).
4. Every query runs in its own read-only transaction (begin transaction read only ... commit), and
   the database must answer "on" to show transaction_read_only first; nothing is set for the whole
   session, because the pooler may hand a session on. A write must be refused first (25006).
5. The loader's existing secret, CLASSICS_DATABASE_URL, given as DATABASE_URL; never printed.
6. 200 chapters at a time, by book and position; a 10 s limit per query; at least 2 s rest. The load's stop rule:
   the home page over 3 s or failing twice in a row stops the run, and so does a query that takes
   too long twice. Never beside a load or a release: the workflow shares the loader's run group.
7. Carries on after a stop: a book counts as done only once its last chapter is compared, and the
   log's last line gives the book id to start from.
At the end it counts the public classics; a full run (from the start, every book) stops with an
error unless it checked every one.

Which pack a book comes from: the packs in load order (status/load-order.txt); for each work id the
last pack that gave it chapters wins. A live book is matched by its title and language; when
several works share them, the one whose chapters match wins, else the closest.

Usage: python3 -I scripts/classics/word-check.py --order <load-order.txt> --state <state.json>
         --out <results.tsv> [--checked <checked-books.tsv>] [--books 100] [--rest 2] [--from-story <book id>]
With --checked it also writes one line for each book whose every chapter is equal: the book's id and
its fingerprint, a hash worked out from the md5s it just compared (S1-E5-31). No extra query. The
list is what mark-checked.py takes, so that readers may download those books.
Environment: DATABASE_URL (required, never printed), SITE_URL (the home page for the stop rule;
leave out only for a local test database).
A chapter that stops being public or published between the two reads is "changed during the check".
Exit: 0 finished, or the --books limit reached; 1 an error, or a full run that missed books;
3 a write was not refused, or a transaction did not say it was read only; 75 the site or the database stayed slow (carry on
later from the last book id); 64 bad input.
"""
import argparse
import base64
import gzip
import hashlib
import json
import os
import re
import subprocess
import sys
import time
import urllib.request

PACKS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "content", "classics", "bulk-2026-11")
ROMANIAN = {"ro", "ron", "rum", "mo", "mol"}
BATCH = 200
SITE_LIMIT_SECONDS = 3
UUID = r"[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}"
PUBLIC = "s.user_id = public.classics_account_id() and s.visibility = 'public' and s.deleted_at is null"
# Every chapter query names the limit itself (PRIVACY, 24 Dec 2026).
OF_PUBLIC_CLASSIC = f"exists (select 1 from public.stories s where s.id = c.story_id and {PUBLIC})"


class Slow(Exception):
    """The site or the database stayed slow: carry on later (exit 75)."""


class NotReadOnly(Exception):
    """The transaction did not say it was read only: stop at once (exit 3)."""


class Failed(Exception):
    """Any other error (exit 1). Its message is fixed words, never the database's own."""


def uses_romanian_letters(language):
    """public.uses_romanian_letters(): no language means the Romanian default."""
    return language is None or language.lower() in ROMANIAN


def normalise(text, language):
    """public.normalise_letters_for(): the cedilla letters become comma letters for Romanian."""
    text = text or ""
    return text.translate(str.maketrans("şţŞŢ", "șțȘȚ")) if uses_romanian_letters(language) else text


def clean_title(title, language):
    """load-classic.sql: left(normalise_letters_for(btrim(title), language), 120); btrim takes spaces only."""
    return normalise((title or "").strip(" "), language)[:120]


def clean_story_title(title, language):
    """load-classic.sql: a book's title is normalise_letters_for(btrim(title), language), not cut."""
    return normalise((title or "").strip(" "), language)


def clean_body(body, language):
    """load-classic.sql: check_chapter_text_for_language() returns normalise_letters_for(body)."""
    return normalise(body, language)


def md5(title, body):
    return hashlib.md5((title + "\n" + body).encode("utf-8")).digest()


def book_fingerprint(chapters):
    """public.classic_text_fingerprint(), from the md5s that were compared: one line a chapter,
    "<position>:<md5>", in order, joined by a line feed, then SHA-256. chapters: {position: md5 bytes}."""
    return hashlib.sha256("\n".join(f"{p}:{chapters[p].hex()}" for p in sorted(chapters)).encode("utf-8")).hexdigest()


def note_checked_book(checked_file, story_id, chapters, results):
    """One line for a book whose every chapter is equal; nothing for any other book."""
    if checked_file and results and set(results) == {"equal"}:
        with open(checked_file, "a", encoding="utf-8") as checked:
            checked.write(f"{story_id}\t{book_fingerprint(chapters)}\n")


def words(text):
    return re.findall(r"\w+", text)


def lines(text):
    """A chapter's lines with their outer spaces taken off; a poem's line breaks count."""
    return [line.strip() for line in text.split("\n")]


def first_difference(a, b):
    """The place (from 1) where two lists part, or None when they are the same."""
    for i, (x, y) in enumerate(zip(a, b)):
        if x != y:
            return i + 1
    return None if len(a) == len(b) else min(len(a), len(b)) + 1


def error_kind(stderr):
    """Fixed words for what went wrong; the database's own message (host, user) is never shown.
    psql runs with VERBOSITY=sqlstate, so the database answers with codes (57014: cancelled by the
    time limit)."""
    if "57014" in stderr:
        return "query took too long"
    if any(sign in stderr for sign in ("could not connect", "connection to server", "could not translate host",
                                       "password authentication", "timeout expired", "Connection refused")):
        return "connection failed"
    return "other database error"


class Database:
    """psql, read only, one statement per call; the URL stays in the environment."""

    def __init__(self, site_url):
        self.site_url = site_url
        # Only for the local test (word-check.check.sh), and only on 127.0.0.1: stop as if the
        # database were slow after this many queries.
        local = "@127.0.0.1:" in os.environ.get("DATABASE_URL", "")
        self.stop_after = int(os.environ.get("WORD_CHECK_TEST_STOP_AFTER", "0")) if local else 0
        self.queries = 0
        # Only for the local test: wait before the first differing chapter is read, so the test can
        # change that chapter in between (word-check.check.sh).
        pause = os.environ.get("WORD_CHECK_TEST_PAUSE_DIR", "") if local else ""
        self.test_pause = (lambda chapter_id: self._pause(pause, chapter_id)) if pause else None

    def _pause(self, folder, chapter_id):
        self.test_pause = None
        with open(os.path.join(folder, "ready"), "w") as ready:
            ready.write(chapter_id)
        for _ in range(600):
            if os.path.exists(os.path.join(folder, "go")):
                return
            time.sleep(0.2)

    def site_check(self):
        """The load's stop rule: over 3 s or a failure twice in a row stops the run."""
        if not self.site_url:
            return
        for attempt in range(2):
            began = time.time()
            try:
                request = urllib.request.Request(self.site_url, headers={"User-Agent": "classics-text-checker/1.0"})
                with urllib.request.urlopen(request, timeout=10) as response:
                    if response.status == 200 and time.time() - began <= SITE_LIMIT_SECONDS:
                        return
            except Exception:
                pass
            if attempt == 0:
                time.sleep(30)
        raise Slow("the home page was slow or failing twice in a row")

    def psql(self, sql):
        """One read-only transaction for one query: the lock and the time limit end with it."""
        result = subprocess.run(
            ["psql", os.environ["DATABASE_URL"], "--no-psqlrc", "-X", "-q", "-At", "-F", "\t",
             "-v", "ON_ERROR_STOP=1", "-v", "VERBOSITY=sqlstate",
             "-c", "begin transaction read only", "-c", "set local statement_timeout = '10s'",
             "-c", "show transaction_read_only", "-c", sql, "-c", "commit"],
            capture_output=True, text=True)
        if result.returncode == 0:
            first, _, rest = result.stdout.partition("\n")
            if first != "on":
                raise NotReadOnly()
            result.stdout = rest
        return result

    def run(self, sql):
        self.site_check()
        self.queries += 1
        if self.stop_after and self.queries > self.stop_after:
            raise Slow("query took too long")
        for attempt in range(2):
            result = self.psql(sql)
            if result.returncode == 0:
                return [line.split("\t") for line in result.stdout.split("\n") if line]
            kind = error_kind(result.stderr)
            if kind != "query took too long":
                raise Failed(kind)
            if attempt == 0:
                time.sleep(10)
        raise Slow("query took too long")

    def write_is_refused(self):
        result = self.psql("update public.stories set title = title where false")
        if result.returncode != 0 and "25006" in result.stderr:
            return True
        if result.returncode != 0:
            raise Failed(error_kind(result.stderr))
        return False


def pack_works(order_file):
    """{(title, language): [entry, ...]} for the last version of each work id in load order.

    An entry keeps only the chapters' md5s and where the work sits (pack, line number), never its
    text; pack_chapter() reads one chapter again when it is needed.
    """
    latest = {}
    for name in open(order_file, encoding="utf-8"):
        pack = name.strip()
        path = os.path.join(PACKS, f"works-{pack}.jsonl.gz")
        if not pack or pack.startswith("#") or not os.path.exists(path):
            continue
        for number, row in enumerate(gzip.open(path, "rt", encoding="utf-8")):
            work = json.loads(row)
            if not work.get("chapters") or work.get("delete") or work.get("withdraw"):
                continue
            language = work.get("language")
            latest[work.get("id") or (work.get("title"), language)] = {
                "pack": pack, "row": number, "language": language,
                "title": clean_story_title(work.get("title"), language),
                "md5s": [md5(clean_title(c.get("title"), language), clean_body(c.get("body"), language))
                         for c in work["chapters"]]}
            del work
    by_title = {}
    for entry in latest.values():
        by_title.setdefault((entry["title"], entry["language"]), []).append(entry)
    return by_title


def pack_chapter(entry, position):
    """The cleaned title and body of one chapter, read again from its pack file."""
    path = os.path.join(PACKS, f"works-{entry['pack']}.jsonl.gz")
    for number, row in enumerate(gzip.open(path, "rt", encoding="utf-8")):
        if number == entry["row"]:
            chapter = json.loads(row)["chapters"][position - 1]
            return clean_title(chapter.get("title"), entry["language"]), clean_body(chapter.get("body"), entry["language"])
    raise Failed("a pack changed while the check ran")


def best_match(candidates, live_md5s):
    def score(entry):
        same = sum(1 for p, m in live_md5s.items() if p <= len(entry["md5s"]) and entry["md5s"][p - 1] == m)
        return (same, -abs(len(entry["md5s"]) - len(live_md5s)))
    return max(candidates, key=score) if candidates else None


def compare_chapter(db, args, entry, position, chapter_id):
    """Reads one differing chapter from the database and its pack, compares them in memory and
    returns only counts and places: (result, live words, pack words, word, live lines, pack lines, line)."""
    if db.test_pause:
        db.test_pause(chapter_id)
    row = db.run(f"select translate(encode(convert_to(coalesce(c.published_title, '') || chr(10) || "
                 f"coalesce(c.published_body, ''), 'UTF8'), 'base64'), chr(10), '') "
                 f"from public.chapters c where c.id = '{chapter_id}' and c.status = 'published' "
                 f"and c.deleted_at is null and {OF_PUBLIC_CLASSIC}")
    time.sleep(args.rest)
    if not row:
        return "changed during the check", "", "", "", "", "", ""
    live_text = base64.b64decode(row[0][0]).decode("utf-8")
    pack_text = "\n".join(pack_chapter(entry, position))
    lw, pw, ll, pl = words(live_text), words(pack_text), lines(live_text), lines(pack_text)
    word_place, line_place = first_difference(lw, pw), first_difference(ll, pl)
    result = "differs" if word_place else ("differs in lines" if line_place else "differs only in spaces or marks")
    return result, len(lw), len(pw), word_place or "", len(ll), len(pl), line_place or ""


def check(args, db, out, state, totals):
    packs = pack_works(args.order)
    books = 0
    while not args.books or books < args.books:
        take = min(50, args.books - books) if args.books else 50
        stories = db.run(
            f"select s.id, s.slug, translate(s.title, chr(9) || chr(10), '  '), coalesce(s.language_code, '') "
            f"from public.stories s where {PUBLIC} "
            f"and s.id > '{state['last_story'] or '00000000-0000-0000-0000-000000000000'}' order by s.id limit {take}")
        time.sleep(args.rest)
        if not stories:
            break
        ids = ",".join(f"'{s[0]}'" for s in stories)
        # Paged by (book, position, id), the order of the index chapters_story_position_idx, so the
        # query never walks the whole chapters table by id.
        live, after = {}, "('00000000-0000-0000-0000-000000000000', -2147483648, '00000000-0000-0000-0000-000000000000')"
        while True:
            rows = db.run(
                f"select c.id, c.story_id, c.position, md5(coalesce(c.published_title, '') || chr(10) || "
                f"coalesce(c.published_body, '')), c.published_word_count from public.chapters c "
                f"where c.story_id in ({ids}) and c.status = 'published' and c.deleted_at is null "
                f"and {OF_PUBLIC_CLASSIC} and (c.story_id, c.position, c.id) > {after} "
                f"order by c.story_id, c.position, c.id limit {BATCH}")
            time.sleep(args.rest)
            for chapter_id, story_id, position, digest, word_count in rows:
                live.setdefault(story_id, {})[int(position)] = (chapter_id, bytes.fromhex(digest), word_count)
            if len(rows) < BATCH:
                break
            after = f"('{rows[-1][1]}', {int(rows[-1][2])}, '{rows[-1][0]}')"
        for story_id, slug, title, language in stories:
            language = language or None
            chapters = live.get(story_id, {})
            entry = best_match(packs.get((title, language), []), {p: c[1] for p, c in chapters.items()})
            book_lines, results = [], []
            if entry is None:
                book_lines.append(f"{slug}\t\tno pack\t\t\t\t\t\t\t")
                totals["no pack"] = totals.get("no pack", 0) + 1
            else:
                for position in sorted(set(chapters) | set(range(1, len(entry["md5s"]) + 1))):
                    found = ("", "", "", "", "", "")
                    if position not in chapters:
                        result = "missing on the site"
                    elif position > len(entry["md5s"]):
                        result, found = "not in the pack", (chapters[position][2], "", "", "", "", "")
                    elif chapters[position][1] == entry["md5s"][position - 1]:
                        result, found = "equal", (chapters[position][2], "", "", "", "", "")
                    else:
                        result, *found = compare_chapter(db, args, entry, position, chapters[position][0])
                    totals[result] = totals.get(result, 0) + 1
                    results.append(result)
                    book_lines.append("\t".join([slug, str(position), result] + [str(x) for x in found] + [entry["pack"]]))
            # Done only now, after the book's last chapter: a stop above leaves it for next time.
            out.write("\n".join(book_lines) + "\n")
            out.flush()
            note_checked_book(args.checked, story_id, {p: c[1] for p, c in chapters.items()}, results)
            books += 1
            state["last_story"], state["done"] = story_id, state["done"] + 1
            json.dump(state, open(args.state, "w"))
    return books


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--order", required=True)
    parser.add_argument("--state", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--checked", default="", help="also list the books whose every chapter is equal")
    parser.add_argument("--books", type=int, default=0, help="stop after this many books (0: every book)")
    parser.add_argument("--rest", type=float, default=2.0)
    parser.add_argument("--from-story", default="", help="carry on after this book id (from the last run's log)")
    args = parser.parse_args()
    if args.from_story and not re.fullmatch(UUID, args.from_story):
        print("--from-story must be a book id.", file=sys.stderr)
        return 64
    if "DATABASE_URL" not in os.environ or args.rest < 2 or args.books < 0:
        print("DATABASE_URL is missing, the rest is under 2 s, or books is below 0.", file=sys.stderr)
        return 64
    db = Database(os.environ.get("SITE_URL"))
    state = json.load(open(args.state)) if os.path.exists(args.state) else {"last_story": args.from_story, "done": 0}
    full = not args.books and not state["last_story"]
    out = open(args.out, "a", encoding="utf-8")
    if os.path.getsize(args.out) == 0:
        out.write("address\tchapter\tresult\tlive words\tpack words\tfirst different word"
                  "\tlive lines\tpack lines\tfirst different line\tpack\n")
    started, totals = time.time(), {}
    try:
        if not db.write_is_refused():
            print("Stopped: the database did not refuse a write in a read-only session.", file=sys.stderr)
            return 3
        print("A write is refused: the session is read only.")
        books = check(args, db, out, state, totals)
        public = int(db.run(f"select count(*) from public.stories s where {PUBLIC}")[0][0])
    except NotReadOnly:
        print("Stopped: a transaction did not say it was read only. "
              f"Carry on with from_story {state['last_story'] or '(the start)'}.", file=sys.stderr)
        return 3
    except Slow as stop:
        print(f"Stopped: {stop}. Carry on with from_story {state['last_story'] or '(the start)'}.", file=sys.stderr)
        print(json.dumps(totals))
        return 75
    except Failed as stop:
        print(f"Stopped: {stop}. Carry on with from_story {state['last_story'] or '(the start)'}.", file=sys.stderr)
        print(json.dumps(totals))
        return 1
    except Exception as fault:
        # Any other fault: its type only, never its message (it could hold text or a host).
        print(f"Stopped: {type(fault).__name__}. Carry on with from_story {state['last_story'] or '(the start)'}.",
              file=sys.stderr)
        return 1
    print(json.dumps(totals))
    print(f"Books this run: {books}, in {time.time() - started:.0f} s; books checked in all: {state['done']}; "
          f"public classics in the database: {public}; last book id: {state['last_story']} "
          f"(give it as from_story to carry on).")
    if full and state["done"] != public:
        print(f"Stopped: {public} public classics in the database, but {state['done']} checked.", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
