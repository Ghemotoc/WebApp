"""dechidejapan (Laura's answer relayed by the coordinator, 31 Dec 2026 19:05 UTC): Japan's wartime additions.
Hide in JP every live work open there whose writer or translator was an Allied national in 1941 to 1952 and
died in the years jp_free_year covers, for a work that existed by 28 April 1952. Hide rows only, the method of
declaurahide; countries hidden before are kept. The list comes from every loaded pack (19 works open in JP
with a writer or translator who died 1956 to 1967; the 15 left are not Allied nationals, official anthems,
which stay visible, or written after 1952)."""
import gzip, json, os, sys
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/classics-bulk-dec/scripts/classics/dec-load'))
from firstlist_countries import jp_free_year
P = os.path.expanduser('~/Ghemotoc/classics-bulk-dec/content/classics/bulk-2026-11'); D = os.path.expanduser('~/Ghemotoc/dec-raw/logs')
# id: (who, nationality 1941 to 1952, death year, year the work existed)
HIDE = {'en-dec-north-of-boston': ('Robert Frost', 'US', 1963, 1914),
        'en-dec-prufrock-and-other-observations': ('T. S. Eliot', 'GB', 1965, 1917),
        'en-dec-the-waste-land': ('T. S. Eliot', 'GB', 1965, 1922),
        'en-dec-blue-trousers': ('Arthur Waley, translator', 'GB', 1966, 1928)}
latest, hidden, free = {}, {}, {}
for line in open(f'{D}/loaded-packs.txt'):
    for p in line.split():
        if not os.path.exists(f'{P}/works-{p}.jsonl.gz'): continue
        for x in gzip.open(f'{P}/works-{p}.jsonl.gz', 'rt', encoding='utf-8'):
            if not any(i in x[:400] for i in HIDE): continue
            r = json.loads(x); i = r.get('id')
            if i not in HIDE: continue
            latest.setdefault(i, {}).update({k: v for k, v in r.items() if k in ('title', 'author', 'author_died', 'language', 'source_url') and v is not None})
            if 'hidden_in_countries' in r: hidden[i] = r['hidden_in_countries'] or []
            if 'free_from' in r: free[i] = r['free_from']
rows = []
for i, (who, nat, died, made) in HIDE.items():
    b = latest[i]; year = jp_free_year(died, nat, made)
    note = f"{year}: JP (wartime days added: {who}, {nat} national, died {died}; Laura, 31 Dec 2026)"
    rows.append(dict(id=i, title=b['title'], author=b['author'], language=b['language'], source_url=b['source_url'],
                     details_only=True, flags_only=True, chapters=[], **({'author_died': b['author_died']} if 'author_died' in b else {}),
                     hidden_in_countries=sorted(set(hidden.get(i, [])) | {'JP'}),
                     free_from=(free[i] + '; ' if free.get(i) else '') + note))
with gzip.open(P + '/works-dechidejapan.jsonl.gz', 'wt', encoding='utf-8') as f:
    for r in rows: f.write(json.dumps(r, ensure_ascii=False) + '\n')
for r in rows:
    print(r['id'], '| before', len(hidden.get(r['id'], [])), '| now', len(r['hidden_in_countries']), '|', r['free_from'][-110:])
