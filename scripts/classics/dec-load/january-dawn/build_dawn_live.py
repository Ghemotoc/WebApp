"""<pack>dawn for flags packs of live books: O = hidden live now minus the approved list; dawn = F | (O & still 31 Dec at T)."""
import datetime, gzip, json, sys
from stages import *
from latest import latest
pack = sys.argv[1]; T = datetime.datetime.now(UTC).replace(microsecond=0)
R = rows(pack); L = latest([r['id'] for r in R]); out = []; rep = {}
for r in R:
    assert r['id'] in L, r['id']
    live = set(L[r['id']].get('hidden_in_countries') or []); F = set(r['hidden_in_countries']); O = live - F
    r2 = dict(r); r2['hidden_in_countries'] = stage(F, O, T); out.append(r2)
    rep[r['id']] = dict(live=sorted(live), F=sorted(F), O=sorted(O), dawn=r2['hidden_in_countries'])
with gzip.open(f'{PACKS}/works-{pack}dawn.jsonl.gz', 'wt', encoding='utf-8') as f:
    for r2 in out: f.write(json.dumps(r2, ensure_ascii=False) + '\n')
json.dump(dict(T=T.isoformat(), rows=rep), open(f'dawn-{pack}.json', 'w'), ensure_ascii=False)
import collections
c = collections.Counter(' '.join(sorted(set(v['dawn']) - set(v['F']))) for v in rep.values())
print(pack, len(out), 'rows, built at', T); [print('  ', n, 'rows, held at dawn:', k or '(none)') for k, n in c.most_common()]
closes = {i: sorted(set(v['F']) - set(v['live'])) for i, v in rep.items() if set(v['F']) - set(v['live'])}
print('  approved list hides more than live now (closes):', closes or 'none')
