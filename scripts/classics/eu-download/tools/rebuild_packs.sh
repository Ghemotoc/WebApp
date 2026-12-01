#!/usr/bin/env bash
# Rebuild every new European pack from the saved pages, clean it and check it word for word.
#
# What it is for: the new-pack check of 1 Dec 2026 (CONTENT thread) fixed the converter in
# build_eu.py and convert_ws.py, so every pack is built again from raw/eu/ with the fixed code.
# Who calls it: a person on the Mac that holds raw/eu/ (the folder is too big for the repository):
#     bash tools/rebuild_packs.sh             # every language except ar and fa
#     bash tools/rebuild_packs.sh de pl       # only these languages
# Arabic and Persian are left out: their own thread builds them with arfa-download.
# Steps, in order:
#   1. tools/move_capped.py sets aside the works cut off at the old 400-page limit, and
#      tools/wsapi_eu.py downloads them again (it skips works already saved).
#   2. tools/build_eu.py builds each language into works_eu/; the works are packed into
#      build_tmp/<lang>.jsonl.gz (French in two halves, fr-1 and fr-2, to keep files small).
#   3. tools/clean_packs.py cleans them into out/ and writes out/_clean_report.json.
#   4. tools/check_new_packs.py compares every packed work with its saved pages: out/_check_new.csv.
# What it writes: out/<lang>.jsonl.gz, out/_report_<lang>.json, out/_clean_report.json,
# out/_check_new.csv, and logs/rebuild_<lang>.log. It never deletes a saved page.
set -euo pipefail
cd "$(dirname "$0")/.."

# The private Python with BeautifulSoup and lxml that run.sh made (made here too if missing).
if [ ! -d .venv ]; then python3 -m venv .venv; fi
./.venv/bin/pip install --quiet beautifulsoup4 lxml
PY=./.venv/bin/python3

LANGS=("$@")
if [ ${#LANGS[@]} -eq 0 ]; then
  LANGS=($("$PY" -c "import json; print(' '.join(k for k in json.load(open('eu/rows.json')) if k not in ('ar', 'fa')))"))
fi
mkdir -p logs build_tmp
# Packs left from an earlier run must not be cleaned again with this run's.
find build_tmp -name '*.jsonl.gz' -delete

# Step 1: works cut off at the old page limit are downloaded again.
echo "== setting aside works cut off at 400 pages"
"$PY" tools/move_capped.py | tee logs/move_capped.log
CAPPED_LANGS=$("$PY" - <<'PYEOF'
import re
log = open("logs/move_capped.log", encoding="utf-8").read().splitlines()
# Every line but the last names "<lang> <file>"; the languages are fetched again.
print(" ".join(sorted({line.split()[0] for line in log[:-1] if line.strip()} - {"ar", "fa"})))
PYEOF
)
for lang in $CAPPED_LANGS; do
  echo "== $lang: downloading the set-aside works again"
  "$PY" tools/wsapi_eu.py eu/rows.json "$lang" >> "logs/$lang.log" 2>> "logs/$lang.err" || echo "$lang: download stopped, see logs/$lang.err"
done

# Step 2: build and pack each language.
for lang in "${LANGS[@]}"; do
  echo "== $lang: building"
  if ! "$PY" tools/build_eu.py "$lang" > "logs/rebuild_$lang.log" 2>&1; then
    echo "$lang: build failed, see logs/rebuild_$lang.log"; continue
  fi
  "$PY" - "$lang" <<'PYEOF'
import glob, gzip, json, shutil, sys
lang = sys.argv[1]
paths = sorted(glob.glob(f"works_eu/{lang}-*.json"))
# French is the biggest pack: two halves keep each file well under GitHub's size limit.
halves = [(f"{lang}-1", paths[: len(paths) // 2]), (f"{lang}-2", paths[len(paths) // 2 :])] if lang == "fr" else [(lang, paths)]
for name, part in halves:
    with gzip.open(f"build_tmp/{name}.jsonl.gz", "wt", encoding="utf-8") as out:
        for path in part:
            out.write(json.dumps(json.load(open(path, encoding="utf-8")), ensure_ascii=False) + "\n")
    print(name, len(part), "works")
shutil.copy(f"works_eu/_report_{lang}.json", f"out/_report_{lang}.json")
PYEOF
done

# Step 3: clean every rebuilt pack into out/ (ar and fa stay as they are there).
echo "== cleaning"
"$PY" tools/clean_packs.py build_tmp/*.jsonl.gz --out out/ --report build_tmp/_clean_report.json
# The report of earlier runs keeps its entries for the languages not rebuilt now (the check reads
# it to find a renamed work's saved page); this run's entries replace theirs.
"$PY" - "${LANGS[@]}" <<'PYEOF'
import json, sys
languages = set(sys.argv[1:])
merged = json.load(open("out/_clean_report.json", encoding="utf-8"))
fresh = json.load(open("build_tmp/_clean_report.json", encoding="utf-8"))
def language_of(work_id, entry):
    return (entry.get("was") or work_id).split("-")[0]
merged = {k: v for k, v in merged.items() if language_of(k, v) not in languages}
merged.update(fresh)
json.dump(merged, open("out/_clean_report.json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print(len(fresh), "works in this run's cleaning report")
PYEOF

# Step 4: the word-for-word check against the saved pages.
echo "== checking"
"$PY" tools/check_new_packs.py "${LANGS[@]}"
echo "== done: out/_check_new.csv"
