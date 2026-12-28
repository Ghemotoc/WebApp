"""works-decrightsfix (coordinator, 28 Dec 2026 02:27 UTC, on the rights check of 13 rows):
details only, the method of dectranslatorhide; nothing is deleted and every hide can be undone.
1) pa-dec-d1a1a5ede4 (Macbeth in Punjabi): hidden everywhere; translator Hardilbagh Singh Gill
   ("© Author", ISBN 978-93-83092-06-2, no free licence on the source page).
2) ta-dec-2015: hidden everywhere (delete-last-step.csv: P. Suba's 2015 edition, no free licence).
3) gu-dec-0aebd3ef64 (Ivan the Fool in Gujarati): translator ગાંધીજી as the title page writes it
   (died 1948); hidden in the US and its territories, and wherever the library's free-from rules
   still protect a translator who died in 1948, with 1964 (the first printing proven) as print year.
4) jpn-dec-1965-new-testament: hidden in the US and its territories (URAA; its own mark says
   public domain, so it stays open elsewhere).
5) ta-dec-0c2e8581f7 (V. V. S. Aiyar): hidden everywhere until a printing before 1971 is proven.
Countries a pack hid before are kept."""
import gzip, json, os, sys, datetime
sys.path.insert(0, '/Users/robert-marianstanescu/Ghemotoc/classics-bulk-dec/scripts/classics/dec-load')
from firstlist_countries import countries, US_AND_TERRITORIES
from prepare import ALL_COUNTRIES
R = '/Users/robert-marianstanescu/Ghemotoc/classics-bulk-dec/'; P = R + 'content/classics/bulk-2026-11'
D = '/Users/robert-marianstanescu/Ghemotoc/dec-raw/logs'
TODAY = datetime.date(2026, 12, 28)
IDS = ['pa-dec-d1a1a5ede4', 'ta-dec-2015', 'gu-dec-0aebd3ef64', 'jpn-dec-1965-new-testament', 'ta-dec-0c2e8581f7',
       'ta-dec-607dca115e']
latest, hidden = {}, {}
for line in open(f'{D}/loaded-packs.txt'):
    p = line.strip()
    if not os.path.exists(f'{P}/works-{p}.jsonl.gz'): continue
    for x in gzip.open(f'{P}/works-{p}.jsonl.gz', 'rt', encoding='utf-8'):
        if not any(i in x[:300] for i in IDS): continue
        r = json.loads(x); i = r.get('id')
        if i not in IDS: continue
        cur = latest.setdefault(i, {})
        cur.update({k: v for k, v in r.items() if k in ('title', 'author', 'author_died', 'language', 'source_url', 'first_published') and v is not None})
        if 'hidden_in_countries' in r: hidden[i] = (r['hidden_in_countries'] or [], p)
def base(i):
    b = latest[i]
    return dict(id=i, title=b['title'], author=b['author'], language=b['language'], source_url=b['source_url'],
                details_only=True, chapters=[], **({'author_died': b['author_died']} if 'author_died' in b else {}))
ALL = sorted(ALL_COUNTRIES)
rows = []
rows.append(dict(base('pa-dec-d1a1a5ede4'), labels_only=True, translator_name='Hardilbagh Singh Gill'))
rows.append(dict(base('pa-dec-d1a1a5ede4'), flags_only=True, hidden_in_countries=ALL,
    free_from='Check: translation by Hardilbagh Singh Gill, "© Author", ISBN 978-93-83092-06-2; no free licence on the source page'))
rows.append(dict(base('ta-dec-2015'), flags_only=True, hidden_in_countries=ALL,
    free_from="Check: P. Suba's 2015 edition of the palm-leaf manuscript (© Government Oriental Manuscripts Library); no free licence on the source page"))
h, ff = countries([1948, 1910], 1964, False, TODAY)
h = sorted(set(h) | set(US_AND_TERRITORIES) | set(hidden.get('gu-dec-0aebd3ef64', ([], ''))[0]))
rows.append(dict(base('gu-dec-0aebd3ef64'), labels_only=True, translator_name='ગાંધીજી', translator_died_year=1948))
rows.append(dict(base('gu-dec-0aebd3ef64'), flags_only=True, hidden_in_countries=h,
    free_from=ff + '; US and territories until a printing in the translator\'s lifetime is proven (title page: © Navajivan Trust, 1964, first edition)'))
j = 'jpn-dec-1965-new-testament'
rows.append(dict(base(j), flags_only=True, hidden_in_countries=sorted(set(US_AND_TERRITORIES) | set(hidden.get(j, ([], ''))[0])),
    free_from='2061: AS GU MP PR UM US VI (published 1965 in Japan; copyright restored in the US by the URAA, 95 years); free elsewhere by its own public-domain mark'))
rows.append(dict(base('ta-dec-0c2e8581f7'), flags_only=True, hidden_in_countries=ALL,
    free_from='Check: printed 1971 for the author\'s 90th birth anniversary; a printing in his lifetime (died 1925) is not proven'))
with gzip.open(P + '/works-decrightsfix.jsonl.gz', 'wt', encoding='utf-8') as f:
    for r in rows: f.write(json.dumps(r, ensure_ascii=False) + '\n')
for i in IDS:
    hh, p = hidden.get(i, ([], '-'))
    print(i, '| before:', len(hh), 'hidden, from', p)
for r in rows:
    if 'hidden_in_countries' in r: print(r['id'], '-> hidden', len(r['hidden_in_countries']), '|', r['free_from'][:110])
