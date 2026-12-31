#!/bin/zsh
# decmissingf rebuild: works, checks, pack (English Fairy Tales held aside until the twin question is answered).
set -e
M=~/Ghemotoc/dec-raw/missingbooks; W=$M/work; R=~/Ghemotoc/classics-bulk-dec; PY=~/Ghemotoc/.venv/bin/python
cd $M && $PY make3.py > /dev/null && mv $W/works/decmissingf/en-dec-english-fairy-tales.json $M/held/
cd $R && git checkout content/classics/tags/classic-tags.jsonl && rm -f content/classics/bulk-2026-11/works-decmissingf.jsonl.gz
$PY scripts/classics/dec-load/readthrough.py $W decmissingf | tail -1
PYTHONPATH=scripts/classics/dec-load $PY scripts/classics/dec-load/complete.py $W decmissingf | tail -1
$PY scripts/classics/dec-load/pack.py $W decmissingf 2>&1 | tail -3
git checkout content/classics/bulk-2026-11/works-histdoc.jsonl.gz
d=$M/sqlf; rm -rf $d; python3 scripts/classics/build-load-sql.py $d content/classics/bulk-2026-11/works-decmissingf.jsonl.gz | tail -1
