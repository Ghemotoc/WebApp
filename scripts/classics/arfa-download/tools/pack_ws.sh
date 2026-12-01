#!/usr/bin/env bash
# Turn the built Arabic and Persian works into the final packs (Job 2, 1 Dec 2026).
#
# Who calls it: a person, after tools/build_ws.py ar fa.
# What it does:
#   1. ../eu-download/tools/clean_packs.py removes site furniture the same way as for every other
#      pack and writes its own removal report (work/clean/_report.json).
#   2. ../eu-download/tools/add_country_blocks.py copies blocked_countries into hidden_in_countries
#      and carries free_from, reading the research lists (work/worldwide: copies of lists/ that
#      build_ws.py writes, with the accepted page's address filled in for rows found by search).
#      Only "Free worldwide" and "Free with blocks" rows go through.
#   3. tools/report_ws.py joins the build, clean and block reports into out/_report_<lang>.json.
# Output: out/ar.jsonl.gz, out/fa.jsonl.gz, out/_report_ar.json, out/_report_fa.json and
# out/free-from_arfa.csv. These replace ../eu-download/out/ar.jsonl.gz and fa.jsonl.gz.
set -euo pipefail
cd "$(dirname "$0")/.."
PY=./.venv/bin/python3
TOOLS=../eu-download/tools
mkdir -p work/clean out
"$PY" "$TOOLS/clean_packs.py" work/built/ar.jsonl.gz work/built/fa.jsonl.gz --out work/clean --report work/clean/_report.json
"$PY" "$TOOLS/add_country_blocks.py" work/clean/ar.jsonl.gz work/clean/fa.jsonl.gz --worldwide work/worldwide \
  --rows work/rows.json --rename work/clean/_report.json --out out --free-from out/free-from_arfa.csv
"$PY" tools/report_ws.py ar fa
