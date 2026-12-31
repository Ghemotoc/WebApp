"""declauraopen (coordinator 31 Dec 2026 18:40 UTC, Laura's answers to the declauraopen table): labels, credits and
country lists only; no text changes and nothing deleted. Rows still open with the coordinator are left out."""
import gzip, json, os, sys, datetime
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/classics-bulk-dec/scripts/classics/dec-load'))
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/dec-raw/repairs'))
from firstlist_countries import US_AND_TERRITORIES
from latest import latest
P = os.path.expanduser('~/Ghemotoc/classics-bulk-dec/content/classics/bulk-2026-11')
LL = json.load(open(os.path.expanduser('~/Ghemotoc/dec-raw/lauraopen/longlist.json')))
US = set(US_AND_TERRITORIES)
EB = 'eBible.org corpus (public domain)'
LABELS = {  # id: (new title or None, translator credit, licence page, new source note)
 'eng-dec-twentieth-century-new-testament': ('New Testament (translated from the Byzantine text)', 'Robert Adam Boyd', 'https://ebible.org/engtcent/copyright.htm',
     'Copyright © 2022 Robert Adam Boyd, CC BY 4.0; footnotes left out'),
 'csy-dec-tinaung-takluem-bible': (None, 'Siyin KJV Bible Team', 'https://ebible.org/csy/copyright.htm', 'Copyright © 2020 Siyin KJV Bible Team, CC BY-SA 4.0'),
 'hlt-dec-tuivang-holy-bible': (None, 'Batupei Christian Fellowship', 'https://ebible.org/hltthb/copyright.htm', 'Copyright © 2020 Batupei Christian Fellowship, CC BY-SA 4.0'),
 'cth-dec-thai-phum-holy-bible': (None, 'Batupuei Christian Fellowship', 'https://ebible.org/cth/copyright.htm', 'Copyright © 2020 Batupuei Christian Fellowship, CC BY-SA 4.0'),
}
OPEN = {'eng-dec-twentieth-century-new-testament': 'CC BY 4.0 on the copyright page (saved 31 Dec 2026); open everywhere (Laura, 31 Dec 2026)',
        'csy-dec-tinaung-takluem-bible': 'CC BY-SA 4.0 on the copyright page (saved 31 Dec 2026); open everywhere (Laura, 31 Dec 2026)',
        'hlt-dec-tuivang-holy-bible': 'CC BY-SA 4.0 on the copyright page (saved 31 Dec 2026); open everywhere (Laura, 31 Dec 2026)',
        'cth-dec-thai-phum-holy-bible': 'CC BY-SA 4.0 on the copyright page (saved 31 Dec 2026); open everywhere (Laura, 31 Dec 2026)',
        'ta-dec-9c15bba85d': 'CC0 1.0 on the Wikisource page, category நாட்டுடைமை நூல்கள் (saved 31 Dec 2026, oldid 1637967); open everywhere (Laura, 31 Dec 2026)'}
US_ONLY = {  # id: note; the US and its territories are added to what is hidden now
 'he-dec-abraham-isaac-kook-selected-works-b1256580': 'US AS GU MP PR UM VI: 2029 (holds the pieces of 1932 and 1933, open in the US from 2028 and 2029; Laura, 31 Dec 2026)',
 'tr-dec-kuran-yazir': 'US AS GU MP PR UM VI: 2034 (Elmalılı Hamdi Yazır died 1942; this edition printed 1938, so year + 95; Laura, 31 Dec 2026)',
 'fa-dec-19b576659a': 'Check: the US and its territories hidden until translator, deaths and year are proven (printed 2001; Laura, 31 Dec 2026)',
 'ta-dec-a6b68ceb34': 'Check: the US and its territories hidden until translator, deaths and year are proven (printed 1952; Laura, 31 Dec 2026)',
 'en; la-dec-the-hymns-of-prudentius': 'Check: the US and its territories hidden until translator, deaths and year are proven (printed 2005; Laura, 31 Dec 2026)',
}
LATE = {r['id'] for r in LL if r.get('rule') == 'B' and r['year'] and r['year'] > 2001}  # open with the coordinator
B = {r['id']: r for r in LL if r.get('rule') == 'B' and r['id'] not in LATE and r.get('add') and r['id'] not in OPEN and r['id'] not in US_ONLY}  # CC0 and the named rows win
ids = set(LABELS) | set(OPEN) | set(US_ONLY) | set(B)
L = latest(ids)
missing = sorted(i for i in ids if i not in L)
assert not missing, missing
def base(i, **kw):
    b = L[i]
    return dict(id=i, title=b['title'], author=b['author'], language=b['language'], source_url=b['source_url'],
                **({'author_died': b['author_died']} if 'author_died' in b else {}), **kw)
rows, report = [], []
for i, (title, who, url, note) in LABELS.items():
    cc = 'https://creativecommons.org/licenses/by/4.0/' if 'CC BY 4.0' in note else 'https://creativecommons.org/licenses/by-sa/4.0/'
    rows.append({'open_licence_show': dict(id=i, source_url=L[i]['source_url'], title=L[i]['title'], language=L[i]['language'], translator_name=who,
                 licence_url=cc, countries=[], **({'new_title': title} if title else {}), reason=OPEN[i] + '; licence page ' + url)})
    r = base(i, labels_only=True, chapters=[], source_title_from=L[i].get('source_title') or EB, source_title_to=note)
    if title: r.update(title=title)
    rows.append(r); report.append((i, len(L[i].get('hidden_in_countries') or []), 0, 'open'))
for i, note in OPEN.items():
    if i in LABELS: continue
    r = base(i, details_only=True, flags_only=True, chapters=[], hidden_in_countries=[], free_from=note)
    rows.append(r); report.append((i, len(L[i].get('hidden_in_countries') or []), 0, 'open'))
for i, note in US_ONLY.items():
    now = set(L[i].get('hidden_in_countries') or []); new = sorted(now | US)
    rows.append(base(i, details_only=True, flags_only=True, chapters=[], hidden_in_countries=new, free_from=note)); report.append((i, len(now), len(new), 'US'))
for i, r in B.items():
    now = set(L[i].get('hidden_in_countries') or []); new = sorted(now | set(r['add']))
    rows.append(base(i, details_only=True, flags_only=True, chapters=[], hidden_in_countries=new,
                     free_from=f"Laura's rule B (31 Dec 2026): {r['who']} {r['name']} died {r['death']}, first printed {r['year']}"))
    report.append((i, len(now), len(new), 'B'))
with gzip.open(P + '/works-declauraopen.jsonl.gz', 'wt', encoding='utf-8') as f:
    for r in rows: f.write(json.dumps(r, ensure_ascii=False) + '\n')
json.dump(report, open(os.path.expanduser('~/Ghemotoc/dec-raw/lauraopen/build/report.json'), 'w'), ensure_ascii=False)
import collections
c = collections.defaultdict(lambda: [0, 0, 0])
for i, a, b, k in report: c[k][0] += 1; c[k][1] += a; c[k][2] += b
print(len(rows), 'rows;', dict(c))
