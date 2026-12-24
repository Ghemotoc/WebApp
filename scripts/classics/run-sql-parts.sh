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
#   PART_MINUTES   how long one part may take, in minutes (5)
#   PAUSE_SECONDS  the rest between two parts: 20, or 10 while the Read page is quick (20)
#   SIZE_EVERY     log the database's size after every this many parts; 0 never (0). Only the
#                  query pg_database_size(current_database()), the same one SIZE-1 runs.
#   SITE_WAIT_SECONDS  the wait after a slow home page (300; only the tests change it)
# Exit codes: 0 every part ran; 64 a setting is wrong; 75 the site stayed slow, nothing is broken
# and the message says which part to start from; anything else is the failing part's own code.
# Stopping at any moment is safe: each part is one transaction, so a cut-off part leaves nothing.
set -euo pipefail

parts_folder="${1:?Give the folder with the SQL parts.}"
: "${DATABASE_URL:?DATABASE_URL is missing.}"
: "${SITE_URL:?SITE_URL is missing.}"
start_part="${START_PART:-1}"
part_minutes="${PART_MINUTES:-5}"
pause_seconds="${PAUSE_SECONDS:-20}"
site_wait_seconds="${SITE_WAIT_SECONDS:-300}"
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

# Opens the home page once. Succeeds when it answers without an error inside the limit.
site_is_quick() {
  curl --silent --show-error --fail --location --output /dev/null \
    --max-time "$SITE_LIMIT_SECONDS" "$SITE_URL/"
}

# Waits until the site is quick again, or stops the whole run after three slow answers.
# Input: the number of the part that is about to run.
wait_for_quick_site() {
  local try
  for try in $(seq 1 "$TRIES"); do
    if site_is_quick; then return 0; fi
    echo "Home page slow or not answering before part $1 (try $try of $TRIES)."
    if [ "$try" -lt "$TRIES" ]; then sleep "$site_wait_seconds"; fi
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
    -v ON_ERROR_STOP=1 \
    --file "$1" > /dev/null
}

# Runs one part, and tries again only when it gave no answer (time limit or lost connection).
# Inputs: the part's number and its file. Stops the run on a real error or after three tries.
run_part() {
  local attempt status
  for attempt in $(seq 1 "$TRIES"); do
    wait_for_quick_site "$1"
    status=0
    run_part_once "$2" || status=$?
    if [ "$status" -eq 0 ]; then return 0; fi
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

# Step 1: check the settings before anything touches the database.
require_whole_number START_PART "$start_part" 1
require_whole_number PART_MINUTES "$part_minutes" 1
require_whole_number PAUSE_SECONDS "$pause_seconds" 0
require_whole_number SITE_WAIT_SECONDS "$site_wait_seconds" 0
require_whole_number SIZE_EVERY "$size_every" 0

# Step 2: list the parts in run order (sort -V keeps part-1000 after part-999).
mapfile -t parts < <(find "$parts_folder" -maxdepth 1 -name 'part-*.sql' | sort -V)
count="${#parts[@]}"
if [ "$start_part" -gt "$count" ]; then
  echo "start_part is $start_part, but there are only $count parts." >&2
  exit 64
fi

# Step 3: run them one at a time, with a rest in between.
for ((number = start_part; number <= count; number++)); do
  part="${parts[number - 1]}"
  echo "Part $number of $count: $(basename "$part")"
  run_part "$number" "$part"
  if [ "$size_every" -gt 0 ] && [ $(( (number - start_part + 1) % size_every )) -eq 0 ]; then
    echo "Database size after part $number: $(psql "$DATABASE_URL" --no-psqlrc -Atc 'select pg_database_size(current_database())')"
  fi
  if [ "$number" -lt "$count" ]; then sleep "$pause_seconds"; fi
done
echo "Finished: parts $start_part to $count are in."
