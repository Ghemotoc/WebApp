"""Kustaa Paturi, Runoja: the poems, from fi.wikisource at the download-day revisions.

The live book holds only the author page (his list of works: Runoteokset, Lausunnot,
Lehtikirjoitukset, Katso myös). The book is rebuilt from the four poems that list names, in its
order: Jälkimuisto, the booklet Huwi-lauluja Hämehestä (its preface and fifteen songs; its own page
is only a contents list and the cover pictures stay out), Pieksiäisen Panettelemasta and Neittyen
Ihanuudesta. The source address stays the author page, the page the book was found from.

Usage: build_paturi.py fetched.json out.jsonl.gz base.jsonl.gz
"""
import gzip, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__))
TOOLS = os.environ.get('EU_TOOLS', HERE)
PACK = os.environ.get('NEWFI_PACK', os.path.join(TOOLS, '..', '..', '..', '..', 'content', 'classics', 'bulk-2026-11', 'works-newfi.jsonl.gz'))
sys.argv, args = sys.argv[:1], sys.argv[1:]
sys.path.insert(0, TOOLS)
import build_eu
from mdtools import split_long

fetched, out_path, base_path = args
WID = 'fi-runoja-2-runoa-wikiaineistossa-16'
got = json.load(open(fetched, encoding='utf-8'))
pages = {p['title']: p for p in got['pages']}
BOOKLET = 'Huwi-lauluja Hämehestä'
order = ['Jälkimuisto'] + [t for t in pages if t.startswith(BOOKLET + ': ')] + ['Pieksiäisen Panettelemasta', 'Neittyen Ihanuudesta']

chapters = []
for t in order:
    p = pages[t]
    assert not p['note'].startswith('created after'), t
    r = {'work_id': 'w', 'title': 'Runoja', 'html': '', 'subpages': [{'title': t, 'html': p['html']}], 'listed': True}
    made, _ = build_eu.chapters_of(r, 'Runoja', 'fi')
    assert len(made) == 1, (t, len(made))
    body = made[0][1]
    # The Wikisource editors' source line at the end ("Lähde: Mehiläinen ...", "(Hengellisiä
    # sanomia 1837 ..., sivut 247-248.)") is theirs, not the poem's: it goes.
    paras = body.rstrip().split('\n\n')
    if re.match(r'^(\*\*Lähde:?\*\*:?|\(Hengellisiä sanomia .*sivut)', paras[-1].strip()):
        paras = paras[:-1]
    body = '\n\n'.join(paras)
    title = re.sub(r'\s*\(Paturi\)$', '', t).replace(BOOKLET + ': ', BOOKLET + ', ')
    for pt, piece in split_long(title, build_eu.safe_text(body), 'osa'):
        chapters.append({'title': pt[:120], 'body': piece})

base = None
for line in gzip.open(PACK, 'rt', encoding='utf-8'):
    w = json.loads(line)
    if w['id'] == WID: base = w
assert base is not None
with gzip.open(base_path, 'wt', encoding='utf-8') as f:
    f.write(json.dumps(base, ensure_ascii=False) + '\n')
rec = json.loads(json.dumps(base))
rec['chapters'] = chapters
with gzip.open(out_path, 'wt', encoding='utf-8') as f:
    f.write(json.dumps(rec, ensure_ascii=False) + '\n')
print(len(chapters), 'chapters', sum(len(c['body'].split()) for c in chapters), 'words')
for c in chapters: print(f"{len(c['body'].split()):6d}  {c['title']}")
