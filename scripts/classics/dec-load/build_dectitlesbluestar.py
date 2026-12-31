# dectitlesbluestar: The Blue Star's printed sections get their chapter's name in front ("2 APRIL NIGHT, II"),
# and Ammianus chapter 113 "XII." becomes "XIII." (the Daphne fire, Book XXII ch. 13). Titles only, by address,
# "from" read signed out 31 Dec 2026. Coordinator 22:37 UTC.
import json, gzip, re, os
OUT = os.path.expanduser('~/Ghemotoc/classics-bulk-dec/content/classics/bulk-2026-11/works-dectitlesbluestar.jsonl.gz')
P = {json.loads(l)['id']: json.loads(l)['found'] for l in open('probe.jsonl')}
rows = []
f = P['en-dec-the-blue-star']; ch = []; head = None
for n, t, st, wc in f['chapters']:
    if re.match(r'^\d+ ', t): head = t
    elif re.fullmatch(r'[IVX]+', t) and head: ch.append({'number': n, 'from': t, 'to': f'{head}, {t}'})
rows.append({'chapter_title_by_address': {'slug': f['addr'][3:], 'title': f['title'], 'language': 'en', 'chapters': ch,
             'reason': "the printed section number gets its chapter's name in front, so each part shows which chapter it belongs to (coordinator 31 Dec 2026)"}})
a = P['en-dec-the-roman-history-of-ammianus-marcellinus']; live = {c[0]: c[1] for c in a['chapters']}
assert live[112] == 'XII.' and live[113] == 'XII.' and live[114] == 'XIV.', (live[112], live[113], live[114])
rows.append({'chapter_title_by_address': {'slug': a['addr'][3:], 'title': a['title'], 'language': 'en', 'chapters': [{'number': 113, 'from': 'XII.', 'to': 'XIII.'}],
             'reason': 'the second "XII." is chapter XIII of Book XXII (the fire at the temple of Apollo at Daphne)'}})
with gzip.open(OUT, 'wt', encoding='utf-8') as o:
    for r in rows: o.write(json.dumps(r, ensure_ascii=False) + '\n')
print(len(ch), 'Blue Star titles;', [c['to'] for c in ch[:3]], ch[-1]['to'])
