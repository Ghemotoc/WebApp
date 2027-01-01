"""works-decjanuaryopen (coordinator 31 Dec 2026 16:58 UTC): hidden countries only, for 1 January 2027.
From scripts/classics/status/january-2027-openings.tsv (28 Dec, Laura's yes for 353 rows): each book keeps the
countries hidden in its latest loaded pack, minus only the countries the file opens. Every other block stays.
Each opened country is checked again with firstlist_countries.countries() for 1 January 2027."""
import csv, gzip, json, os, re, sys, datetime, collections
R = os.path.expanduser('~/Ghemotoc/classics-bulk-dec'); sys.path.insert(0, R + '/scripts/classics/dec-load')
import firstlist_countries as fc
from latest import latest
DAY = datetime.date(2027, 1, 1)
rows = list(csv.DictReader([l for l in open(R + '/scripts/classics/status/january-2027-openings.tsv', encoding='utf-8') if not l.startswith('#')], delimiter='\t'))
WAIT_TITLES = {'Émile Nelligan et son œuvre', 'San Manuel Bueno, mártir', 'দুঃখ কামার', 'Femeia fântânii'}
DIED_1976 = ('Agatha Christie', 'Galouye', 'Pangborn', 'Starzl', 'Hansen')
def wait_reason(r):
    a = r['author (died)']
    if r['title'] in WAIT_TITLES: return 'waits (coordinator)'
    if 'Wells' in a and not r['id'].startswith('en-'): return 'translation without a named translator'
    if 'Koivu' in a: return 'Finnish tale under Rudolf Koivu'
    if any(k in a for k in DIED_1976) and '1976' in a: return 'author died 1976: waits for the table by country'
    return None
st = {x['classic_id']: x for x in csv.DictReader(open(R + '/scripts/classics/status/classics-status.csv', encoding='utf-8'))}
L = latest([r['id'] for r in rows])
out, left = [], []
for r in rows:
    w = wait_reason(r)
    if w: left.append((r, w)); continue
    s = st.get(r['id'])
    if not s or not s['status'].startswith('Live'): left.append((r, 'not live now: ' + (s['status'] if s else 'not in the status list'))); continue
    cur = L.get(r['id'])
    if not cur: left.append((r, 'no loaded pack row')); continue
    hid = set(cur.get('hidden_in_countries') or []); opens = set(r['opens on 1 Jan 2027'].split())
    if not opens <= hid: left.append((r, 'changed since 28 Dec: not hidden now in ' + ' '.join(sorted(opens - hid)))); continue
    deaths = [int(y) for y in re.findall(r'\((\-?\d{3,4})\)', r['author (died)'] + ' ' + r['translator (died)'])]
    fp = int(r['first printed']) if r['first printed'].strip().lstrip('-').isdigit() else None
    # Laura's table B: other countries as their own row in country-rules.csv says. For these four the rows (AQ ER MX SO SS
    # life + 100, CI life + 99) end in 2026 and the posthumous term (25 years, or the heirs within the term) ended long ago.
    B_OK = {'de-dec-marchen', 'gl-the-cockerel', 'sl-poems-5', 'sr-master-mladen'}
    if fp and deaths and fp > max(deaths) and r['id'] not in B_OK: left.append((r, 'first printed after the death: Laura table B')); continue
    if fp is None and opens & {'US', 'AS', 'GU', 'MP', 'PR', 'UM', 'VI'}: left.append((r, 'first printing unknown and a US country opens')); continue
    still, _ = fc.countries(deaths, fp if fp is not None else min(deaths), False, DAY) if deaths else (None, None)
    if still is None: left.append((r, 'death years not read')); continue
    bad = opens & set(still)
    if bad: left.append((r, 'table says still protected on 1 Jan 2027 in ' + ' '.join(sorted(bad)))); continue
    new = sorted(hid - opens)
    row = dict(id=r['id'], title=cur['title'], author=cur['author'], language=cur['language'], source_url=cur['source_url'],
               details_only=True, flags_only=True, chapters=[], hidden_in_countries=new,
               free_from=(cur.get('free_from') or '') + ('; ' if cur.get('free_from') else '') + 'opened on 1 Jan 2027: ' + ' '.join(sorted(opens)))
    if 'author_died' in cur: row['author_died'] = cur['author_died']
    if not new: row['open_everywhere'] = True  # meant: free in every country now (Quinn, 1 Jan 2027)
    out.append((row, sorted(hid), r))
print(len(rows), 'rows;', len(out), 'in the pack;', len(left), 'left out')
for k, v in collections.Counter(w.split(':')[0] for _, w in left).most_common(): print('  ', v, k)
with gzip.open(R + '/content/classics/bulk-2026-11/works-decjanuaryopen.jsonl.gz', 'wt', encoding='utf-8') as f:
    for row, _, _ in out: f.write(json.dumps(row, ensure_ascii=False) + '\n')
with open(os.path.expanduser('~/Ghemotoc/dec-raw/janopen/left-out.tsv'), 'w', encoding='utf-8') as f:
    for r, w in left: f.write('\t'.join([r['id'], r['title'], r['author (died)'], w]) + '\n')
with open(os.path.expanduser('~/Ghemotoc/dec-raw/janopen/before-after.tsv'), 'w', encoding='utf-8') as f:
    for row, before, r in out: f.write('\t'.join([row['id'], row['title'], ' '.join(before), ' '.join(row['hidden_in_countries'])]) + '\n')
