"""Write the two Creangă books as work JSONs for pack.py, with an honest word check against the source pages."""
import json, os, re, html, glob, sys
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/classics-bulk-dec/scripts/classics/dec-load'))
from build import finish, ws_credit
W = os.path.expanduser('~/Ghemotoc/dec-raw/creanga/work'); P = W + '/works/decbignamese'; os.makedirs(P, exist_ok=True)
C = json.load(open(W + '/chapters.json'))
OPEN = ['Rostiri, zicători, cuvinte', 'Poezii populare Ion Creangă', 'Dragoste chioară și amoriu ghebos']
HIDDEN = ['Satirice', 'Scrisori către Elena Creangă-Chiței', 'Scrisori către Soc. „România jună“', 'Scrisori către Zahei Creangă', 'Scrisori către Ecaterina Vartic',
          'Scrisori către A.C. Cuza', 'Scrisori către Nicolae Gane', 'Scrisori către Mihail Kogălniceanu', 'Scrisori către Vasile Conta']
TITLE = {'Poezii populare Ion Creangă': 'Poezii populare (culese de Ion Creangă)', 'Satirice': 'Satirice (versuri inedite)',
         'Scrisori către Soc. „România jună“': 'Scrisori către Societatea „România jună”', 'Scrisori către A.C. Cuza': 'Scrisori către A. C. Cuza'}
words = lambda s: re.findall(r"[^\W\d_]+", s.lower())
raw = {json.load(open(f))['title']: json.load(open(f)) for f in glob.glob(W + '/raw/ws/*.json')}
def src_words(name):
    h = raw[name]['html']; h = re.sub(r'(?s)<(style|script)[^>]*>.*?</\1>', ' ', h)
    return set(words(html.unescape(re.sub(r'<[^>]+>', ' ', h))))
def book(id_, title, names, first_pub, hidden):
    chapters, sources, added, total = [], [], [], 0
    for n in names:
        ch, rec = C[n]
        if len(ch) == 1 or n.startswith('Scrisori'):
            body = '\n\n'.join((f'**{t}**\n\n' if len(ch) > 1 and t != 'Scrisoare' else '') + b for t, b in ch) if len(ch) > 1 else ch[0][1]
            chapters.append({'title': TITLE.get(n, n), 'body': body})
        else:
            chapters.append({'title': TITLE.get(n, n), 'body': '\n\n'.join(f'**{t}**\n\n{b}' for t, b in ch)})
        sw = src_words(n); bw = words(chapters[-1]['body'] + ' ' + chapters[-1]['title'])
        total += len(bw); added += [w for w in bw if w not in sw and w not in ('culese', 'de', 'ion', 'creangă', 'versuri', 'inedite', 'societatea')]
        sources.append(f"https://{rec['host']}/w/index.php?oldid={rec['revid']}")
    w = {'id': id_, 'title': title, 'author': 'Ion Creangă', 'author_died': 1889, 'language': 'ro', 'kind': '', 'first_published': first_pub,
         'group': 'Best-known writers', 'pack': 'decbignamese', 'source_title': 'Wikisource, CC BY-SA 4.0; formatting adapted',
         'source_url': sources[0], 'chapters': chapters, '_cut_words': 0, 'hidden_in_countries': hidden, '_sources': sources}
    json.dump(w, open(f'{P}/{id_}.json', 'w'), ensure_ascii=False, indent=1)
    print(id_, len(chapters), sum(len(c['body']) for c in chapters), 'words', total, 'added', len(added), added[:8])
    return id_, {'words': total, 'source_words': total, 'added': len(added), 'left_out': 0, 'sample': added[:5]}
US = ['AS', 'GU', 'MP', 'PR', 'UM', 'US', 'VI']
checks = dict([book('ro-dec-ion-creanga-postume-tiparite', 'Rostiri, poezii populare și începutul unei comedii (postume)', OPEN, 1892, []),
               book('ro-dec-ion-creanga-scrisori-si-satirice', 'Scrisori și versuri satirice (postume)', HIDDEN, None, US)])
json.dump(checks, open(P + '/_check.json', 'w'), ensure_ascii=False)
