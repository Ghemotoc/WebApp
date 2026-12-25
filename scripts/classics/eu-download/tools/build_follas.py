"""Follas novas (Rosalía de Castro, 1880), whole book, from the catalogue's proofread HTML (book 65703).

The gl.wikisource copy holds only the dedication and a few poems (most pages are red links), so
the live book is incomplete. This builds the whole book, her text only: the dedication, "Dúas
palabras d'a autora" and the five sections, one chapter per poem. Left out: the catalogue's
licence and transcriber's note, the title page, Castelar's prologue (decided), the contents and
the errata list (already applied in the transcription).

Usage: build_follas.py raw.html out.jsonl.gz base.jsonl.gz
"""
import gzip, json, re, sys
import os
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from bs4 import BeautifulSoup, Tag
from mdtools import inline, split_long

raw, out_path, base_path = sys.argv[1:4]
soup = BeautifulSoup(open(raw, encoding='utf-8'), 'lxml')
for s in soup.select('span.pagenum, .pg-boilerplate, header, footer'):
    s.decompose()
body = soup.body
NAMES = {'San lourenzo': 'San Lourenzo', '¡Pra a habana!': '¡Pra a Habana!'}  # proper names in titles
ROMAN = re.compile(r'^[IVXLC]+$')

def nice(text):
    text = re.sub(r'\s+', ' ', text).strip()
    low = text.lower()
    for i, ch in enumerate(low):
        if ch.isalpha():
            return low[:i] + ch.upper() + low[i + 1:]
    return low

chapters, cur, section, mode = [], None, None, None
stanza_of, last_stanza = None, None

def new(title):
    global cur, last_stanza
    cur = {'title': title, 'blocks': []}; chapters.append(cur); last_stanza = None

for el in body.find_all(['h2', 'h3', 'h4', 'p']):
    text = el.get_text(' ', strip=True)
    if el.name == 'h2':
        if text == 'ÍNDICE': break
        if text == 'PRÓLOGO': mode = 'skip'; continue
        mode = 'book'
        if text.startswith('ÔS SEÑORES'):
            new('Dedicatoria'); cur['blocks'].append(inline(el).strip()); continue
        if text.startswith('DUAS PALABRAS'):
            new('Dúas palabras d’a autora'); continue
        if ROMAN.match(text):
            section = {'number': text, 'names': []}; cur = None; continue
        raise SystemExit(f'unknown h2 {text!r}')
    if mode != 'book': continue
    classes = el.get('class', [])
    if el.name == 'p' and 'subh2' in classes and section is not None and cur is None:
        section['names'].append(nice(text) if not section['names'] else nice(text).lower()); continue
    if el.name == 'h3':
        sec = ' '.join(section['names'])
        if ROMAN.match(text): title = f'{sec}, {text}'
        elif re.fullmatch(r'[*\s]+', text): title = None  # untitled: named by its first line below
        else: title = NAMES.get(nice(text), nice(text))
        first_in_section = not section.get('opened')
        new(title)
        if first_in_section:  # the section's heading opens its first poem
            section['opened'] = True
            cur['blocks'].append(f"### {section['number']}. {sec}")
        continue
    if not text: continue
    if cur is None:  # a section's own words before its first poem
        new(' '.join(section['names'])); section['opened'] = True
        cur['blocks'].append(f"### {section['number']}. {' '.join(section['names'])}")
    if el.name == 'h4':
        cur['blocks'].append(f'**{text}**'); last_stanza = None; continue
    md = inline(el).strip()
    st = el.find_parent('div', class_='estrofa')
    if st is not None:
        if st is not last_stanza:
            cur['blocks'].append([]); last_stanza = st
        cur['blocks'][-1].append(md)
    else:
        cur['blocks'].append(md); last_stanza = None

works = []
out = []
for c in chapters:
    blocks = ['  \n'.join(b) if isinstance(b, list) else b for b in c['blocks']]
    if c['title'] is None:
        first = next(b for b in c['blocks'] if isinstance(b, list))[0]
        c['title'] = re.sub(r'[\s,;:.…!?¡¿—-]+$', '', re.sub(r'[*_\\]', '', first))[:80] + '…'
    text = re.sub(r'  \n +', '  \n', '\n\n'.join(blocks))
    assert text.strip(), c['title']
    for t, piece in split_long(c['title'][:120], text, 'part'):
        out.append({'title': t[:120], 'body': piece})

base = None
for line in gzip.open(os.path.join(HERE, '..', '..', '..', '..', 'content', 'classics', 'bulk-2026-11', 'works-newgl.jsonl.gz'), 'rt', encoding='utf-8'):
    w = json.loads(line)
    if w['id'] == 'gl-new-leaves': base = w
assert base is not None
with gzip.open(base_path, 'wt', encoding='utf-8') as f:
    f.write(json.dumps(base, ensure_ascii=False) + '\n')
rec = json.loads(json.dumps(base))
rec['chapters'] = out
rec['source_title'] = 'Source edition: 1880'
rec['source_url'] = 'https://www.gutenberg.org/ebooks/65703'
rec['replaces_source'] = [base['source_url']]  # the source swap the coordinator chose, 25 Dec 2026 07:28
with gzip.open(out_path, 'wt', encoding='utf-8') as f:
    f.write(json.dumps(rec, ensure_ascii=False) + '\n')
words = sum(len(c['body'].split()) for c in out)
print(len(out), 'chapters', words, 'words')
for c in out: print(f"{len(c['body'].split()):6d}  {c['title']}")
