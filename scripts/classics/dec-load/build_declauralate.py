"""declauralate (coordinator 31 Dec 2026 18:53 UTC): two of the 11 late printings whose first printing was not found get the
countries of the declauraopen table (GB IN RU); see status/laura-late-printings-2026-12-31.tsv. Country lists only."""
import gzip, json, os, sys
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/dec-raw/repairs'))
from latest import latest
P = os.path.expanduser('~/Ghemotoc/classics-bulk-dec/content/classics/bulk-2026-11')
ROWS = {'te-dec-konangi': 'Adivi Bapiraju died 1952; first printing not found, the text printed 2010',
        'zh-dec-ff8abd2739': 'Jiang Gonggu died 1943; first printing not found, the text printed 2006'}
L = latest(ROWS)
with gzip.open(P + '/works-declauralate.jsonl.gz', 'wt', encoding='utf-8') as f:
    for i, why in ROWS.items():
        b = L[i]; now = set(b.get('hidden_in_countries') or [])
        r = dict(id=i, title=b['title'], author=b['author'], language=b['language'], source_url=b['source_url'], details_only=True, flags_only=True,
                 chapters=[], hidden_in_countries=sorted(now | {'GB', 'IN', 'RU'}), free_from=f"Laura's rule B (31 Dec 2026): {why}; GB to 2040, IN and RU year + 60/70",
                 **({'author_died': b['author_died']} if 'author_died' in b else {}))
        f.write(json.dumps(r, ensure_ascii=False) + '\n'); print(i, len(now), '->', len(r['hidden_in_countries']))
