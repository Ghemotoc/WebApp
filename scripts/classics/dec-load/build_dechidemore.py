"""dechidemore: keep these works hidden in every country (hide rows only, no text; the method of dechidesa)."""
import gzip, json, os
P = os.path.expanduser('~/Ghemotoc/classics-bulk-dec/content/classics/bulk-2026-11'); D = os.path.expanduser('~/Ghemotoc/dec-raw/logs')
IDS = ['en-dec-the-satyricon-complete',
       'en-dec-the-satyricon-of-petronius-arbiter',
       'fr-dec-le-satyricon',
       'la-dec-satyricon',
       'fr-dec-les-crimes-de-lamour',
       'fr-dec-aline-et-valcour',
       'fr-the-songs-of-bilitis',
       'zh-dec-selected-works-19-db4c7b0a',
       'zh-dec-selected-works-19-aadd56c0',
       'tr-en-the-book-of-the-thousand-nights-and-one-night',
       'en-dec-the-book-of-the-thousand-nights-and-a-night-2',
       'en-dec-the-book-of-the-thousand-nights-and-a-night-3',
       'en-dec-the-book-of-the-thousand-nights-and-a-night-4',
       'en-dec-the-book-of-the-thousand-nights-and-a-night-5',
       'en-dec-the-book-of-the-thousand-nights-and-a-night-10',
       'fr-dangerous-liaisons',
       'fr-the-diary-of-a-chambermaid',
       'de-dream-story',
       'ru-yama-the-pit']
EVERY = next(json.loads(x)['hidden_in_countries'] for x in gzip.open(f'{P}/works-dechidesa.jsonl.gz', 'rt', encoding='utf-8')
             if len(json.loads(x).get('hidden_in_countries', [])) > 200)
latest = {}
for line in open(f'{D}/loaded-packs.txt'):
    for p in line.split():
        if not os.path.exists(f'{P}/works-{p}.jsonl.gz'): continue
        for x in gzip.open(f'{P}/works-{p}.jsonl.gz', 'rt', encoding='utf-8'):
            if not any(i in x[:400] for i in IDS): continue
            r = json.loads(x)
            if r.get('id') in IDS:
                latest.setdefault(r['id'], {}).update({k: v for k, v in r.items() if k in ('title', 'author', 'language', 'source_url') and v is not None})
assert set(latest) == set(IDS), set(IDS) - set(latest)
with gzip.open(f'{P}/works-dechidemore.jsonl.gz', 'wt', encoding='utf-8') as f:
    for i in IDS:
        b = latest[i]
        f.write(json.dumps(dict(id=i, title=b['title'], author=b['author'], language=b['language'], source_url=b['source_url'],
                                details_only=True, flags_only=True, chapters=[], hidden_in_countries=sorted(EVERY)), ensure_ascii=False) + '\n')
print(len(IDS), 'rows,', len(EVERY), 'countries')
