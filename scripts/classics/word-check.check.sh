#!/bin/zsh
# word-check.check.sh: proves that word-check.py (S1-E5-25) finds every damaged chapter and nothing
# else. It loads seven books of one small pack with the real loader and damages six of them in six
# ways (one a poem whose line breaks are gone), then checks: the findings match the damage; a run
# stopped half-way carries on without skipping or repeating a book; a full run counts every public
# classic; a connection error is told in fixed words, without the host or the user.
# Who runs it: a person, against a LOCAL Supabase database only (supabase start), from the repo root:
#   scripts/classics/word-check.check.sh
# It refuses any database that isn't on 127.0.0.1. The seven books stay in the local database
# afterwards (it is a throwaway database); running it again first takes them off (local only).
DB=${CHECK_DB:-postgresql://postgres:postgres@127.0.0.1:54322/postgres}
[[ $DB == *@127.0.0.1:* ]] || { echo "refused: local database only"; exit 2; }
cd ${0:A:h}/../.. || exit 1
S=$(mktemp -d); PACK=${CHECK_PACK:-deckidsh}
q() { psql "$DB" --no-psqlrc -X -q -At -v ON_ERROR_STOP=1 -c "$1"; }
python3 - "$S" "$PACK" <<'EOF'
import gzip, json, sys
S, pack = sys.argv[1:]
works = [json.loads(l) for l in gzip.open(f"content/classics/bulk-2026-11/works-{pack}.jsonl.gz", "rt", encoding="utf-8")]
works = [w for w in works if w.get("chapters") and len(w["chapters"]) >= 2 and not w.get("delete")][:7]
assert len(works) == 7, "the pack needs seven books with two chapters or more"
with gzip.open(f"{S}/works-test.jsonl.gz", "wt", encoding="utf-8") as f:
    for w in works:
        f.write(json.dumps(w, ensure_ascii=False) + "\n")
json.dump([w["title"] for w in works], open(f"{S}/titles.json", "w"), ensure_ascii=False)
EOF
python3 scripts/classics/build-load-sql.py $S/p $S/works-test.jsonl.gz > /dev/null || exit 1
titles=$(python3 -c "import json,sys; print(','.join(\"'\" + t.replace(\"'\", \"''\") + \"'\" for t in json.load(open(sys.argv[1]))))" $S/titles.json)
SID="select id from public.stories where user_id = public.classics_account_id() and deleted_at is null and title ="
# A rerun: take the seven books off first, so the loader adds them afresh (local database only).
q "update public.stories set deleted_at = now() where user_id = public.classics_account_id() and deleted_at is null and title in ($titles)"
for f in $S/p/part-*.sql; do psql "$DB" --no-psqlrc -X -q -v ON_ERROR_STOP=1 -f $f > /dev/null || { echo "the load failed"; exit 1; }; done
python3 - "$S" > $S/damage.sql <<'EOF'
import json, sys
t = [x.replace("'", "''") for x in json.load(open(sys.argv[1] + "/titles.json"))]
sid = lambda i: f"(select id from public.stories where user_id = public.classics_account_id() and deleted_at is null and title = '{t[i]}')"
ch = lambda i, p: f"(select id from public.chapters where story_id = {sid(i)} and position = {p} and deleted_at is null)"
print(f"update public.chapters set published_body = regexp_replace(published_body, '(\\w+)', '\\1x') where id = {ch(0, 1)};")  # 1: one word changed
print(f"update public.chapters set published_title = published_title || ' (changed)' where id = {ch(1, 2)};")       # 2: a title changed
print(f"update public.chapters set deleted_at = now() where id = {ch(2, 2)};")                                     # 3: a chapter gone
print(f"update public.chapters set published_body = published_body || ' and one more' where id = {ch(3, 1)};")    # 4: words added
print(f"update public.chapters set published_body = regexp_replace(published_body, '\\n\\n.*$', '') where id = {ch(4, 2)};")  # 5: the end cut
print(f"update public.chapters set published_body = replace(published_body, chr(10), ' ') where id = {ch(6, 1)};")  # 6: line breaks gone
EOF
psql "$DB" --no-psqlrc -X -q -v ON_ERROR_STOP=1 -f $S/damage.sql > /dev/null || { echo "the damage step failed"; exit 1; }
echo $PACK > $S/order.txt
run() { DATABASE_URL=$DB python3 -I scripts/classics/word-check.py --order $S/order.txt --rest 2 "$@"; }
# A full run, all at once.
run --state $S/state.json --out $S/out.tsv > $S/run.txt 2>&1; rc=$?; cat $S/run.txt
# A run stopped after 4 queries, then carried on from its state file.
WORD_CHECK_TEST_STOP_AFTER=4 run --state $S/state2.json --out $S/out2.tsv > $S/run2a.txt 2>&1; rc2a=$?
run --state $S/state2.json --out $S/out2.tsv > $S/run2b.txt 2>&1; rc2b=$?
# A chapter that stops being published between the two reads (local database only).
mkdir -p $S/pause
WORD_CHECK_TEST_PAUSE_DIR=$S/pause run --state $S/state4.json --out $S/out4.tsv > $S/run4.txt 2>&1 &
pid4=$!
for i in {1..600}; do [ -f $S/pause/ready ] && break; sleep 0.2; done
changed=$(cat $S/pause/ready)
q "update public.chapters set status = 'draft' where id = '$changed'"
changed_at=$(q "select s.slug || chr(9) || c.position from public.chapters c join public.stories s on s.id = c.story_id where c.id = '$changed'")
touch $S/pause/go; wait $pid4; rc4=$?
q "update public.chapters set status = 'published' where id = '$changed'"
print -r -- "$changed_at" > $S/changed.txt
# A database that can't be reached.
DATABASE_URL=postgresql://postgres:postgres@127.0.0.1:1/postgres python3 -I scripts/classics/word-check.py --order $S/order.txt \
  --state $S/state3.json --out $S/out3.tsv --rest 2 > $S/run3.txt 2>&1; rc3=$?
python3 - "$S" "$DB" $rc2a $rc2b $rc3 $rc4 <<EOF
import csv, sys, json, subprocess
S = sys.argv[1]
rows = list(csv.reader(open(S + "/out.tsv"), delimiter="\t"))[1:]
t = json.load(open(S + "/titles.json"))
slug = {}
for title in t:
    r = subprocess.run(["psql", sys.argv[2], "--no-psqlrc", "-X", "-At", "-c",
        "select slug from public.stories where user_id = public.classics_account_id() and deleted_at is null and title = '" + title.replace("'", "''") + "'"],
        capture_output=True, text=True)
    slug[title] = r.stdout.strip()
want = {(slug[t[0]], "1"): "differs", (slug[t[1]], "2"): "differs", (slug[t[2]], "2"): "missing on the site",
        (slug[t[3]], "1"): "differs", (slug[t[4]], "2"): "differs", (slug[t[6]], "1"): "differs in lines"}
mine = {(r[0], r[1]): r[2] for r in rows if r[0] in slug.values()}
bad = 0
for key, result in want.items():
    ok = mine.get(key) == result
    bad += not ok
    print(("ok: " if ok else "WRONG: ") + f"{key[0]} chapter {key[1]} is reported as {mine.get(key)!r}, expected {result!r}")
others = {k: v for k, v in mine.items() if k not in want and v != "equal"}
bad += len(others)
print(("ok: " if not others else "WRONG: ") + f"{len(others)} other chapters of the seven books reported as not equal: {others}")
untouched = [v for k, v in mine.items() if k[0] == slug[t[5]]]
print(("ok: " if untouched and set(untouched) == {"equal"} else "WRONG: ") + f"the untouched book: {len(untouched)} chapters, all equal")
bad += not (untouched and set(untouched) == {"equal"})
poem = [r for r in rows if r[0] == slug[t[6]] and r[1] == "1"][0]
ok = poem[3] == poem[4] and poem[6] != poem[7] and poem[8] != ""
bad += not ok
print(("ok: " if ok else "WRONG: ") + f"the poem: same words ({poem[3]}), lines {poem[6]} live against {poem[7]} in the pack, first different line {poem[8]}")
leak = any(len(c) > 200 for r in rows for c in r)
print(("ok: " if not leak else "WRONG: ") + "no long text in the output")
full = open(S + "/run.txt").read()
m = [l for l in full.splitlines() if "public classics in the database" in l]
ok = bool(m) and m[0].split("books checked in all: ")[1].split(";")[0] == m[0].split("public classics in the database: ")[1].split(";")[0]
bad += not ok
print(("ok: " if ok else "WRONG: ") + "the full run checked every public classic: " + (m[0] if m else "no count line"))
rows2 = list(csv.reader(open(S + "/out2.tsv"), delimiter="\t"))[1:]
once = sorted((r[0], r[1]) for r in rows2) == sorted((r[0], r[1]) for r in rows) and len(set((r[0], r[1]) for r in rows2)) == len(rows2)
codes = (int(sys.argv[3]), int(sys.argv[4]))
ok = once and codes == (75, 0) and {(r[0], r[1]): r[2] for r in rows2} == {(r[0], r[1]): r[2] for r in rows}
bad += not ok
print(("ok: " if ok else "WRONG: ") + f"stopped (exit {codes[0]}) and carried on (exit {codes[1]}): every chapter once, the same results")
err = open(S + "/run3.txt").read()
ok = int(sys.argv[5]) == 1 and "connection failed" in err and "127.0.0.1" not in err and "postgres@" not in err and "psql" not in err
bad += not ok
print(("ok: " if ok else "WRONG: ") + f"an unreachable database: exit {sys.argv[5]}, told as: {err.strip().splitlines()[-1] if err.strip() else ''}")
slug4, pos4 = open(S + "/changed.txt").read().strip().split("\t")
rows4 = {(r[0], r[1]): r[2] for r in csv.reader(open(S + "/out4.tsv"), delimiter="\t")}
ok = int(sys.argv[6]) == 0 and rows4.get((slug4, pos4)) == "changed during the check"
bad += not ok
print(("ok: " if ok else "WRONG: ") + f"a chapter unpublished between the reads: {slug4} chapter {pos4} is {rows4.get((slug4, pos4))!r} (exit {sys.argv[6]})")
sys.exit(1 if bad or leak else 0)
EOF
r=$?; [ $rc = 0 ] || { echo "word-check.py exit $rc"; exit 1; }; exit $r
