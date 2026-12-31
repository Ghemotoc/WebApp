import sys, os, re, json, gzip
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/dec-raw/repairs'))
s = open(os.path.expanduser('~/Ghemotoc/dec-raw/gaps2/gapscan2.py')).read()
s = s[:s.index('by_pack = {}')]
exec(s)
by_pack = {}
for k, p in latest.items(): by_pack.setdefault(p, set()).add(k)
BARE = re.compile(r'^\W*(chapter|chap\.?|kapitel|chapitre|capítulo|capitolo|capitolul|rozdział|глава|luku|kapittel)?\s*([IVXLC]+|\d{1,3})\b\W*$', re.I)
def val(n):
    return int(n) if n.isdigit() else roman(n)
out = []
for p, ids in by_pack.items():
    for line in gzip.open(f"{B}/works-{p}.jsonl.gz", "rt", encoding="utf-8"):
        m = idre.search(line[:600])
        if not m or m.group(1) not in ids: continue
        w = json.loads(line)
        if w.get("id") not in ids or not w.get("chapters"): continue
        ids.discard(w["id"])
        t = [c.get('title') or '' for c in w['chapters']]
        ones = [k + 1 for k, x in enumerate(t) if (mm := BARE.match(x)) and val(mm.group(2)) == 1]
        bare = sum(1 for x in t if BARE.match(x))
        if len(ones) >= 2 and bare >= len(t) * 0.5:
            out.append((w['id'], live[w['id']]['title'], w.get('author', ''), live[w['id']]['language'], len(t), len(ones), ' | '.join(f'{k} {t[k-1]}' for k in ones[:6])))
out.sort(key=lambda r: -r[4])
with open('restarts.tsv', 'w', encoding='utf-8') as f:
    f.write('classic_id\ttitle\tauthor\tlanguage\tchapters\ttimes the numbering starts again\twhere\n')
    for r in out: f.write('\t'.join(map(str, r)) + '\n')
print(len(out))
