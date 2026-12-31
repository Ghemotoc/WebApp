"""decvitanuova (coordinator 31 Dec 2026 19:03 UTC): La vita nuova gets back its opening, the two paragraphs before
"Sotto la quale rubrica", letter for letter from its source (Project Gutenberg 71218). Both live chapters stay as they are;
the first gains the opening in front. Full row, the live chapters merged over the loaded packs."""
import gzip, json, os, re, sys
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/dec-raw/ddrun')); sys.path.insert(0, os.path.expanduser('~/Ghemotoc/dec-raw/repairs'))
import merged
from latest import latest
P = os.path.expanduser('~/Ghemotoc/classics-bulk-dec/content/classics/bulk-2026-11')
I = 'it-dec-la-vita-nuova'
src = open(os.path.expanduser('~/Ghemotoc/dec-raw/raw/pg/71218.txt'), encoding='utf-8').read()
a = src.index('In quella parte del libro della mia memoria'); z = src.index('Sotto la quale rubrica')
paras = [re.sub(r'\s+', ' ', p).strip() for p in src[a:z].split('\n\n') if p.strip()]
assert paras == ['In quella parte del libro della mia memoria, dinanzi alla quale poco si potrebbe leggere, si trova una rubrica la quale dice:', '_INCIPIT VITA NOVA._'], paras
OPEN = paras[0] + '\n\n*INCIPIT VITA NOVA.*\n\n'
r = {k: v for k, v in latest([I])[I].items() if not k.startswith('_')}
chs = [dict(c) for c in merged.merged([I])[I]['chapters']]
assert len(chs) == 2 and chs[0]['body'].startswith('Sotto la quale rubrica')
chs[0]['body'] = OPEN + chs[0]['body']
r['chapters'] = chs
with gzip.open(P + '/works-decvitanuova.jsonl.gz', 'wt', encoding='utf-8') as f: f.write(json.dumps(r, ensure_ascii=False) + '\n')
print(I, [len(c['body']) for c in chs])
