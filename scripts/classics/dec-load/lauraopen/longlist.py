"""declauraopen, the long list (laura-first-printed-late.tsv) by Laura's rules A, B, C (coordinator note, 31 Dec 2026).
Counted as of 1 January 2027 (the pack loads after midnight). Hides only add to what is live."""
import csv, re, sys, os, json, datetime
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/classics-bulk-dec/scripts/classics/dec-load'))
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/dec-raw/repairs'))
from firstlist_countries import countries
from prepare import ALL_COUNTRIES, US_AND_TERRITORIES
from latest import latest
Y = 2027
S = os.path.expanduser('~/Ghemotoc/classics-bulk-dec/scripts/classics')
rules = {r['country_code']: r['posthumous_rule'] for r in csv.DictReader(open(f'{S}/country-rules.csv'))}
EU = sorted(c for c, p in rules.items() if p.startswith('Term Directive')) + ['DE', 'ES', 'IT']
# Laura (coordinator 31 Dec 18:40 UTC): the 25 years only for the EU and EEA, and for a country whose row has a real rule
# for texts printed after death; a 'not checked; strict' row is not such a rule. LY: 50 years after death; CI: no term.
STRICT25 = []
C_AUTHORS = ('Eminescu', 'Coșbuc', 'Macedonski', 'Creangă', 'Cosbuc', 'Creanga')
rows = list(csv.DictReader(open(f'{S}/status/laura-first-printed-late.tsv'), delimiter='\t'))
L = latest([r['id'] for r in rows])
num = lambda s: int(m.group()) if (m := re.search(r'\b(1[0-9]{3}|20[0-9]{2})\b', s or '')) else None
out = []
for r in rows:
    live = L.get(r['id'])
    death, year = num(r['year of death']), num(r['year first printed'])
    name = r['name'] or ''
    res = dict(id=r['id'], title=r['title'][:70], who=r['who'], name=name[:40], death=death, year=year)
    if not live:
        res.update(rule='-', verdict='not live: no change'); out.append(res); continue
    now = set(live.get('hidden_in_countries') or [])
    res['now'] = len(now)
    if any(a in name for a in C_AUTHORS):
        if year and year <= 1931: res.update(rule='C', add=[], verdict='open (first printed by 1931)')
        elif year is None: res.update(rule='C', add=sorted(set(US_AND_TERRITORIES) - now), verdict='hidden in the US (no year)')
        else: res['rule'] = 'C>B'
    if 'rule' not in res and death and death < 1900:
        res.update(rule='A', add=[], verdict='open, edition year (author died before 1900)')
    if 'rule' not in res or res['rule'] == 'C>B':
        if not (death and year) or r['who'] not in ('author', 'translator', 'author / translator'):
            res.update(rule='?', verdict='does not fit: to the coordinator'); out.append(res); continue
        res['rule'] = 'B'
        hidden, _ = countries([death], year, False, datetime.date(Y, 1, 1))
        extra = {}
        post = year > death
        for c in US_AND_TERRITORIES:
            extra[c] = year + 96 if year <= 1977 else (2048 if year <= 2002 else death + 71)
        if post:
            extra['IN'] = year + 61
            extra['GB'] = year + 51 if year <= 1988 else 2040
            if year - death <= 70: extra['RU'] = year + 71
            if year <= 1998: extra['CA'] = year + 51
            if year > death + 70:
                for c in EU: extra[c] = year + 26
            for c in STRICT25: extra[c] = max(extra.get(c, 0), year + 26)
        # US and its territories go only by the US rule above (first printed 2003 or later: only the death counts).
        add = (set(hidden) - set(US_AND_TERRITORIES)) | {c for c, f in extra.items() if f > Y}
        res['add'] = sorted(add - now)
        res['verdict'] = f'B: +{len(res["add"])} countries'
    out.append(res)
json.dump(out, open('longlist.json', 'w'), ensure_ascii=False, indent=1)
import collections
print(collections.Counter(o.get('rule') for o in out))
print('rows that add countries', sum(1 for o in out if o.get('add')), 'total adds', sum(len(o.get('add') or []) for o in out))
for o in out:
    if o.get('rule') in ('?', '-'): print(o['rule'], o['id'], o['who'], o['name'], o['death'], o['year'])
