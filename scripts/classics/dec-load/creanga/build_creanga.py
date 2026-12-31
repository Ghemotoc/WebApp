"""decbignamese (coordinator 31 Dec 2026 16:57 and 17:43 UTC): Creangă's posthumous pieces from ro.wikisource.
Book 1, open: pieces with a proven first printing by 1930 (Rostiri 1892, Poezii populare 1892, Dragoste chioară 1902).
Book 2, hidden in the US and its territories (Laura's rule C, no printing year found): Satirice and his letters.
Out: Oltenii în Iași (Miron Pompiliu), the autobiography fragment (already live). Converted with build.ws_chapters."""
import json, os, sys, glob
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/classics-bulk-dec/scripts/classics/dec-load'))
import build
from fetch_ws import page_key
W = os.path.expanduser('~/Ghemotoc/dec-raw/creanga/work')
pages = {json.load(open(f))['title']: f for f in glob.glob(W + '/raw/ws/*.json')}

OPEN = ['Rostiri, zicători, cuvinte', 'Poezii populare Ion Creangă', 'Dragoste chioară și amoriu ghebos']
LETTERS = ['Scrisori către Elena Creangă-Chiței', 'Scrisori către Soc. „România jună“', 'Scrisori către Zahei Creangă', 'Scrisori către Ecaterina Vartic',
           'Scrisori către A.C. Cuza', 'Scrisori către Victor Zaharovschi', 'Scrisori către Nicolae Gane', 'Scrisori către Mihail Kogălniceanu', 'Scrisori către Vasile Conta']
HIDDEN = ['Satirice'] + LETTERS
# The page asked for as "Scrisori către Victor Zaharovschi" holds the letters to Mihai Eminescu (its own heading).
TITLE = {'Poezii populare Ion Creangă': 'Poezii populare', 'Scrisori către Victor Zaharovschi': 'Scrisori către Mihai Eminescu',
         'Satirice': 'Satirice (versuri inedite)', 'Scrisori către Soc. „România jună“': 'Scrisori către Societatea „România jună”',
         'Scrisori către A.C. Cuza': 'Scrisori către A. C. Cuza'}
out = {}
for name in OPEN + HIDDEN:
    rec = json.load(open(pages[name]))
    ch, rec = build.ws_chapters(W, rec['host'], rec['title'], TITLE.get(name, name), 'ro')
    out[name] = (ch, rec)
    print(name, len(ch), [t for t, _ in ch][:4], sum(len(b) for _, b in ch), rec['revid'])
json.dump({k: [v[0], {'host': v[1]['host'], 'title': v[1]['title'], 'revid': v[1]['revid']}] for k, v in out.items()}, open(W + '/chapters.json', 'w'), ensure_ascii=False)
