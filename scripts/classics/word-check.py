"""Word-for-word check of every live classic against its pack (story S1-E5-25, 24 Dec 2026).

What it is for: before the laptop's classics files go, prove that every published chapter of every
public classic on the site holds exactly the text of the pack it was loaded from, after exactly the
loader's own cleaning. It only reads; it changes nothing anywhere.

How it compares, without exporting any text (the CTO's seven conditions, 24 Dec 2026):
1. The database works out an md5 per chapter over its published title, a newline and its published
   body. This script works out the same from the pack, after the loader's cleaning (see clean_title
   and clean_body: btrim, Romanian letters, the 120-character title). Only a chapter whose md5
   differs is read, one at a time, and compared in memory.
2. No book text goes into a log or a file. Output: address, chapter number, equal or not, word
   counts and the place (word number) of the first difference. md5s are not text.
3. Only the classics account (public.classics_account_id()), only published, not deleted chapters of
   public, not deleted books; only the tables stories and chapters, and the account's one profile
   (inside classics_account_id()).
4. default_transaction_read_only = on before the first query, and a test that a write is refused.
5. The loader's existing secret, CLASSICS_DATABASE_URL, given as DATABASE_URL; never printed.
6. 200 chapters at a time, by id; a 10 s limit per query; at least 2 s rest; the home page must
   answer within 5 s before each query (the loader's stop rule: three slow tries stop the run).
   Never beside a load or a release: the workflow shares the loader's run group.
7. Carries on after a stop: the state file holds the last book id done and the md5s so far.

Which pack a book comes from: the packs in load order (status/load-order.txt); for each work id the
last pack that gave it chapters wins. A live book is matched by its title and language; when
several works share them, the one whose chapters match wins, else the closest.

Usage: python3 -I scripts/classics/word-check.py --order <load-order.txt> --state <state.json>
         --out <results.tsv> [--books 100] [--rest 2]
Environment: DATABASE_URL (required, never printed), SITE_URL (the home page for the stop rule;
leave out only for a local test database).
Exit: 0 finished or the --books limit reached (the state says where to carry on); 3 a write was not
refused (nothing else ran); 75 the site or the database stayed slow (carry on later); 64 bad input.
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
TRIES = 3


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
    return hashlib.md5((title + "\n" + body).encode("utf-8")).hexdigest()


def words(text):
    return re.findall(r"\w+", text)


def first_difference(a, b):
    """The word number (from 1) where two word lists part, or None when they are the same."""
    for i, (x, y) in enumerate(zip(a, b)):
        if x != y:
            return i + 1
    return None if len(a) == len(b) else min(len(a), len(b)) + 1


class Database:
    """psql, read only, one statement per call; the URL stays in the environment."""

    def __init__(self, site_url):
        self.site_url = site_url

    def site_is_quick(self):
        if not self.site_url:
            return True
        for _ in range(TRIES):
            try:
                request = urllib.request.Request(self.site_url, headers={"User-Agent": "classics-text-checker/1.0"})
                with urllib.request.urlopen(request, timeout=5) as response:
                    if response.status == 200:
                        return True
            except Exception:
                pass
            time.sleep(60)
        return False

    def run(self, sql, check_site=True):
        if check_site and not self.site_is_quick():
            raise TimeoutError("the home page stayed slow")
        for attempt in range(2):
            result = subprocess.run(
                ["psql", os.environ["DATABASE_URL"], "--no-psqlrc", "-X", "-q", "-At", "-F", "\t", "-v", "ON_ERROR_STOP=1",
                 "-c", "set default_transaction_read_only = on", "-c", "set statement_timeout = '10s'", "-c", sql],
                capture_output=True, text=True)
            if result.returncode == 0:
                return [line.split("\t") for line in result.stdout.splitlines() if line]
            if "statement timeout" in result.stderr and attempt == 0:
                time.sleep(10)
                continue
            # psql's own message names the problem, never the URL; a timeout twice stops the run.
            raise TimeoutError(result.stderr.strip().splitlines()[-1] if result.stderr.strip() else "psql failed")
        raise TimeoutError("a query took over 10 s twice")

    def write_is_refused(self):
        result = subprocess.run(
            ["psql", os.environ["DATABASE_URL"], "--no-psqlrc", "-X", "-q", "-At",
             "-c", "set default_transaction_read_only = on", "-c", "update public.stories set title = title where false"],
            capture_output=True, text=True)
        return result.returncode != 0 and "read-only transaction" in result.stderr


def pack_works(order_file):
    """{(title, language): [work, ...]}, the last version of each work id in load order."""
    latest = {}
    for line in open(order_file, encoding="utf-8"):
        pack = line.strip()
        path = os.path.join(PACKS, f"works-{pack}.jsonl.gz")
        if not pack or pack.startswith("#") or not os.path.exists(path):
            continue
        for row in gzip.open(path, "rt", encoding="utf-8"):
            work = json.loads(row)
            if work.get("chapters") and not (work.get("delete") or work.get("withdraw")):
                latest[work.get("id") or (work.get("title"), work.get("language"))] = (pack, work)
    by_title = {}
    for pack, work in latest.values():
        language = work.get("language")
        chapters = [(clean_title(c.get("title"), language), clean_body(c.get("body"), language)) for c in work["chapters"]]
        entry = {"pack": pack, "id": work.get("id"), "language": language,
                 "md5s": [md5(t, b) for t, b in chapters], "chapters": chapters}
        by_title.setdefault((clean_story_title(work.get("title"), language), language), []).append(entry)
    return by_title


def best_match(candidates, live_md5s):
    def score(entry):
        same = sum(1 for p, m in live_md5s.items() if p <= len(entry["md5s"]) and entry["md5s"][p - 1] == m)
        return (same, -abs(len(entry["md5s"]) - len(live_md5s)))
    return max(candidates, key=score) if candidates else None


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--order", required=True)
    parser.add_argument("--state", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--books", type=int, default=0, help="stop after this many books (0: every book)")
    parser.add_argument("--rest", type=float, default=2.0)
    parser.add_argument("--from-story", default="", help="carry on after this book id (from the last run's log)")
    args = parser.parse_args()
    if args.from_story and not re.fullmatch(r"[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}", args.from_story):
        print("--from-story must be a book id.", file=sys.stderr)
        return 64
    if "DATABASE_URL" not in os.environ or args.rest < 2:
        print("DATABASE_URL is missing, or the rest is under 2 s.", file=sys.stderr)
        return 64
    db = Database(os.environ.get("SITE_URL"))
    if not db.write_is_refused():
        print("Stopped: the database did not refuse a write in a read-only session.", file=sys.stderr)
        return 3
    print("A write is refused: the session is read only.")
    packs = pack_works(args.order)
    state = json.load(open(args.state)) if os.path.exists(args.state) else {"last_story": args.from_story, "done": 0}
    out = open(args.out, "a", encoding="utf-8")
    if os.path.getsize(args.out) == 0:
        out.write("address\tchapter\tresult\tlive words\tpack words\tfirst difference (word)\tpack\n")
    started, books, totals = time.time(), 0, {}
    account = "public.classics_account_id()"
    try:
        while not args.books or books < args.books:
            take = min(50, args.books - books) if args.books else 50
            stories = db.run(
                f"select s.id, s.slug, translate(s.title, chr(9) || chr(10), '  '), coalesce(s.language_code, '') from public.stories s "
                f"where s.user_id = {account} and s.visibility = 'public' and s.deleted_at is null "
                f"and s.id > '{state['last_story'] or '00000000-0000-0000-0000-000000000000'}' "
                f"order by s.id limit {take}")
            time.sleep(args.rest)
            if not stories:
                break
            ids = ",".join(f"'{s[0]}'" for s in stories)
            live, last_chapter = {}, "00000000-0000-0000-0000-000000000000"
            while True:
                rows = db.run(
                    f"select c.id, c.story_id, c.position, md5(coalesce(c.published_title, '') || chr(10) || "
                    f"coalesce(c.published_body, '')), c.published_word_count from public.chapters c "
                    f"where c.story_id in ({ids}) and c.status = 'published' and c.deleted_at is null "
                    f"and c.id > '{last_chapter}' order by c.id limit {BATCH}")
                time.sleep(args.rest)
                for chapter_id, story_id, position, digest, word_count in rows:
                    live.setdefault(story_id, {})[int(position)] = (chapter_id, digest, word_count)
                if len(rows) < BATCH:
                    break
                last_chapter = rows[-1][0]
            for story_id, slug, title, language in stories:
                language = language or None
                chapters = live.get(story_id, {})
                entry = best_match(packs.get((title, language), []), {p: c[1] for p, c in chapters.items()})
                books += 1
                state = {"last_story": story_id, "done": state["done"] + 1}
                if entry is None:
                    out.write(f"{slug}\t\tno pack\t\t\t\t\n")
                    totals["no pack"] = totals.get("no pack", 0) + 1
                    continue
                for position in sorted(set(chapters) | set(range(1, len(entry["md5s"]) + 1))):
                    if position not in chapters:
                        result, live_words, pack_words, where = "missing on the site", "", str(len(words(entry["chapters"][position - 1][1]))), ""
                    elif position > len(entry["md5s"]):
                        result, live_words, pack_words, where = "not in the pack", chapters[position][2], "", ""
                    elif chapters[position][1] == entry["md5s"][position - 1]:
                        result, live_words, pack_words, where = "equal", chapters[position][2], "", ""
                    else:
                        # The one place text is read: this chapter, compared in memory, never written out.
                        # base64 without line breaks, so a body's own lines and tabs come through whole.
                        row = db.run(f"select translate(encode(convert_to(coalesce(published_title, '') || chr(10) || "
                                     f"coalesce(published_body, ''), 'UTF8'), 'base64'), chr(10), '') "
                                     f"from public.chapters where id = '{chapters[position][0]}'")
                        time.sleep(args.rest)
                        live_text = words(base64.b64decode(row[0][0]).decode("utf-8") if row else "")
                        pack_text = words("\n".join(entry["chapters"][position - 1]))
                        place = first_difference(live_text, pack_text)
                        result = "differs" if place else "differs only in spaces or marks"
                        live_words, pack_words, where = str(len(live_text)), str(len(pack_text)), str(place or "")
                        del live_text, pack_text
                    totals[result] = totals.get(result, 0) + 1
                    out.write(f"{slug}\t{position}\t{result}\t{live_words}\t{pack_words}\t{where}\t{entry['pack']}\n")
            out.flush()
            json.dump(state, open(args.state, "w"))
    except TimeoutError as stop:
        json.dump(state, open(args.state, "w"))
        print(f"Stopped ({stop}); carry on with from_story {state['last_story']}. Books this run: {books}.", file=sys.stderr)
        print(json.dumps(totals))
        return 75
    print(f"Books this run: {books}, in {time.time() - started:.0f} s; books done in all: {state['done']}; "
          f"last book id: {state['last_story']} (give it as from_story to carry on).")
    print(json.dumps(totals))
    return 0


if __name__ == "__main__":
    sys.exit(main())
