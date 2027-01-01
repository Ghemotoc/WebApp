#!/usr/bin/env bash
# Run the classics SQL parts one after another, gently, so the live site stays quick for readers.
#
# What it is for: on 23 Dec 2026 the live site stopped answering while a classics load was writing,
# so TECHNOLOGY asked for a slower loader that watches the site and stops by itself.
# Who calls it: the "Run the SQL parts in order" step of .github/workflows/load-classics.yml.
# What it calls next: psql for each part, and curl for the home page before each part.
# Input: the folder that holds part-001.sql, part-002.sql and so on.
# Settings (environment):
#   DATABASE_URL   the database to load into (required; never printed)
#   SITE_URL       the live site, for the home page check (required)
#   START_PART     the first part to run, to carry on from a stopped run (1)
#   END_PART       the last part to run; 0 or empty runs to the last part (0). A run that ends early
#                  says which part to start from next (the coordinator, 1 Jan 2027)
#   PART_MINUTES   how long one part may take, in minutes (5)
#   PAUSE_SECONDS  the rest between two parts: 20, or 10 while the Read page is quick (20)
#   SIZE_EVERY     log the database's size after every this many parts; 0 never (0). Only the
#                  query pg_database_size(current_database()), the same one SIZE-1 runs.
#   SITE_WAIT_SECONDS  the wait after a slow home page (300; only the tests change it)
#   SITE_SHORT_WAIT_SECONDS  the wait after a first 503 in a row (60; only the tests change it)
# Exit codes: 0 every part ran; 64 a setting is wrong; 70 the vacuum after a part without revision failed; 75 the site stayed slow, nothing is broken
# and the message says which part to start from; anything else is the failing part's own code.
# Stopping at any moment is safe: each part is one transaction, so a cut-off part leaves nothing.
set -euo pipefail

parts_folder="${1:?Give the folder with the SQL parts.}"
: "${DATABASE_URL:?DATABASE_URL is missing.}"
: "${SITE_URL:?SITE_URL is missing.}"
start_part="${START_PART:-1}"
end_part="${END_PART:-0}"
part_minutes="${PART_MINUTES:-5}"
pause_seconds="${PAUSE_SECONDS:-20}"
site_wait_seconds="${SITE_WAIT_SECONDS:-300}"
answers_file="$(mktemp)"   # what psql answers for the part just run (print_part_answers)
site_short_wait_seconds="${SITE_SHORT_WAIT_SECONDS:-60}"
# The status of the last home page check (000 when there was no answer); site_is_quick sets it.
last_site_status=000
# Whether the last home page answer was a 503 naming Cloudflare error 1102; describe_answer sets it.
last_was_1102=0
# Counted for the line at the end of the run (Quinn, 26 Dec 2026): home page checks and 1102 answers.
home_checks=0
answers_1102=0
# A home page check counts only when /robots.txt answers as text/plain with a "User-agent" line,
# which shows the site's server part runs (Quinn, 26 Dec 2026). The others are "server part off":
# written down, not counted, and no reason to stop.
checks_counted=0
checks_not_counted=0
size_every="${SIZE_EVERY:-0}"

# The home page has to answer within this many seconds before a part may run.
readonly SITE_LIMIT_SECONDS=5
# How many times the home page, or a part that gave no answer, is tried before the run stops.
readonly TRIES=3

# Stops with a plain message when a setting is not a whole number.
# Inputs: the setting's name, its value and the smallest value allowed.
require_whole_number() {
  if ! printf '%s' "$2" | grep -Eq '^(0|[1-9][0-9]{0,4})$' || [ "$2" -lt "$3" ]; then
    echo "$1 must be a whole number, $3 or more." >&2
    exit 64
  fi
}

# Takes every IP address (IPv4, and IPv6 with at least three colons) out of a line, because the
# run's log is public. Input: standard input. Output: the same text with "[address left out]".
strip_addresses() {
  sed -E -e 's/([0-9]{1,3}\.){3}[0-9]{1,3}/[address left out]/g' \
    -e 's/([0-9A-Fa-f]{0,4}:){3,7}[0-9A-Fa-f]{0,4}/[address left out]/g'
}

# The value of one header in the last answer of a saved header file (after redirects), or "none".
# Inputs: the header file and the header's name (any case).
header_value() {
  local value
  value=$(awk -v name="$2" 'BEGIN { name = tolower(name) }
    /^HTTP\// { found = "" }
    { line = $0; sub(/\r$/, "", line); split(line, pair, ":")
      if (tolower(pair[1]) == name) { found = substr(line, length(pair[1]) + 2); sub(/^ +/, "", found) } }
    END { print found }' "$1")
  printf '%s' "${value:-none}" | cut -c1-120 | strip_addresses
}

# Writes what a home page answer other than 200 said, for the run's log (William, 26 Dec 2026):
# the status, the cf-ray, server and retry-after headers, the page's title and a Cloudflare error
# code (such as 1015 or 1020) when the page names one. No IP address is written.
# Inputs: the status, the saved header file and the saved page.
describe_answer() {
  local title code
  title=$(tr '\r\n' '  ' < "$3" | grep -oiE '<title[^>]*>[^<]*</title>' | head -1 \
    | sed -E 's/<[^>]*>//g; s/^ +//; s/ +$//' | cut -c1-120 || true)
  code=$(tr '\r\n' '  ' < "$3" | sed -E 's/<[^>]*>/ /g' \
    | grep -oiE '(error( code)?|cf-error-code)[: ]+1[0-9]{3}' | grep -oE '1[0-9]{3}' | head -1 || true)
  last_was_1102=0
  if [ "$1" = "503" ] && { [ "${code:-}" = "1102" ] || grep -q 'error code: 1102' "$3"; }; then last_was_1102=1; fi
  echo "Home page answer at $(date -u +%H:%M:%S) UTC: status $1; cf-ray $(header_value "$2" cf-ray);" \
    "server $(header_value "$2" server); retry-after $(header_value "$2" retry-after);" \
    "title \"$(printf '%s' "${title:-none}" | strip_addresses)\"; Cloudflare error code ${code:-none}."
  # The first 300 letters of a 503 page as plain text on one line (Quinn, 26 Dec 2026).
  if [ "$1" = "503" ]; then
    echo "Home page 503 text: $(tr '\r\n\t' '   ' < "$3" | sed -E 's/<(script|style)[^>]*>[^<]*<\/(script|style)>/ /g; s/<[^>]*>/ /g; s/&nbsp;/ /g; s/ +/ /g; s/^ //' \
      | strip_addresses | cut -c1-300)"
  fi
}

# Asks /robots.txt once, with each home page check. Succeeds when it answers as text/plain (not an
# HTML error page) and any line of it starts with "User-agent" (the real file opens with comments).
server_part_is_on() {
  local robots type
  robots=$(mktemp)
  type=$(curl --silent --location --max-time 5 --output "$robots" --write-out '%{content_type}' \
    "$SITE_URL/robots.txt" 2>/dev/null || true)
  if [[ "$type" =~ ^text/plain ]] && LC_ALL=C grep -qE $'^(\xef\xbb\xbf)?[[:space:]]*User-agent' "$robots"; then
    rm -f "$robots"; return 0
  fi
  rm -f "$robots"; return 1
}

# Opens the home page once. Succeeds when it answers with a 2xx inside the limit, the same answers
# curl --fail let through. Anything else is described in the log first.
site_is_quick() {
  local headers page status code=0
  home_checks=$((home_checks + 1))
  last_was_1102=0
  headers=$(mktemp)
  page=$(mktemp)
  status=$(curl --silent --show-error --location --output "$page" --dump-header "$headers" \
    --write-out '%{http_code}' --max-time "$SITE_LIMIT_SECONDS" "$SITE_URL/") || code=$?
  last_site_status="${status:-000}"
  if [ "$code" -ne 0 ]; then last_site_status=000; fi
  local counted=1
  if server_part_is_on; then
    checks_counted=$((checks_counted + 1))
  else
    counted=0
    checks_not_counted=$((checks_not_counted + 1))
    echo "Home page check: server part off (/robots.txt not text/plain with a \"User-agent\" line); not counted."
  fi
  if [ "$code" -eq 0 ] && [[ "$status" =~ ^2[0-9][0-9]$ ]]; then
    rm -f "$headers" "$page"
    return 0
  fi
  if [ "$code" -ne 0 ]; then echo "Home page check: curl stopped with code $code."; fi
  describe_answer "${status:-000}" "$headers" "$page"
  if [ "$last_was_1102" = 1 ] && [ "$counted" = 1 ]; then answers_1102=$((answers_1102 + 1)); fi
  rm -f "$headers" "$page"
  return 1
}

# After a home page 1102, asks /discover once (Quinn, 26 Dec 2026): it passes with a 200 within 3 s.
discover_is_quick() {
  local answer
  answer=$(curl --silent --location --output /dev/null --write-out '%{http_code} %{time_total}' \
    --max-time 3 "$SITE_URL/discover" || true)
  echo "Discover check after the 1102: ${answer:-no answer}."
  [ "${answer%% *}" = "200" ]
}

# The line at the end of every run, finished or stopped.
print_check_counts() {
  echo "Home page checks: $checks_counted counted, $checks_not_counted not counted (server part off); Cloudflare 1102 answers: $answers_1102."
}
trap print_check_counts EXIT

# Waits until the site is quick again, or stops the whole run after three slow answers.
# The wait is 60 seconds after a first 503 in a row and 5 minutes after a second one, or after any
# other failure such as a timeout (Quinn, 26 Dec 2026). The three tries stay the same.
# A home page 503 naming Cloudflare error 1102 asks /discover at once: a 200 within 3 s lets the part
# run; otherwise the round counts as failed: 60 s, then 5 minutes, then the stop (Quinn, 26 Dec 2026).
# Input: the number of the part that is about to run.
wait_for_quick_site() {
  local try wait in_a_row=0
  for try in $(seq 1 "$TRIES"); do
    if site_is_quick; then return 0; fi
    if [ "$last_was_1102" = 1 ] && discover_is_quick; then
      echo "Home page 1102 before part $1, but /discover answered: going on."
      return 0
    fi
    echo "Home page slow or not answering before part $1 (try $try of $TRIES)."
    if [ "$last_site_status" = "503" ]; then in_a_row=$((in_a_row + 1)); else in_a_row=0; fi
    if [ "$in_a_row" -eq 1 ]; then wait="$site_short_wait_seconds"; else wait="$site_wait_seconds"; fi
    if [ "$try" -lt "$TRIES" ]; then
      echo "Waiting $wait seconds before the next try."
      sleep "$wait"
    fi
  done
  echo "Stopped: the live site is slow. Once it is healthy, run again with start_part $1." >&2
  exit 75
}

# Runs one SQL file. The database ends a stuck statement itself just before our own limit: when only
# psql is stopped here, its work can stay alive in the database and keep holding rows.
# Input: the file. Returns psql's code, or 124 or 137 when the time limit stopped it.
run_part_once() {
  local limit_seconds=$((part_minutes * 60))
  timeout --kill-after=30 "$limit_seconds" psql "$DATABASE_URL" --quiet --no-psqlrc \
    -v ON_ERROR_STOP=1 --no-align --tuples-only \
    --file "$1" > "$answers_file"
}

# Prints, after a part, what the loader's own calls answered (the coordinator, 26 Dec 2026): how
# many rows saved, how many were already right, and the title and language of every row that was
# not found or changed nothing. It reads only the part file and the answers psql gave back: no new
# query on the database. Every call line of the part (load_classic, fix_classic_author,
# copy_by_address, rating_by_address, fill_classic_author_details) gives one answer line, in order.
# Inputs: the part's number and its file.
print_part_answers() {
  python3 - "$2" "$answers_file" "$1" <<'PY' || echo "Part $1 answers: could not be read."
import json, re, sys
part, answers, number = sys.argv[1], sys.argv[2], sys.argv[3]
calls = []
for line in open(part, encoding="utf-8"):
    line = line.rstrip("\n")
    found = re.match(r"select pg_temp\.load_classic\(\$(w[0-9a-f]+)\$(.*)\$\1\$", line)
    if found:
        row = json.loads(found.group(2))
        calls.append((row.get("title", "?"), row.get("language", "?")))
    elif re.match(r"select (pg_temp\.(fix_classic_author|copy_by_address|rating_by_address)|public\.fill_classic_author_details)\(", line):
        calls.append((None, "-"))
lines = open(answers, encoding="utf-8").read().split("\n")[:len(calls)]
saved = right = 0
problems, removed = [], []
for (title, language), answer in zip(calls, lines):
    said = answer.split(": ", 1)[1] if ": " in answer else answer
    title = title or (answer.split(": ", 1)[0] if ": " in answer else "?")
    if re.search(r"skipped", said):   # the move guard or a chapter left out (Quinn, 1 Jan 2027)
        problems.append(f"{title} ({language}): {said.strip()}")
    elif re.search(r"already right|already deleted|nothing to fix", said):
        right += 1
    elif re.search(r"not found|nothing to|nothing filled|set nothing|NOT |no such|not loaded", said) or not said.strip():
        problems.append(f"{title} ({language}): {said.strip() or 'no answer'}")
    else:
        saved += 1
        if re.search(r"[1-9][0-9]* (chapters )?removed", said):
            removed.append(f"{title} ({language}): {said.strip()}")
print(f"Part {number} answers: {saved} saved, {right} already right, {len(problems)} not found or unchanged (of {len(calls)}).")
for item in problems:
    print(f"  not found or unchanged: {item}")
for item in removed:
    print(f"  chapters removed: {item}")
PY
}

# Runs one part, and tries again only when it gave no answer (time limit or lost connection).
# Inputs: the part's number and its file. Stops the run on a real error or after three tries.
run_part() {
  local attempt status
  for attempt in $(seq 1 "$TRIES"); do
    wait_for_quick_site "$1"
    status=0
    run_part_once "$2" || status=$?
    if [ "$status" -eq 0 ]; then print_part_answers "$1" "$2"; return 0; fi
    # 124 and 137: stopped by the time limit; 2: the connection was lost.
    if [ "$attempt" -eq "$TRIES" ] || { [ "$status" -ne 124 ] && [ "$status" -ne 137 ] && [ "$status" -ne 2 ]; }; then
      echo "Part $1 failed (code $status). Run again with start_part $1 once it is fixed." >&2
      exit "$status"
    fi
    # The part's statement can go on in the database for up to its own limit (part_minutes x 60
    # - 10 seconds, set inside the part), holding its rows; a quick retry would wait on them and
    # stop at the 60-second lock limit. So wait one part's length first (the CTO, 24 Dec 2026).
    echo "Part $1 gave no answer (code $status); trying it again in $((part_minutes * 60)) seconds."
    sleep "$((part_minutes * 60))"
  done
}

# A part whose rows keep no revision ("no_revision": true, load-classic.sql Step 1b3; Quinn, 1 Jan 2027)
# rewrites many chapters in place, so after it the chapters table is vacuumed as its own command,
# outside the part's transaction: a plain vacuum, never "vacuum full". The database ends a statement
# after about 2 minutes, so the vacuum gets 15 minutes in its own psql session, and the limit is reset
# after it. It runs gently (vacuum_cost_delay 2ms) and with truncate false, so it never takes the full
# lock that would make readers wait (Quinn, 1 Jan 2027). A failed vacuum, or one psql answers with "skipping" (a warning with code 0), stops the run.
# The log gets the part's seconds, the vacuum's seconds and the database's size before and after.
# Input: the part's file (build-load-sql.py writes the row as JSON with a space: "no_revision": true, or "line_ends").
# Only the call lines count: every part also carries load-classic.sql, whose notes name the field.
part_keeps_no_revision() {
  grep -Eq '^select pg_temp\.load_classic\(.*"no_revision": *(true|"line_ends")' "$1"
}
database_size() {
  psql "$DATABASE_URL" --no-psqlrc -Atc 'select pg_database_size(current_database())'
}
vacuum_chapters() {
  local started said code=0
  started=$(date +%s)
  said=$(psql "$DATABASE_URL" --no-psqlrc --quiet -v ON_ERROR_STOP=1 \
    -c "set statement_timeout = '15min'" -c "set vacuum_cost_delay = '2ms'" \
    -c 'vacuum (truncate false) public.chapters' -c 'reset vacuum_cost_delay' -c 'reset statement_timeout' 2>&1) || code=$?
  if [ "$code" -ne 0 ] || printf '%s' "$said" | grep -qi 'skipping'; then
    echo "Part $1: the vacuum of public.chapters did not run (code $code): $(printf '%s' "$said" | tr '\n' ' ' | strip_addresses | cut -c1-300)" >&2
    echo "Stopped after part $1: its rows are in; run again with start_part $(( $1 + 1 )) once the vacuum works." >&2
    exit 70
  fi
  echo "Part $1: vacuum of public.chapters took $(( $(date +%s) - started )) seconds."
}

# Step 1: check the settings before anything touches the database.
require_whole_number START_PART "$start_part" 1
require_whole_number END_PART "$end_part" 0
require_whole_number PART_MINUTES "$part_minutes" 1
require_whole_number PAUSE_SECONDS "$pause_seconds" 0
require_whole_number SITE_WAIT_SECONDS "$site_wait_seconds" 0
require_whole_number SITE_SHORT_WAIT_SECONDS "$site_short_wait_seconds" 0
require_whole_number SIZE_EVERY "$size_every" 0

# Step 2: list the parts in run order (sort -V keeps part-1000 after part-999).
mapfile -t parts < <(find "$parts_folder" -maxdepth 1 -name 'part-*.sql' | sort -V)
count="${#parts[@]}"
if [ "$start_part" -gt "$count" ]; then
  echo "start_part is $start_part, but there are only $count parts." >&2
  exit 64
fi
last_part=$count
if [ "$end_part" -gt 0 ]; then
  if [ "$end_part" -lt "$start_part" ] || [ "$end_part" -gt "$count" ]; then
    echo "end_part is $end_part, but it must be between start_part $start_part and the last part $count." >&2
    exit 64
  fi
  last_part=$end_part
fi

# Step 3: run them one at a time, with a rest in between.
for ((number = start_part; number <= last_part; number++)); do
  part="${parts[number - 1]}"
  echo "Part $number of $count: $(basename "$part")"
  if part_keeps_no_revision "$part"; then
    echo "Part $number: database size before: $(database_size)"
    part_started=$(date +%s)
    run_part "$number" "$part"
    echo "Part $number: took $(( $(date +%s) - part_started )) seconds (no revision kept)."
    vacuum_chapters "$number"
    echo "Part $number: database size after the vacuum: $(database_size)"
  else
    run_part "$number" "$part"
  fi
  if [ "$size_every" -gt 0 ] && [ $(( (number - start_part + 1) % size_every )) -eq 0 ]; then
    echo "Database size after part $number: $(psql "$DATABASE_URL" --no-psqlrc -Atc 'select pg_database_size(current_database())')"
  fi
  if [ "$number" -lt "$last_part" ]; then sleep "$pause_seconds"; fi
done
if [ "$last_part" -lt "$count" ]; then
  echo "Finished: parts $start_part to $last_part of $count are in; carry on with start_part $(( last_part + 1 ))."
else
  echo "Finished: parts $start_part to $count are in."
fi
