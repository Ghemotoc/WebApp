"""dechidesix: keep these works hidden in every country (hide rows only, no text; the method of dechidesa)."""
import gzip, json, os
P = os.path.expanduser('~/Ghemotoc/classics-bulk-dec/content/classics/bulk-2026-11'); D = os.path.expanduser('~/Ghemotoc/dec-raw/logs')
IDS = ['pt-the-good-black-man', 'pt-the-baron-of-lavos', 'fr-dec-justine-ou-les-malheurs-de-la-vertu',
       'fr-dec-les-infortunes-de-la-vertu', 'fr-dec-histoire-de-juliette', 'fr-dec-la-philosophie-dans-le-boudoir']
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
with gzip.open(f'{P}/works-dechidesix.jsonl.gz', 'wt', encoding='utf-8') as f:
    for i in IDS:
        b = latest[i]
        f.write(json.dumps(dict(id=i, title=b['title'], author=b['author'], language=b['language'], source_url=b['source_url'],
                                details_only=True, flags_only=True, chapters=[], hidden_in_countries=sorted(EVERY)), ensure_ascii=False) + '\n')
print(len(IDS), 'rows,', len(EVERY), 'countries')
