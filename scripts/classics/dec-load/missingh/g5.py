"""Missing books group 2, Project Gutenberg ones (coordinator 31 Dec 2026 18:58 and 20:00 UTC). Every word kept comes from the source file."""
import sys, os, re, json
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/dec-raw/missingbooks'))
from tools import *
import build
C = {}
ROM = lambda a, b: [r for r in ROMANS[a - 1:b]]
def roman(n):
    out = ''
    for v, s in ((50, 'L'), (40, 'XL'), (10, 'X'), (9, 'IX'), (5, 'V'), (4, 'IV'), (1, 'I')):
        while n >= v: out += s; n -= v
    return out
# The Chinese Fairy Book (Wilhelm, tr. Martens, 1921): the 74 tales with Wilhelm's own notes after them; Martens's
# preface (the translator's) and the publisher's list left out; the section headings go in front of their first tale.
B = blocks_of(29939); T = [flat(b) for b in B]
start = [i for i, x in enumerate(T) if x == 'NURSERY FAIRY TALES'][1]
SECTIONS = {'NURSERY FAIRY TALES', 'LEGENDS OF THE GODS', 'TALES OF SAINTS AND MAGICIANS', 'NATURE AND ANIMAL TALES', 'GHOST STORIES', 'HISTORIC LEGENDS', 'LITERARY FAIRY TALES'}
heads = [(roman(k), None) for k in range(1, 75)]
tales = by_heads(29939, heads, end=r'^THE END$', sub=1, after=start)
text = '\n'.join(T)
out = []
for k, (t, b) in enumerate(tales):
    name = t.split(' – ', 1)[1]
    # a section heading at the end of a tale belongs to the next tale; the book's running head goes
    paras = b.split('\n\n')
    while paras and paras[-1].strip() in SECTIONS | {'THE CHINESE FAIRY BOOK'}: paras.pop()
    out.append([sentence(name, text), '\n\n'.join(paras)])
FIX = {"The favorite of fortune and the child of ILL luck": "The favorite of fortune and the child of ill luck",
       "The Herd boy and the Weaving maiden": "The herd boy and the weaving maiden", "The morning and the Evening Star": "The morning and the evening star",
       "The Queen of Heaven": "The queen of heaven", "The three Ruling gods": "The three ruling gods", "The god of War": "The god of war",
       "The eight Immortals (I)": "The eight immortals (I)", "The eight Immortals (II)": "The eight immortals (II)", "Sky o'dawn": "Sky O'Dawn",
       "The King of Huai Nan": "The king of Huai Nan", "The spirit of the wu-lian Mountain": "The spirit of the Wu-Lian Mountain",
       "The King of the ants": "The king of the ants", "The spirits of the Yellow river": "The spirits of the Yellow River",
       "The ghost who was Foiled": "The ghost who was foiled", "The night on the Battlefield": "The night on the battlefield",
       "The sorcerer of the white lotus Lodge": "The sorcerer of the White Lotus Lodge", "How Molo stole the lovely rose-red": "How Molo stole the lovely Rose-Red",
       "The monk of the yangtze-kiang": "The monk of the Yangtze-kiang", "The Frog princess": "The frog princess",
       "How the five Ancients became men": "How the five ancients became men"}
C['en-dec-the-chinese-fairy-book'] = [[FIX.get(t, t), b] for t, b in out]
# Original Stories from Real Life (Wollstonecraft, 1791; the 1796 edition): her preface, introduction and the 25 chapters.
B = blocks_of(64275); T = [flat(b) for b in B]
pre = T.index('PREFACE.'); intro = T.index('INTRODUCTION.'); cont = T.index('CONTENTS.')
chs = by_heads(64275, [(rf'^CHAP\. {roman(k)}\.? ', None) for k in range(1, 26)], end=r'^_FINIS\._$', after=cont + 51)
# the chapter's own summary line stays at the head of its chapter, in italics as printed
chs = [[f'Chapter {roman(k + 1)}', '*' + re.sub(r'^CHAP\. [IVXL]+\.? ', '', t).strip('_ ') + '*\n\n' + b] for k, (t, b) in enumerate(chs)]
C['en-dec-original-stories-from-real-life'] = [['Preface', '\n\n'.join(pg_text.block_markdown(b) for b in B[pre + 1:intro])],
    ['Introduction', '\n\n'.join(pg_text.block_markdown(b) for b in B[intro + 1:cont])]] + chs
# The Wouldbegoods (Nesbit, 1901): the 14 chapters.
B = blocks_of(794); T = [flat(b) for b in B]
c = next(i for i, x in enumerate(T) if x == 'CONTENTS')
w = by_heads(794, [(rf'^CHAPTER {k}\. ', None) for k in range(1, 15)], end=r'^(End of (the )?Project Gutenberg|THE END)', after=c + 1)
text = '\n'.join(T)
WT = ['The jungle', 'The Wouldbegoods', "Bill's tombstone", 'The tower of mystery', 'The waterworks', 'The circus',
      'Being beavers; or, the young explorers (Arctic or otherwise)', 'The high-born babe', 'Hunting the fox', 'The sale of antiquities',
      'The benevolent bar', 'The Canterbury pilgrims', "The dragon's teeth; or, army-seed", "Albert's uncle's grandmother; or, the long-lost"]
C['en-28'] = [[f'Chapter {k + 1}: {WT[k]}', b] for k, (t, b) in enumerate(w)]
# Nesbit's dedication, one line, at the head of the first chapter
C['en-28'][0][1] = '*' + T[4] + '*\n\n' + C['en-28'][0][1]
for i, ch in C.items():
    print(i, len(ch), sum(len(b) for _, b in ch))
    if len(sys.argv) > 1 and sys.argv[1] in (i, 'all'): outline(ch)
json.dump(C, open('g5.json', 'w'), ensure_ascii=False)
# The New Treasure Seekers (Nesbit, 1904; the New York edition of the same year): her dedication and the 13 stories.
B = blocks_of(25496); T = [flat(b) for b in B]
NT = ['THE ROAD TO ROME; OR, THE SILLY STOWAWAY', 'THE CONSCIENCE-PUDDING', 'ARCHIBALD THE UNPLEASANT', 'OVER THE WATER TO CHINA', 'THE YOUNG ANTIQUARIES',
      'THE INTREPID EXPLORER AND HIS LIEUTENANT', "THE TURK IN CHAINS; OR, RICHARD'S REVENGE", 'THE GOLDEN GONDOLA', 'THE FLYING LODGER', "THE SMUGGLER'S REVENGE",
      'ZAIDA, THE MYSTERIOUS PROPHETESS OF THE GOLDEN ORIENT', "THE LADY AND THE LICENSE; OR, FRIENDSHIP'S GARLAND", 'THE POOR AND NEEDY']
NTT = ['The road to Rome; or, the silly stowaway', 'The conscience-pudding', 'Archibald the unpleasant', 'Over the water to China', 'The young antiquaries',
       'The intrepid explorer and his lieutenant', "The Turk in chains; or, Richard's revenge", 'The golden gondola', 'The flying lodger', "The smuggler's revenge",
       'Zaida, the mysterious prophetess of the golden Orient', "The lady and the license; or, friendship's garland", 'The poor and needy']
li = next(i for i, x in enumerate(T) if x == 'LIST OF ILLUSTRATIONS')
nts = by_heads(25496, [(h, t) for h, t in zip(NT, NTT)], end=r'^(THE END\.?|Transcriber.s Note.*)$', after=li + 1)
# the printed drop capitals: the first word of each story in capitals, as "WE Bastables"
nts = [[t, re.sub(r'^(["*]*)([A-Z][A-Z\']+)(?=[ ,])(?! [A-Z]{2})', lambda m: m.group(1) + m.group(2)[0] + m.group(2)[1:].lower(), b)] for t, b in nts]
nts[-1][1] = re.sub(r'(\n\n\\\*( +\\\*)+)+\s*$', '', nts[-1][1])
ded = next(i for i, x in enumerate(T) if x.startswith('TO ARTHUR WATTS'))
nts[0][1] = '*' + T[ded] + '*\n\n' + nts[0][1]
C['en-66'] = nts
print('en-66', len(nts), sum(len(b) for _, b in nts)); outline(nts) if 'en-66' in sys.argv else None
json.dump(C, open('g5.json', 'w'), ensure_ascii=False)
