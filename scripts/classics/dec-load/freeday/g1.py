from split import split, outline
import json, sys
C = {}
C['en-dec-the-house-at-pooh-corner'] = split(73011, r'^CHAPTER I$', r'^BOOKS FOR BOYS AND GIRLS', r'^CHAPTER [IVX]+$', sub=1, front=[(r'^_?Contradiction_?$', r'^_?Contents_?$', 'Contradiction')])
C['en-dec-when-we-were-very-young'] = split(70271, 18, r'^Transcriber', None, caps=True, group=False, front=[(r'^JUST BEFORE WE BEGIN$', r'^CONTENTS$', 'Just Before We Begin')])
C['en-dec-now-we-are-six'] = split(70516, r'^SOLITUDE$', r'^NEW UNIFORM EDITION$', None, caps=True, group=False, nth=2, front=[(r'^INTRODUCTION$', r'^CONTENTS$', 'Introduction')])
C['en-dec-the-red-house-mystery'] = split(1872, r'^CHAPTER I\. ', None, r'^CHAPTER [IVXL]+\. ', nth=2, front=[(r'^TO JOHN VINE MILNE$', r'^Contents$', 'To John Vine Milne')])
C['en-dec-memoirs-of-a-midget'] = split(39122, r'^Introduction$', None, r'^(Introduction|Chapter [A-Z][a-z]+.*)$', part=r"^(Lyndsey|Beechwood|Wanderslore|Lyme Regis|London|Monks?'s? House)$")
C['en-dec-peacock-pie'] = split(3753, 15, None, None, caps=True, group=False)
C['en-dec-the-listeners-and-other-poems'] = split(22569, 60, r'^_The Third Edition', None, caps=True, group=False)
C['en-dec-zuleika-dobson'] = split(1845, 9, None, r'^[IVXL]+$', front=[(r'^NOTE to the 1922 edition$', r'^ILLI ALMAE MATRI$', 'Note to the 1922 edition')])
C['en-dec-trents-last-case'] = split(2568, 10, r'^THE END\.?$', r'^Chapter [IVXL]+\. ', front=[(r'^To GILBERT KEITH CHESTERTON\.$', r'^Contents$', 'To Gilbert Keith Chesterton')])
C['en-dec-early-autumn'] = split(72406, 8, r'^Typographical errors', r'^CHAPTER [IVXL]+$')
C['en-dec-in-defense-of-women'] = split(1270, 9, None, r'^(Introduction|\d+\. .{3,80})$', part=r'^[IVX]+\. [A-Z].{3,60}$', group=False)
C['de-dec-jakob-von-gunten'] = split(24176, 7, None, r'^\x00$', lang='de', name='Jakob von Gunten')
C['de-dec-geschwister-tanner'] = split(36172, 8, r'^Buchdruckerei|^\[ Im folgenden', r'^[A-ZÄÖÜ][a-zäöüß]+ Kapitel\.$', lang='de')
C['de-dec-der-gehulfe'] = split(27598, 7, r'^\[ Im folgenden', r'^\x00$', lang='de', name='Der Gehülfe')
C['es-dec-el-arbol-de-la-ciencia'] = split(60464, 11, r'^ÍNDICE', r'^[IVXL]+$', sub=1, lang='es', part=r'^(PRIMERA|SEGUNDA|TERCERA|CUARTA|QUINTA|SEXTA|SÉPTIMA) PARTE$', psub=1)
C['es-dec-zalacain-el-aventurero'] = split(13264, 6, r'^ÍNDICE', r'^(PRÓLOGO|CAPÍTULO .+|EPÍLOGO)$', sub=1, lang='es', part=r'^LIBRO (PRIMERO|SEGUNDO|TERCERO)$', psub=1)
import re
POEMS = ['en-dec-when-we-were-very-young', 'en-dec-now-we-are-six', 'en-dec-peacock-pie', 'en-dec-the-listeners-and-other-poems']
def nice(t):
    small = {'a', 'an', 'and', 'the', 'of', 'in', 'on', 'to', 'at', 'for', 'or', 'by', 'with', 'from'}
    w = t.lower().split(' ')
    return ' '.join(x if (i and x in small) else (x[:1].upper() + x[1:] if x[:1].isalpha() else x[:2].upper() + x[2:] if x[:1] in "'\"" else x) for i, x in enumerate(w))
def regroup(ch, has_front, size=12000):
    out = [ch[0]] if has_front else []
    groups, cur = [], []
    for t, b in ch[1 if has_front else 0:]:
        cur.append((t, b))
        if sum(len(x[1]) for x in cur) >= size: groups.append(cur); cur = []
    if cur:
        if groups and sum(len(x[1]) for x in cur) < 4000: groups[-1] += cur
        else: groups.append(cur)
    for g in groups:
        title = g[0][0] if len(g) == 1 else g[0][0] + ' – ' + g[-1][0]
        out.append((title, '\n\n'.join(f'### {x[0]}\n\n{x[1]}' for x in g)))
    return out
for k in POEMS: C[k] = regroup(C[k], k in POEMS[:2])
for k, ch in C.items():
    t, b = ch[-1]; ch[-1] = (t, re.sub(r'(\n\n(\\\*\s*)+)+$', '', b).rstrip())
    C[k] = [(t, re.sub(r'\\_$', '', b)) for t, b in ch]
POOH = ['In which a house is built at Pooh Corner for Eeyore', 'In which Tigger comes to the Forest and has breakfast',
        'In which a search is organdized, and Piglet nearly meets the Heffalump again', "In which it is shown that Tiggers don't climb trees",
        'In which Rabbit has a busy day, and we learn what Christopher Robin does in the mornings', 'In which Pooh invents a new game and Eeyore joins in',
        'In which Tigger is unbounced', 'In which Piglet does a very grand thing', 'In which Eeyore finds the Wolery and Owl moves into it',
        'In which Christopher Robin and Pooh come to an enchanted place, and we leave them there']
ch = C['en-dec-the-house-at-pooh-corner']
C['en-dec-the-house-at-pooh-corner'] = [ch[0]] + [(f'Chapter {r} – {POOH[i]}', b) for i, ((t, b), r) in enumerate(zip(ch[1:], 'I II III IV V VI VII VIII IX X'.split()))]
# Chapter titles in capitals take sentence case, as in the chapter-title pack (coordinator, 31 Dec 18:16 UTC):
# a word keeps its capital only where the book's own running text writes it with one mid-sentence.
from collections import Counter
ROMAN = re.compile(r'^[IVXLC]+\.?$')
def sentence(title, text):
    up, low = Counter(), Counter()
    for w in re.findall(r'(?<=[a-zà-ÿß,;] )([^\W\d_]+)', text):
        (up if w[0].isupper() else low)[w.lower()] += 1
    def fix(seg):
        letters = [c for c in re.sub(r'\((part|Teil|parte) \d+\)', '', seg) if c.isalpha()]
        caps = letters and sum(c.isupper() for c in letters) / len(letters) > 0.8
        if not caps: return re.sub(r'^CHAPTER\b', 'Chapter', seg)
        out = []
        for i, w in enumerate(re.split(r'(\s+)', seg)):
            core = re.sub(r'[^\w]', '', w)
            if not core or w.isspace(): out.append(w); continue
            if ROMAN.match(core) and core.isupper() and len(core) <= 6 and core not in ('I',) or (core == 'I' and i > 0 and out and out[-1].strip() == ''):
                out.append(w); continue
            lw = w.lower()
            keep = up[core.lower()] > low[core.lower()]
            first = not any(x.strip() for x in out)
            out.append(re.sub(r'[^\W\d_]', lambda m: m.group(0).upper(), lw, count=1) if (first or keep) else lw)
        return ''.join(out)
    parts = [fix(p) for p in title.split(' – ')]
    return ' – '.join(p.rstrip('.') if not re.search(r'\.\.\.$', p) else p for p in parts)
FRONT = {'Just Before We Begin': 'Just before we begin', 'To John Vine Milne': 'To John Vine Milne', 'Note to the 1922 edition': 'Note to the 1922 edition', 'To Gilbert Keith Chesterton': 'To Gilbert Keith Chesterton'}
for k in C:
    text = ' '.join(b for _, b in C[k])
    C[k] = [(FRONT.get(t) or sentence(t, text), b) for t, b in C[k]]
FIXES = {"'miss 7'": "'Miss 7'", 'no bud in may': 'no bud in May'}
for k in C:
    C[k] = [(re.sub('|'.join(map(re.escape, FIXES)), lambda m: FIXES[m.group(0)], t), b) for t, b in C[k]]
for k in sys.argv[1:] or C: print(k, len(C[k])); outline(C[k])
json.dump(C, open('g1.json', 'w'), ensure_ascii=False)
