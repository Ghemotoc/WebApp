"""decrepairsdec (coordinator 31 Dec 2026 16:47 UTC, items 2 to 4): El Cardenal Cisneros gets chapter XVI back,
letter for letter from its Wikisource source (oldid 1462100); the Koran (Sale), the Book of the Dead (Renouf and
Naville), Faxian (Legge) and Slávy dcera get one plain sentence in the blurb saying what the book holds.
Full rows: the live chapters as they are (merged over the loaded packs), so a re-run changes only what is named."""
import gzip, json, os, sys
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/dec-raw/ddrun')); sys.path.insert(0, os.path.expanduser('~/Ghemotoc/dec-raw/repairs'))
import merged
from latest import latest
P = os.path.expanduser('~/Ghemotoc/classics-bulk-dec/content/classics/bulk-2026-11')
ADD = {
 'en-dec-the-koran-sale': " This edition gives the suras with Sale's notes, without his Preliminary Discourse, which some of the notes mention.",
 'en-dec-the-egyptian-book-of-the-dead-renouf': " The chapters are given without the editor's introduction and notes.",
 'en-dec-a-record-of-buddhistic-kingdoms': " This is James Legge's translation, without his preface and notes.",
 'cs-the-daughter-of-slava': " Výbor: Předzpěv a prvních 23 znělek, ne celá báseň.",
}
CIS = 'es-dec-el-cardenal-cisneros'
ids = list(ADD) + [CIS]
L = latest(ids); M = merged.merged(ids)
rows = []
for i in ids:
    r = {k: v for k, v in L[i].items() if not k.startswith('_')}
    chs = [dict(c) for c in M[i]['chapters']]
    if i in ADD:
        assert ADD[i].strip() not in r['blurb']; r['blurb'] = r['blurb'].rstrip() + ADD[i]
    if i == 'cs-the-daughter-of-slava':
        r['source_title'] = r['source_title'] + '; selection: Předzpěv and 23 sonnets'
    if i == CIS:
        k = [c['title'] for c in chs].index('XV'); assert chs[k + 1]['title'] == 'XVII'
        body = open(os.path.expanduser('~/Ghemotoc/dec-raw/repairs/cisneros-xvi.txt'), encoding='utf-8').read()
        chs.insert(k + 1, {'title': 'XVI', 'body': body})
    r['chapters'] = chs; rows.append(r)
    print(i, len(chs), 'chapters |', r['blurb'][-110:])
with gzip.open(P + '/works-decrepairsdec.jsonl.gz', 'wt', encoding='utf-8') as f:
    for r in rows: f.write(json.dumps(r, ensure_ascii=False) + '\n')
