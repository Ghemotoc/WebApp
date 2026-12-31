#!/bin/zsh
# decmissingh: chapters, details, the Wikisource records where complete.py reads them, then the checks and the pack.
set -e
M=~/Ghemotoc/dec-raw/missingbooks2; W=$M/work; R=~/Ghemotoc/classics-bulk-dec; PY=~/Ghemotoc/.venv/bin/python
cd $M && $PY g6.py > /dev/null && rm -rf $W/works/decmissingh && $PY make4.py
mkdir -p $W/raw/ws
$PY -c "
import json,os,sys,glob
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/classics-bulk-dec/scripts/classics/dec-load'))
from fetch_ws import page_key; B6 = json.load(open('$M/b6.json'))
for f in glob.glob('$W/works/decmissingh/*.json'):
    if os.path.basename(f).startswith('_'): continue
    w = json.load(open(f)); s = w['_source'][0]
    if s[0] == 'ws':
        json.dump(json.load(open(B6[w['id']][4][3][:-4] + '.json')), open('$W/raw/ws/' + page_key(s[1], s[2]) + '.json', 'w'), ensure_ascii=False)
"
cd $R && git checkout content/classics/tags/classic-tags.jsonl && rm -f content/classics/bulk-2026-11/works-decmissingh.jsonl.gz
$PY scripts/classics/dec-load/readthrough.py $W decmissingh | tail -8
