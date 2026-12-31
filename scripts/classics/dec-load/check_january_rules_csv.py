"""Check every country that decjanuary and decjanuaryopen open against scripts/classics/country-rules.csv itself
(term_years after the last death of author and translator, to the end of the year; US by its publication rule)."""
import csv, gzip, json, os, re, sys, importlib.util
R = os.path.expanduser('~/Ghemotoc/classics-bulk-dec'); sys.path.insert(0, R + '/scripts/classics/dec-load'); sys.path.insert(0, os.path.dirname(__file__))
from latest import latest
rules = {r['country_code']: r for r in csv.DictReader(open(R + '/scripts/classics/country-rules.csv', encoding='utf-8'))}
USX = {'US', 'AS', 'GU', 'MP', 'PR', 'UM', 'VI'}
def free(code, deaths, pub):
    if code in USX:
        if pub is None: return False, 'US: first printing unknown'
        if pub <= 1977: return pub + 95 <= 2026, f'US: printed {pub}, free from {pub+96}'
        return max(deaths) + 70 <= 2026, 'US life+70'
    r = rules.get(code)
    if not r: return False, 'no row'
    if code == 'JM' and max(deaths) <= 1961: return True, 'JM: death before 1962 (Laura, 28 Dec)'
    t = int(r['term_years']); ok = max(deaths) + t <= 2026
    return ok, f'life+{t} ({max(deaths)}): free from {max(deaths)+t+1}'
cases = []
# decjanuaryopen: deaths and printing from the openings file
op = {r['id']: r for r in csv.DictReader([l for l in open(R + '/scripts/classics/status/january-2027-openings.tsv', encoding='utf-8') if not l.startswith('#')], delimiter='\t')}
rows = [json.loads(l) for l in gzip.open(R + '/content/classics/bulk-2026-11/works-decjanuaryopen.jsonl.gz', 'rt')]
for w in rows:
    r = op[w['id']]; d = [int(y) for y in re.findall(r'\((-?\d{3,4})\)', r['author (died)'] + ' ' + r['translator (died)'])]
    p = int(r['first printed']) if r['first printed'].strip().isdigit() else None
    cases.append(('decjanuaryopen', w, d, p))
# decjanuary: from the builder's BOOKS table
spec = importlib.util.spec_from_file_location('bj', R + '/scripts/classics/dec-load/build_decjanuary.py')
src = open(R + '/scripts/classics/dec-load/build_decjanuary.py').read()
books = eval(re.search(r'BOOKS = (\{.*?\n\})', src, re.S).group(1))
books['en-dec-the-kingdom-of-promise-and-prophecy'] = ([1951], 1956, False, '')
for w in (json.loads(l) for l in gzip.open(R + '/content/classics/bulk-2026-11/works-decjanuary.jsonl.gz', 'rt')):
    d, p, _, _ = books[w['id']]; cases.append(('decjanuary', w, d, p))
L = latest([w['id'] for _, w, _, _ in cases])
diff = 0
for pack, w, d, p in cases:
    before = set(L[w['id']].get('hidden_in_countries') or []) if w['id'] in L else set()
    opened = before - set(w['hidden_in_countries'])
    bad = [(c, why) for c in sorted(opened) for ok, why in [free(c, d, p)] if not ok]
    if bad:
        diff += 1; print(pack, w['id'], w['title'][:40], d, p, '|', '; '.join(f'{c} {why}' for c, why in bad))
print(len(cases), 'rows checked;', diff, 'with a difference')
