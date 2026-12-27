"""Marks the classics that passed the word-for-word check, so readers may download them (S1-E5-31).

What it is for: word-check.py lists the books whose every chapter equals its pack. This script writes
that result into the database through one function, public.set_classic_download_check(), which refuses
a book whose text changed since. A mark opens nothing by itself: the switch classic_downloads and the
rules about rights are asked again at every download.
Who runs it: a person, from Actions > "Mark checked classics" (.github/workflows/mark-checked.yml),
never beside a load or a release. What it writes: one row a book in classic_download_checks, nothing else.

The list (--list) has one book a line, its columns divided by tabs:
  book id, fingerprint            as word-check.py --checked writes them
  answer (may be left out)        yes, or the reason of a no: source, modern_anthem, historical_note,
                                  translator_unclear, text_fault, other
  confirmed (may be left out)     facts a person confirmed for this book, divided by commas:
                                  public_domain_edition, licence_read, ancient_work, old_edition,
                                  free_where_readable, translator_rights_ended

The speed rule of the load (Quinn, 26 Dec 2026): one book at a time, each in its own transaction; it
stops when the home page or a mark takes over 3 s, or fails, twice in a row. The whole list is
checked before the first write. The log holds book ids and numbers, never text or a database message.

Usage: python3 -I scripts/classics/mark-checked.py --list <checked-books.tsv> [--from-line 1] [--rest 0.5]
Environment: DATABASE_URL (required, never printed), SITE_URL (the home page for the stop rule).
Exit: 0 finished; 1 an error; 64 a bad list or setting; 75 the site or the database stayed slow (carry
on later from the line in the log).
"""
import argparse
import importlib.util
import os
import re
import subprocess
import sys
import time

SITE_CHECK_EVERY = 10
SLOW_SECONDS = 3
REASONS = {"source", "modern_anthem", "historical_note", "translator_unclear", "text_fault", "other"}
CONFIRMED = {"public_domain_edition", "licence_read", "ancient_work", "old_edition", "free_where_readable",
             "translator_rights_ended"}


def load_word_check():
    """word-check.py as a module (its name has a hyphen): the stop rule and the fixed error words."""
    path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "word-check.py")
    spec = importlib.util.spec_from_file_location("word_check", path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


word_check = load_word_check()


def read_book(line):
    """One line of the list as (book id, fingerprint, reason or None, confirmed facts), or None when it
    is wrong. Only known words and hex pass, so nothing from the file can become other SQL."""
    columns = line.rstrip("\n").split("\t")
    story_id, fingerprint, answer, confirmed = (columns + ["", "", ""])[:4]
    facts = [fact for fact in confirmed.split(",") if fact]
    reason = None if answer in ("", "yes") else answer
    if (len(columns) > 4 or not re.fullmatch(word_check.UUID, story_id)
            or not re.fullmatch(r"[0-9a-f]{64}", fingerprint)
            or (reason and reason not in REASONS) or not set(facts) <= CONFIRMED):
        return None
    return story_id, fingerprint, reason, facts


def mark_sql(book):
    """The one call that marks a book."""
    story_id, fingerprint, reason, facts = book
    reason_sql = f"'{reason}'" if reason else "null"
    return (f"select public.set_classic_download_check('{story_id}', '{fingerprint}', "
            f"{'false' if reason else 'true'}, {reason_sql}, '{{{','.join(facts)}}}')")


def mark(book):
    """Marks one book in its own transaction. Returns marked, changed (the text isn't the checked one,
    or the book is gone) or slow; raises Failed for any other error."""
    began = time.time()
    result = subprocess.run(
        ["psql", os.environ["DATABASE_URL"], "--no-psqlrc", "-X", "-q", "-At", "-v", "ON_ERROR_STOP=1",
         "-v", "VERBOSITY=sqlstate", "-c", "begin", "-c", "set local statement_timeout = '10s'",
         "-c", mark_sql(book), "-c", "commit"], capture_output=True, text=True)
    if result.returncode == 0:
        return "slow" if time.time() - began > SLOW_SECONDS else "marked"
    # 23514: the text changed since the check. P0002: no such public classic any more.
    if "23514" in result.stderr or "P0002" in result.stderr:
        return "changed"
    kind = word_check.error_kind(result.stderr)
    if kind == "query took too long":
        return "slow"
    raise word_check.Failed(kind)


def mark_with_patience(book):
    """mark(), once more after a rest when it was slow; slow twice in a row stops the run."""
    outcome = mark(book)
    if outcome != "slow":
        return outcome
    time.sleep(10)
    outcome = mark(book)
    if outcome == "slow":
        raise word_check.Slow("marking a book was slow twice in a row")
    return outcome


def read_list(path):
    """Every book of the list; stops with the line number when one is wrong or a book is there twice."""
    books, seen = [], set()
    for number, line in enumerate(open(path, encoding="utf-8"), 1):
        book = read_book(line)
        if book is None or book[0] in seen:
            raise ValueError(f"line {number} of the list is wrong or names a book twice")
        seen.add(book[0])
        books.append(book)
    return books


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--list", required=True)
    parser.add_argument("--from-line", type=int, default=1, help="carry on from this line (from the last log)")
    parser.add_argument("--rest", type=float, default=0.5)
    args = parser.parse_args()
    if "DATABASE_URL" not in os.environ or args.rest < 0.5 or args.from_line < 1:
        print("DATABASE_URL is missing, the rest is under 0.5 s, or from-line is below 1.", file=sys.stderr)
        return 64
    try:
        books = read_list(args.list)
    except ValueError as fault:
        print(f"Nothing was marked: {fault}.", file=sys.stderr)
        return 64
    site = word_check.Database(os.environ.get("SITE_URL"))
    totals = {"marked": 0, "changed": 0}
    line = args.from_line
    try:
        for line in range(args.from_line, len(books) + 1):
            if (line - args.from_line) % SITE_CHECK_EVERY == 0:
                site.site_check()
            outcome = mark_with_patience(books[line - 1])
            totals[outcome] += 1
            if outcome == "changed":
                print(f"Not marked, its text changed since the check: {books[line - 1][0]}")
            time.sleep(args.rest)
    except (word_check.Slow, word_check.Failed) as stop:
        print(f"Stopped: {stop}. Marked {totals['marked']}. Carry on with from_line {line}.", file=sys.stderr)
        return 75 if isinstance(stop, word_check.Slow) else 1
    print(f"Marked {totals['marked']}; not marked because the text changed: {totals['changed']}.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
