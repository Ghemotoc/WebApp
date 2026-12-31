# The 96 held Eminescu poems against two early printings scanned on the Internet Archive (from dacoromanica/digibuc):
# Postume, "ediție nouă", Minerva (Chendi's edition after Hodoș 1902; its notes cite 1904) and Poezii, ed. Ion Scurtu,
# Alcalay, 1910. A poem counts as found when its first line (letters only, old spellings folded) stands in the scan text.
import json, re, unicodedata, csv
from rapidfuzz import fuzz
def fold(s):
    s = unicodedata.normalize('NFD', s.lower()); s = ''.join(c for c in s if not unicodedata.combining(c))
    s = s.replace('ı', 'i'); s = re.sub(r'[^a-z]+', '', s)
    for a, b in (('iu', 'u'), ('ŭ', 'u')): pass
    s = s.replace('ii', 'i').replace('y', 'i')
    s = re.sub(r'u(?=$)', '', s)
    return s
src = {k: fold(open(f, encoding='utf-8', errors='ignore').read()) for k, f in (('postume', 'postume.txt'), ('scurtu1910', 'p1910.txt'))}
B = json.load(open('/Users/robert-marianstanescu/Ghemotoc/dec-raw/bignames/work/before-titles/ro-dec-mihai-eminescu-poezii.json'))
ch = {c['title']: c['body'] for c in B['chapters']}
rows = [r for r in csv.DictReader(open('/Users/robert-marianstanescu/Ghemotoc/classics-bulk-dec/scripts/classics/status/laura-first-printed-late.tsv', encoding='utf-8'), delimiter='\t') if r['name'] == 'Mihai Eminescu']
out = []
for r in rows:
    t = r['title']; body = ch.get(t) or ch.get(re.sub(r' \(Eminescu\)$', '', t))
    if not body: out.append((t, 'no text found', '', '')); continue
    lines = [l.strip() for l in re.sub(r'[*_#]', '', body).split('\n') if len(fold(l)) > 12]
    probes = [fold(l)[:28] for l in lines[:6]]
    res = []
    for k, s in src.items():
        hits = sum(1 for p in probes if p and (p in s or fuzz.partial_ratio(p, s, score_cutoff=86)))
        res.append(f'{k}:{hits}/{len(probes)}')
    out.append((t, ' '.join(res), lines[0][:60] if lines else '', ''))
json.dump(out, open('match.json', 'w'), ensure_ascii=False, indent=0)
for o in out: print(o[0], '|', o[1], '|', o[2])
