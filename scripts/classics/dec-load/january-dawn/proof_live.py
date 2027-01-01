import json, datetime, sys
from stages import *
pack = sys.argv[1]; D = json.load(open(f'dawn-{pack}.json')); T = datetime.datetime.fromisoformat(D['T']); bad = 0
dawn = {r['id']: r for r in rows(pack + 'dawn')}
for r in rows(pack):
    v = D['rows'][r['id']]; live, F, H = set(v['live']), set(r['hidden_in_countries']), set(dawn[r['id']]['hidden_in_countries'])
    for c in live - F:
        if tztable.MID[c] > T and c not in H: bad += 1; print('OPENS EARLY', r['id'], c)
    if not F <= H: bad += 1; print('LOST A BLOCK', r['id'])
    if not H <= F | live: bad += 1; print('CLOSES AN OPEN COUNTRY', r['id'], H - F - live)
    a = dict(r); b = dict(dawn[r['id']]); a.pop('hidden_in_countries'); b.pop('hidden_in_countries')
    if a != b: bad += 1; print('OTHER FIELD CHANGED', r['id'])
print(pack, 'problems:', bad)
