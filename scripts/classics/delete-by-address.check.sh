#!/bin/zsh
# delete-by-address.check.sh: proves the loader's delete step (DELETE-BY-ADDRESS, 24 Dec 2026) removes
# only the page named by its address, and refuses on a missing address, an address that holds no such
# book, a wrong chapter count or a page to keep that isn't whole. Runs the real loader, built by
# build-load-sql.py, inside one transaction that is always rolled back.
# Who runs it: a person, against a LOCAL Supabase database only (supabase start), from the repo root:
#   scripts/classics/delete-by-address.check.sh
# It refuses any database that isn't on 127.0.0.1.
DB=${CHECK_DB:-postgresql://postgres:postgres@127.0.0.1:54322/postgres}
[[ $DB == *@127.0.0.1:* ]] || { echo "refused: local database only"; exit 2; }
S=$(mktemp -d); cd ${0:A:h}/../.. || exit 1
py() { python3 - "$S" "$@"; }
py <<'EOF'
import gzip, json, sys
S = sys.argv[1]
def book(title, translator, n, author="Check Author"):
    return {"id": f"en-check-{title.lower().replace(' ', '-')}-{translator.lower()}", "title": title, "author": author,
            "author_died": 1900, "language": "en", "kind": "novel", "category": "fiction", "rating": "all_ages",
            "first_published": 1890, "blurb": "A check book.", "source_title": "Source edition: 1890",
            "source_url": f"https://example.org/{title.replace(' ', '_')}/{translator}", "translator_name": translator,
            "translator_died": 1900, "translation_rights": "public_domain",
            "chapters": [{"title": f"Chapter {i}", "body": f"Text of chapter {i} of {title} by {translator}."} for i in range(1, n + 1)]}
books = [book("Same Title", "Alpha", 3), book("Same Title", "Beta", 3), book("Keep Book", "Alpha", 2), book("Copy Book", "Alpha", 2)]
with gzip.open(f"{S}/works-books.jsonl.gz", "wt", encoding="utf-8") as f:
    for b in books: f.write(json.dumps(b) + "\n")
def delete(title, address, copy_chapters, keep, translator="Beta"):
    row = {k: v for k, v in book(title, translator, 0).items() if k != "chapters"}
    row.update(chapters=[], delete="check", address=address, copy_chapters=copy_chapters, keep=keep)
    if address is None: row.pop("address")
    return row
keep_ok = {"address": "check-same-alpha", "title": "Same Title", "author": "Check Author", "chapters": 3}
cases = [
    delete("Same Title", "check-same-beta", 3, keep_ok),                                     # 1 deletes Beta only
    delete("Same Title", "check-same-beta", 3, keep_ok),                                     # 2 already deleted
    delete("Copy Book", "check-nowhere", 2, {**keep_ok, "address": "check-keep"}, "Alpha"),  # 3 no page there
    delete("Copy Book", "check-copy", 5, {"address": "check-keep", "title": "Keep Book", "author": "Check Author", "chapters": 2}, "Alpha"),  # 4 wrong count
    delete("Copy Book", "check-copy", 2, {"address": "check-keep", "title": "Keep Book", "author": "Check Author", "chapters": 9}, "Alpha"),  # 5 keep not whole
    delete("Copy Book", "check-same-alpha", 2, {"address": "check-keep", "title": "Keep Book", "author": "Check Author", "chapters": 2}, "Alpha"),  # 6 address holds another book
]
with gzip.open(f"{S}/works-deletes.jsonl.gz", "wt", encoding="utf-8") as f:
    for c in cases: f.write(json.dumps(c) + "\n")
EOF
python3 scripts/classics/build-load-sql.py $S/books $S/works-books.jsonl.gz >/dev/null || exit 1
python3 scripts/classics/build-load-sql.py $S/deletes $S/works-deletes.jsonl.gz >/dev/null || exit 1
# A delete row with no address must be refused by the builder too.
py <<'EOF'
import gzip, json, sys
S = sys.argv[1]
row = json.loads(gzip.open(f"{S}/works-deletes.jsonl.gz", "rt").readline()); row.pop("address")
with gzip.open(f"{S}/works-noaddress.jsonl.gz", "wt") as f: f.write(json.dumps(row) + "\n")
EOF
if python3 scripts/classics/build-load-sql.py $S/noaddr $S/works-noaddress.jsonl.gz >/dev/null 2>&1; then
  echo "FAIL: the builder took a delete row with no address"; exit 1; fi
echo "ok: the builder refuses a delete row with no address"
strip() { for f in "$@"; do sed -E '/^(begin|commit);$/d' $f; done; }
{
  echo "begin;"
  strip $S/books/part-*.sql
  cat <<'SQL'
update public.stories s set slug = case
  when s.title = 'Same Title' and w.translator_name = 'Alpha' then 'check-same-alpha'
  when s.title = 'Same Title' and w.translator_name = 'Beta' then 'check-same-beta'
  when s.title = 'Keep Book' then 'check-keep' when s.title = 'Copy Book' then 'check-copy' end
from public.classic_works w where w.story_id = s.id and s.title in ('Same Title', 'Keep Book', 'Copy Book');
update public.chapters c set status = 'published', published_title = draft_title, published_body = draft_body
from public.stories s where s.id = c.story_id and s.slug like 'check-%';
SQL
  strip $S/deletes/part-*.sql
  echo "select 'LEFT ' || string_agg(slug, ' ' order by slug) from public.stories where slug like 'check-%' and deleted_at is null;"
  echo "rollback;"
} > $S/run.sql
psql "$DB" --no-psqlrc -q -v ON_ERROR_STOP=1 -f $S/run.sql > $S/out.txt 2>&1 || { tail -5 $S/out.txt; echo "FAIL: the run stopped"; exit 1; }
fail=0
expect() { grep -qF -- "$2" $S/out.txt && echo "ok: $1" || { echo "FAIL: $1 (expected \"$2\")"; fail=1; }; }
expect "two pages, one title: only the named address goes" "Same Title: deleted (3 chapters)"
expect "a second run answers that it is done" "Same Title: already deleted"
expect "an address with no page is refused" "Copy Book: NOT deleted, 0 pages match its address"
expect "a wrong chapter count is refused" "Copy Book: NOT deleted, it has 2 live chapters, not 5"
expect "a page to keep that isn't whole is refused" "Copy Book: NOT deleted, the page to keep is not live and complete"
expect "an address holding another book is refused" "Copy Book: NOT deleted, 0 pages match its address, title"
expect "the other pages stay" "LEFT check-copy check-keep check-same-alpha"
rm -rf $S; exit $fail
