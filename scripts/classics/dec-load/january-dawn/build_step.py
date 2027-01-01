"""One flags pack for all four January packs at UTC step time S: hidden = F | (O & still 31 Dec at S).
F = the approved list (the packs as built). O = as in the dawn builds (dawn-*.json). For the 22 new books Canada is not in O
(country-rules.csv: no revival, deaths up to 1971 stay free). Load only after S. At the last step hidden == F."""
import datetime, gzip, json, sys
from stages import *
name, hhmm = sys.argv[1], sys.argv[2]
S = datetime.datetime(2027, 1, 1, int(hhmm[:2]), int(hhmm[3:]), tzinfo=UTC)
KEYS = ('id', 'title', 'author', 'author_died', 'language', 'source_url')
new = json.load(open('dawn-new.json'))['rows']
out, proof = [], []
for pack in ('decfreedayus', 'decfreeday', 'decjanuary', 'decjanuaryopen'):
    D = new if pack.startswith('decfreeday') else json.load(open(f'dawn-{pack}.json'))['rows']
    for r in rows(pack):
        F = set(r['hidden_in_countries']); O = set(D[r['id']]['O'])
        if pack.startswith('decfreeday') and int(r['author_died']) <= 1971: O.discard('CA')
        H = stage(F, O, S)
        row = {k: r[k] for k in KEYS if k in r}
        row.update(details_only=True, flags_only=True, chapters=[], hidden_in_countries=H, free_from=r.get('free_from'))
        if 'rights_note' in r: row['rights_note'] = r['rights_note']
        out.append(row)
        for c in O:
            assert not (tztable.MID[c] > S and c not in H), (r['id'], c)
        assert F <= set(H) <= F | O
        proof.append((r['id'], sorted(set(H) - F)))
with gzip.open(f'{PACKS}/works-{name}.jsonl.gz', 'wt', encoding='utf-8') as f:
    for row in out: f.write(json.dumps(row, ensure_ascii=False) + '\n')
import collections
c = collections.Counter(' '.join(x) for _, x in proof)
print(name, 'for', S, len(out), 'rows; equal to the approved list:', sum(1 for _, x in proof if not x))
for k, n in c.most_common(): print('  ', n, 'held:', k or '(none: approved list)')
