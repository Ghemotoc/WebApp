#!/usr/bin/env bash
# Turn the built translations into the final packs (Job 3, 1 Dec 2026).
#
# Who calls it: a person, after tools/build_tr.py.
# What it does:
#   1. ../eu-download/tools/clean_packs.py removes site furniture (report: work/clean_tr/_report.json).
#   2. ../eu-download/tools/add_country_blocks.py copies blocked_countries into hidden_in_countries and
#      carries free_from (research: work/worldwide_tr, a copy of lists/translations__ar-fa.csv with
#      accepted pages filled in), into work/blocks_tr/, so the Arabic and Persian _left_out.csv is kept.
#   3. tools/report_tr.py moves the packs to out/, writes out/_report_tr-<lang>.json and adds the
#      translations' left-out rows to out/_left_out.csv. free_from goes into out/free-from_arfa.csv.
set -euo pipefail
cd "$(dirname "$0")/.."
PY=./.venv/bin/python3
TOOLS=../eu-download/tools
rm -rf work/clean_tr work/blocks_tr
mkdir -p work/clean_tr work/blocks_tr
"$PY" "$TOOLS/clean_packs.py" work/built_tr/tr-*.jsonl.gz --out work/clean_tr --report work/clean_tr/_report.json
"$PY" "$TOOLS/add_country_blocks.py" work/clean_tr/tr-*.jsonl.gz --worldwide work/worldwide_tr \
  --rows work/rows_tr.json --rename work/clean_tr/_report.json --out work/blocks_tr --free-from out/free-from_arfa.csv
"$PY" tools/report_tr.py
