"""decfreedaydawn, decfreedayusdawn: the two new-book packs as built, with the opening-today countries hidden where it is
still 31 December at build time T (earlier than the load, so the list only shrinks in truth)."""
import datetime, gzip, json, sys
from stages import *
T = datetime.datetime.now(UTC).replace(microsecond=0)
report = {}
for pack in ('decfreeday', 'decfreedayus'):
    out = []
    for r in rows(pack):
        F = set(r['hidden_in_countries']); O = opening_new(r)
        r2 = dict(r); r2['hidden_in_countries'] = stage(F, O, T); out.append(r2)
        report[r['id']] = dict(F=sorted(F), O=sorted(O), dawn=r2['hidden_in_countries'])
        print(pack, r['id'], 'opens today:', len(O), 'hidden at dawn extra:', ' '.join(sorted(set(r2['hidden_in_countries']) - F)))
    with gzip.open(f'{PACKS}/works-{pack}dawn.jsonl.gz', 'wt', encoding='utf-8') as f:
        for r2 in out: f.write(json.dumps(r2, ensure_ascii=False) + '\n')
json.dump(dict(T=T.isoformat(), rows=report), open('dawn-new.json', 'w'), ensure_ascii=False, indent=0)
print('built at', T)
