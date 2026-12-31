"""decfreeday group 2: books first printed in 1931 (free in the US from 1 Jan 2027), from Project Gutenberg Australia."""
from split import split, outline, blocks_of, flat
import json, sys, re
_g1 = open('g1.py').read()
exec('from collections import Counter' + _g1.split('from collections import Counter', 1)[1].split('FRONT =')[0])  # sentence(), as in group 1
C = {}
WAVES = (r'^(The sun had not yet risen|The sun rose higher|The sun rose\.  Bars|The sun fell in sharp wedges|The sun had risen to its full height|'
         r'The sun no longer stood|The sun had now sunk lower|The sun was sinking|Now the sun had sunk)')
# The Waves prints no headings: nine sections, each opening with the italic passage about the sun and the sea.
import split as _sp
_B = blocks_of('pga:0201091'); _T = [flat(b) for b in _B]
_starts = [i for i, x in enumerate(_T) if re.match(WAVES, x)]
_starts = [i for i in _starts if i - 1 not in _starts and i - 2 not in _starts]
_end = next(i for i, x in enumerate(_T) if x == 'THE END')
C['en-dec-the-waves'] = _sp.build.finish([(f'Part {n + 1}', '\n\n'.join(_sp.pg_text.block_markdown(b) for b in _B[a:z]))
                                          for n, (a, z) in enumerate(zip(_starts, _starts[1:] + [_end]))], 'en')
C['en-dec-maid-in-waiting'] = split('pga:0300221', 4, end=r'^THE END$', head=r'^CHAPTER [IVXL]+$', front=[(r'^To Frank Galsworthy$', r'^MAID IN WAITING$', 'Dedication')])
C['en-dec-mapp-and-lucia'] = split('pga:0501131', 10, None, r'^\d{1,2}$')
C['en-dec-turnabout'] = split('pga:0600291', 11, r'^THE END$', front=[(r'^For my Brother, Skyring', r'^CONTENTS$', 'Dedication')], head=r'^CHAPTER [IVXL]+\b')
C['en-dec-mourning-becomes-electra'] = split('pga:0400141', 16, r'^THE END$', r'^(ACT (ONE|TWO|THREE|FOUR|FIVE)|HOMECOMING|THE HUNTED|THE HAUNTED)$', group=False,
                                             front=[(r'^To Carlotta my wife$', r'^Contents$', 'Dedication'), (r'^General Scene of the Trilogy$', r'^HOMECOMING$', 'General Scene of the Trilogy')])
C['en-dec-shadows-on-the-rock'] = split('pga:0200761', 19, r'^THE END$', front=[(r'^Vous me demandez', r'^BOOK ONE$', 'Epigraph')], head= r'^([IVX]+|EPILOGUE)$', part=r'^BOOK (ONE|TWO|THREE|FOUR|FIVE|SIX)$', psub=1)
# Titles: the Waves sections by their first words (the book prints no titles); the play's acts carry the play's name.
C['en-dec-the-waves'] = [(re.match(r"[^.]*", b).group(0).replace('*', '') if t == 'The Waves' or t.startswith('The sun') or t.startswith('Now the sun') else t, b) for t, b in C['en-dec-the-waves']]
out, play = [], ''
for t, b in C['en-dec-mourning-becomes-electra']:
    if t in ('HOMECOMING', 'THE HUNTED', 'THE HAUNTED'): play = t.title(); out.append((play, re.sub(r'\n\n' + play + r'\s*$', '', b)))
    elif t.startswith('ACT'): out.append((f'{play} – {t.title()}', b))
    else: out.append((t, b))
C['en-dec-mourning-becomes-electra'] = out
C['en-dec-mapp-and-lucia'] = [(f'Chapter {t}' if t.isdigit() else t, b) for t, b in C['en-dec-mapp-and-lucia']]
_t = C['en-dec-turnabout']
_m = re.match(r'\*([^*\n]+)\*\n\n', _t[1][1]); assert _t[1][0] == 'CHAPTER I' and _m
_t[1] = (f'CHAPTER I {_m.group(1)}', _t[1][1][_m.end():])
# Thorne Smith's own pages after THE END, printed under his name: the author's own words stay (coordinator, 31 Dec 18:35 UTC).
_B2 = blocks_of('pga:0600291'); _T2 = [flat(b) for b in _B2]
_a = next(i for i, x in enumerate(_T2) if x.startswith('_Wherein the Author is permitted to speak_'))
_t.append(('Wherein the Author is permitted to speak', '\n\n'.join(_sp.pg_text.block_markdown(b) for b in _B2[_a + 1:]) ))
C['en-dec-turnabout'] = [(re.sub(r'^CHAPTER ([IVXL]+)\s+', r'CHAPTER \1 – ', t), b) for t, b in C['en-dec-turnabout']]
for k in C:
    text = ' '.join(b for _, b in C[k])
    C[k] = [(t if t == 'Wherein the Author is permitted to speak' else {'General Scene of the Trilogy': 'General scene of the trilogy'}.get(t) or (t if t.startswith('To ') else sentence(t, text)), b) for t, b in C[k]]
for k in sys.argv[1:] or C: print(k, len(C[k])); outline(C[k])
json.dump(C, open('g2.json', 'w'), ensure_ascii=False)
