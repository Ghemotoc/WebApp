"""decmissingf: The Single Hound (en.wikisource, rev 15278384): Dickinson's own poems; Martha Dickinson Bianchi's preface left out."""
import sys, os, json, re
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/classics-bulk-dec/scripts/classics/eu-download/tools'))
import convert_ws
D = os.path.expanduser('~/Ghemotoc/dec-raw/missingbooks')
r = json.load(open(D + '/ws/en-dec-the-single-hound.json'))
ch = [tuple(c[:2]) for c in convert_ws.convert(r, 'The Single Hound')]
assert ch[0][0] == 'Preface' and ch[0][1].startswith("THE EDITOR'S PREFACE")
open(D + '/ws/en-dec-the-single-hound.txt', 'w').write('\n\n'.join(t + '\n\n' + b for t, b in ch[1:]))
poems = []
for t, b in ch[1:]:
    b = re.sub(r'^THE SINGLE HOUND\.\n\n', '', b)
    m = re.match(r'^([IVXLC]+)\.\n\n', b)
    poems.append(((m.group(1) + '. ' + t.replace('*', '')) if m else t.replace('*', ''), b[m.end():] if m else b, t.replace('*', '')))
assert poems[0][1].startswith('*TO SUE.*') and len(poems) == 143, (len(poems), poems[0][0])
out, cur = [], []
def flush():
    if cur: out.append((cur[0][2] if len(cur) == 1 else f'{cur[0][2]} – {cur[-1][2]}', '\n\n'.join(f'### {a}\n\n{b}' for a, b, _ in cur))); cur.clear()
out.append(('To Sue', poems[0][1].replace('*TO SUE.*\n\n', '')))
for p in poems[1:]:
    cur.append(p)
    if sum(len(x[1]) for x in cur) >= 9000: flush()
flush()
C = {'en-dec-the-single-hound': out}
for t, b in out: print(t, len(b))
json.dump(C, open(D + '/g4.json', 'w'), ensure_ascii=False)
B4 = {'en-dec-the-single-hound': ['The Single Hound: Poems of a Lifetime', 'Emily Dickinson', [1886, 1943], 1914, ['ws', 'https://en.wikisource.org/w/index.php?oldid=15278384', D + '/ws/en-dec-the-single-hound.txt'], 1914,
   'poem', '13_plus', ['lyric_poetry', 'spiritual_poetry'], ['death', 'nature', 'faith', 'friendship', '19th century'],
   "The 142 poems Emily Dickinson sent over forty years to her friend and sister-in-law Susan, first printed in 1914: short, strange poems on the soul, nature, God and death, opening with Adventure most unto itself."]}
json.dump(B4, open(D + '/b4.json', 'w'), ensure_ascii=False)
