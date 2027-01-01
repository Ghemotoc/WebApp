import json, datetime, gzip
from stages import *
D = json.load(open('dawn-new.json')); T = datetime.datetime.fromisoformat(D['T'])
bad = 0
for pack in ('decfreeday', 'decfreedayus'):
    dawn = {r['id']: set(r['hidden_in_countries']) for r in rows(pack + 'dawn')}
    for r in rows(pack):
        F = set(r['hidden_in_countries']); O = opening_new(r); H = dawn[r['id']]
        for c in O:
            if tztable.MID[c] > T and c not in H: bad += 1; print('OPENS EARLY', r['id'], c)
        if not F <= H: bad += 1; print('LOST A BLOCK', r['id'], F - H)
        if not H <= F | O: bad += 1; print('CLOSES AN OPEN COUNTRY', r['id'], H - F - O)
    # the pack is otherwise the same, byte for byte apart from the list
    for a, b in zip(rows(pack), rows(pack + 'dawn')):
        a2 = dict(a); b2 = dict(b); a2.pop('hidden_in_countries'); b2.pop('hidden_in_countries')
        if a2 != b2: bad += 1; print('OTHER FIELD CHANGED', a['id'])
print('problems:', bad)
