"""decmissingg: English Fairy Tales alone, built by make3.py with the rest of decmissingf, held back for the twin
question and let through by the pair the coordinator approved (31 Dec 2026 19:50 UTC)."""
import json, os, shutil
M = os.path.expanduser('~/Ghemotoc/dec-raw/missingbooks'); W = M + '/work'; G = M + '/workg'; I = 'en-dec-english-fairy-tales'
shutil.rmtree(G, ignore_errors=True); os.makedirs(G + '/works/decmissingg'); os.makedirs(G + '/meta/decmissingg'); os.makedirs(G + '/raw', exist_ok=True)
w = json.load(open(f'{M}/held/{I}.json')); w['pack'] = 'decmissingg'
json.dump(w, open(f'{G}/works/decmissingg/{I}.json', 'w'), ensure_ascii=False)
for name in ('_check.json', '_review.json'):
    d = json.load(open(f'{W}/works/decmissingf/{name}'))
    json.dump({I: d[I]}, open(f'{G}/works/decmissingg/{name}', 'w'), ensure_ascii=False)
with open(f'{G}/meta/decmissingg/out-1.jsonl', 'w') as f:
    for line in open(f'{W}/meta/decmissingf/out-1.jsonl'):
        if json.loads(line).get('id') == I: f.write(line)
open(G + '/rows.jsonl', 'w').close()
print('ok', len(w['chapters']), 'chapters')
