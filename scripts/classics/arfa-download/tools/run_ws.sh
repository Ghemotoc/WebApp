#!/usr/bin/env bash
# Run the Arabic and Persian Wikisource download one step at a time (Job 2, 1 Dec 2026).
# One process at a time, so the wiki never gets more than one request every 2 seconds from us.
# Safe to stop and start again: every step skips what it has already saved.
# Usage: bash tools/run_ws.sh   (from scripts/classics/arfa-download)
set -uo pipefail
cd "$(dirname "$0")/.."
if [ ! -d .venv ]; then python3 -m venv .venv && ./.venv/bin/pip install --quiet beautifulsoup4 lxml; fi
PY=./.venv/bin/python3
mkdir -p raw/logs
# Step 1: the Arabic works that have a page (old and new rows).
"$PY" tools/fetch_ws.py ar >> raw/logs/fetch_ar.log 2>> raw/logs/fetch_ar.err
# Step 2: search the wikis for rows with no address (a person then reviews the candidates).
"$PY" tools/search_ws.py >> raw/logs/search.log 2>> raw/logs/search.err
# Step 3: the Persian works that have a page.
"$PY" tools/fetch_ws.py fa >> raw/logs/fetch_fa.log 2>> raw/logs/fetch_fa.err
echo done >> raw/logs/run.done
