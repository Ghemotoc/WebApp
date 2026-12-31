# For each gap in gaps-now.tsv: is the missing number a subpage in the source, from our local copies only?
import csv, json, os, re, sys, glob, urllib.parse, collections
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/dec-raw/gaps'))
R = os.path.expanduser('~/Ghemotoc/classics-bulk-dec')
st = {r['classic_id']: r for r in csv.DictReader(open(f'{R}/scripts/classics/status/classics-status.csv', encoding='utf-8'))}
old = {}
for r in csv.DictReader(open(f'{R}/scripts/classics/status/chapter-number-gaps-sorted.tsv', encoding='utf-8'), delimiter='\t'):
    old[(r['classic_id'], r['chapter'])] = (r['group'], r['why'])
idx = {}
for f in glob.glob(os.path.expanduser('~/Ghemotoc/dec-raw/raw/ws/*.json')) + glob.glob(os.path.expanduser('~/Ghemotoc/dec-raw/*/raw/ws/*.json')) + glob.glob(os.path.expanduser('~/Ghemotoc/dec-raw/*/*/raw/ws/*.json')):
    h = open(f, encoding='utf-8').read(400)
    m = re.search(r'"host": "([^"]+)".*?"revid": (\d+)', h, re.S)
    if m: idx[(m.group(1), int(m.group(2)))] = f
def to_roman(n):
    r = ''
    for v, sy in ((1000,'M'),(900,'CM'),(500,'D'),(400,'CD'),(100,'C'),(90,'XC'),(50,'L'),(40,'XL'),(10,'X'),(9,'IX'),(5,'V'),(4,'IV'),(1,'I')):
        while n >= v: r += sy; n -= v
    return r
ROM = {'I':1,'V':5,'X':10,'L':50,'C':100,'D':500,'M':1000}
def num(t):
    m = re.search(r'\b([0-9]{1,4}|[IVXLCDM]{1,9})\b', t.upper())
    if not m: return None, None
    s = m.group(1)
    if s.isdigit(): return int(s), 'a'
    v = 0
    for a, b in zip(s, s[1:] + ' '): x = ROM[a]; v += -x if b != ' ' and ROM.get(b, 0) > x else x
    return v, 'r'
cache = {}
def links(i):
    if i in cache: return cache[i]
    u = (st.get(i) or {}).get('source_url', ''); res = None
    m = re.search(r'oldid=(\d+)', u)
    if m and 'wikisource' in u:
        f = idx.get((u.split('/')[2], int(m.group(1))))
        if f:
            d = json.load(open(f, encoding='utf-8'))
            ls = set()
            for h in re.findall(r'href="/wiki/([^"#?]+)"', d.get('html') or ''): ls.add(urllib.parse.unquote(h).replace('_', ' '))
            for s in d.get('subpages') or []: ls.add(s['title'])
            res = (d['title'], ls)
    cache[i] = res; return res
rows = list(csv.reader(open('gaps-now.tsv', encoding='utf-8'), delimiter='\t'))
out = []
for x in rows[1:]:
    if x[4] == 'repeated number': continue
    i = x[0]; a, sa = num(x[6]); b, sb = num(x[8])
    miss = list(range(a + 1, b)) if a and b and b > a else []
    tok = [str(n) if sa == 'a' else to_roman(n) for n in miss]
    L = links(i); src = (st.get(i) or {}).get('source_url', '')
    if L:
        base, ls = L
        found = [t for t in tok if any(l.rsplit('/', 1)[-1].strip().upper().rstrip('.') == t for l in ls if '/' in l)]
        sub = f"subpage in the source index: {' '.join(found)}" if found else 'no subpage for it in the source index we have'
    elif 'wikisource' in src: sub = 'wikisource, but no local copy of the index'
    else: sub = 'source is not a wikisource (' + (src.split('/')[2] if '//' in src else '?') + ')'
    g = old.get((i, x[5]))
    out.append(x[:10] + [' '.join(tok), sub, g[0] if g else 'new', (g[1] if g else '')[:200]])
with open('gaps-subpages.tsv', 'w', encoding='utf-8') as f:
    f.write('\t'.join(rows[0][:10] + ['missing', 'in the source', 'old group', 'old why']) + '\n')
    for r in out: f.write('\t'.join(map(str, r)) + '\n')
c = collections.Counter((r[4], r[11].split(':')[0], r[12]) for r in out)
for k, v in sorted(c.items(), key=lambda z: -z[1]): print(v, k)
