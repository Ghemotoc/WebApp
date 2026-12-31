"""decmissingf: the Project Gutenberg books of group 1 (coordinator 31 Dec 2026 19:03 UTC)."""
import sys, os, re, json
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/dec-raw/missingbooks'))
from tools import *
import build
C = {}
def tidy(t): return re.sub(r'[_*]', '', t).strip(' ,.')
# English Fairy Tales: Jacobs's own front matter, the 43 tales, his own notes and references.
EFT = ['TOM TIT TOT', 'THE THREE SILLIES', 'THE ROSE-TREE', 'THE OLD WOMAN AND HER PIG', 'HOW JACK WENT TO SEEK HIS FORTUNE', 'MR. VINEGAR', 'NIX NOUGHT NOTHING',
       'JACK HANNAFORD', 'BINNORIE', 'MOUSE AND MOUSER', "CAP O' RUSHES", 'TEENY-TINY', 'JACK AND THE BEANSTALK', 'THE STORY OF THE THREE LITTLE PIGS', 'THE MASTER AND HIS PUPIL',
       'TITTY MOUSE AND TATTY MOUSE', 'JACK AND HIS GOLDEN SNUFF-BOX', 'THE STORY OF THE THREE BEARS', 'JACK THE GIANT-KILLER', 'HENNY-PENNY', 'CHILDE ROWLAND', 'MOLLY WHUPPIE',
       'THE RED ETTIN', 'THE GOLDEN ARM', 'THE HISTORY OF TOM THUMB', 'MR. FOX', 'LAZY JACK', 'JOHNNY-CAKE', "EARL MAR'S DAUGHTER", 'MR. MIACCA', 'WHITTINGTON AND HIS CAT',
       'THE STRANGE VISITOR', 'THE LAIDLY WORM OF SPINDLESTON HEUGH', 'THE CAT AND THE MOUSE', 'THE FISH AND THE RING', "THE MAGPIE'S NEST", 'KATE CRACKERNUTS',
       'THE CAULD LAD OF HILTON', 'THE ASS, THE TABLE, AND THE STICK', 'FAIRY OINTMENT', "THE WELL OF THE WORLD'S END", 'MASTER OF ALL MASTERS', 'THE THREE HEADS OF THE WELL']
B = blocks_of(7439); T = [flat(b) for b in B]; a = next(i for i, x in enumerate(T) if x.startswith('_HOW TO GET INTO THIS BOOK'))
p = next(i for i, x in enumerate(T) if x == 'PREFACE'); c = next(i for i, x in enumerate(T) if x == 'CONTENTS')
front = [['How to get into this book', '\n\n'.join(pg_text.block_markdown(b) for b in B[a + 1:p])], ['Preface', '\n\n'.join(pg_text.block_markdown(b) for b in B[p + 1:c])]]
tales = by_heads(7439, [(h, None) for h in EFT] + [('OYEZ-OYEZ-OYEZ', 'Notes and references')], after=c + 2)
EFTT = ['Tom Tit Tot', 'The three sillies', 'The rose-tree', 'The old woman and her pig', 'How Jack went to seek his fortune', 'Mr. Vinegar', 'Nix Nought Nothing',
        'Jack Hannaford', 'Binnorie', 'Mouse and mouser', "Cap o' Rushes", 'Teeny-tiny', 'Jack and the beanstalk', 'The story of the three little pigs', 'The master and his pupil',
        'Titty Mouse and Tatty Mouse', 'Jack and his golden snuff-box', 'The story of the three bears', 'Jack the Giant-Killer', 'Henny-Penny', 'Childe Rowland', 'Molly Whuppie',
        'The Red Ettin', 'The golden arm', 'The history of Tom Thumb', 'Mr. Fox', 'Lazy Jack', 'Johnny-cake', "Earl Mar's daughter", 'Mr. Miacca', 'Whittington and his cat',
        'The strange visitor', 'The Laidly Worm of Spindleston Heugh', 'The cat and the mouse', 'The fish and the ring', "The magpie's nest", 'Kate Crackernuts',
        'The Cauld Lad of Hilton', 'The ass, the table, and the stick', 'Fairy ointment', "The well of the world's end", 'Master of all masters', 'The three heads of the well', 'Notes and references']
assert len(EFTT) == len(tales)
C['en-dec-english-fairy-tales'] = front + [[t, b] for t, (_, b) in zip(EFTT, tales)]
# Cautionary Tales: dedication and introduction, then the eleven tales with their subtitles.
CT = ['JIM,', 'HENRY KING,', 'MATILDA,', 'FRANKLIN HYDE,', 'GODOLPHIN HORNE,', 'ALGERNON,', 'HILDEBRAND,', 'LORD LUNDY,', 'REBECCA,', 'GEORGE,', 'CHARLES AUGUSTUS FORTESCUE,']
B = blocks_of(27424); T = [flat(b) for b in B]; d = next(i for i, x in enumerate(T) if x.startswith('DEDICATED')); n = next(i for i, x in enumerate(T) if x == 'INTRODUCTION')
ct = by_heads(27424, [(h, None) for h in CT], sub=1, after=n)
C['en-dec-cautionary-tales-for-children'] = [['Dedication', '\n\n'.join(pg_text.block_markdown(b) for b in B[d:n])],
    ['Introduction', '\n\n'.join(pg_text.block_markdown(b) for b in B[n + 1:next(i for i, x in enumerate(T) if x == 'JIM,')]).replace('\n\n\\*       \\*       \\*       \\*       \\*', '')]] + \
    [[re.sub(r'^([A-Z][A-Z ]+),? – ', lambda m: m.group(1).title() + ' – ', tidy(t)).replace(', – ', ' – '), b] for t, b in ct]
# The Children of the New Forest: 27 chapters.
C['en-dec-the-children-of-the-new-forest'] = by_heads(6471, [(f'CHAPTER {r}.', f'Chapter {r}') for r in 'I II III IV V VI VII VIII IX X XI XII XIII XIV XV XVI XVII XVIII XIX XX XXI XXII XXIII XXIV XXV XXVI XXVII'.split()], end=r'^THE END\.$')
# Mathilda: Mary Shelley's text only; Elizabeth Nitchie's preface, introduction, notes and The Fields of Fancy left out; her note numbers and [sic] go,
# letters and stops she supplied in square brackets stay without the brackets.
MR = ['CHAP. I'] + [f'CHAPTER {r}' for r in 'II III IV V VI VII VIII IX X XI XII'.split()]
m = by_heads(15238, [(h, f'Chapter {h.split()[-1]}') for h in MR], end=r'^NOTES TO _MATHILDA_')
def unbr(b):
    b = re.sub(r'\\?\[\d+\\?\]', '', b); b = re.sub(r'\s*\\?\[_?sic_?\\?\]', '', b)
    # Letters Nitchie supplied inside a word keep her brackets (as printed); a stop or a whole word she supplied loses them.
    return re.sub(r'(?<![^\W\d_])\\?\[([^\]\d]{1,12}?)\\?\](?![^\W\d_])', lambda x: '[' + x.group(1) + ']' if re.fullmatch(r'[A-F]', x.group(1)) else x.group(1), b)
C['en-dec-mathilda'] = [[t, unbr(b)] for t, b in m]
# A Boy's Will: Frost's contents with his own glosses, then the three parts.
BW1 = ['Into My Own', 'Ghost House', 'My November Guest', 'Love and a Question', 'A Late Walk', 'Stars', 'Storm Fear', 'Wind and Window Flower', 'To the Thawing Wind',
       'A Prayer in Spring', 'Flower-gathering', 'Rose Pogonias', 'Asking for Roses', 'Waiting--Afield at Dusk', 'In a Vale', 'A Dream Pang', 'In Neglect', 'The Vantage Point', 'Mowing', 'Going for Water']
BW2 = ['Revelation', 'The Trial by Existence', 'In Equal Sacrifice', 'The Tuft of Flowers', 'Spoils of the Dead', 'Pan with Us', "The Demiurge's Laugh"]
BW3 = ['Now Close the Windows', 'A Line-storm Song', 'October', 'My Butterfly', 'Reluctance']
B = blocks_of(3021); T = [flat(b) for b in B]; cc = next(i for i, x in enumerate(T) if x == 'CONTENTS')
ALT = {'To the Thawing Wind': 'To the Thawing Wind (audio)', 'Waiting--Afield at Dusk': 'Waiting Afield at Dusk'}
poems = by_heads(3021, [(ALT.get(h, h), h.replace('--', '—')) for h in BW1 + BW2 + BW3], after=cc + 1)
contents = '\n'.join(l.rstrip() for b in B[cc + 1:cc + 1 + next(k for k in range(1, 9) if T[cc + k].startswith('Into My Own') and k > 0) ] for l in b)
cont = open(os.path.expanduser('~/Ghemotoc/dec-raw/raw/pg/3021.txt'), encoding='utf-8').read(); cont = cont[cont.index('CONTENTS') + 8:cont.index('\nInto My Own\n')].replace(' (audio)', '')
cmd = []
for l in cont.strip('\n').split('\n'):
    if not l.strip(): continue
    ind = len(l) - len(l.lstrip())
    cmd.append(('**' + l.strip() + '**') if ind == 4 else (l.strip().replace('--', '—') if ind == 8 else '*' + l.strip() + '*'))
glosses = re.sub(r'\*\s*\n\*', ' ', '  \n'.join(cmd))
def group(ps): return '\n\n'.join(f'### {t}\n\n{b}' for t, b in ps)
C['en-dec-a-boys-will'] = [['The poems, with a line on each', glosses], ['Part I', group(poems[:20])], ['Part II', group(poems[20:27])], ['Part III', group(poems[27:])]]
# Mountain Interval: the dedication and the 33 poems (The Hill Wife with its five parts); the publisher's pages at the end go.
MI = ['_THE ROAD NOT TAKEN_', 'CHRISTMAS TREES', "AN OLD MAN'S WINTER NIGHT", 'A PATCH OF OLD SNOW', 'IN THE HOME STRETCH', 'THE TELEPHONE', 'MEETING AND PASSING', 'HYLA BROOK',
      'THE OVEN BIRD', 'BOND AND FREE', 'BIRCHES', 'PEA BRUSH', 'PUTTING IN THE SEED', 'A TIME TO TALK', 'THE COW IN APPLE TIME', 'AN ENCOUNTER', 'RANGE-FINDING', 'THE HILL WIFE',
      'THE BONFIRE', "A GIRL'S GARDEN", 'THE EXPOSED NEST', '"OUT, OUT--"', "BROWN'S DESCENT", 'THE GUM-GATHERER', 'THE LINE-GANG', 'THE VANISHING RED', 'SNOW', '_THE SOUND OF THE TREES_']
B = blocks_of(29345); T = [flat(b) for b in B]; dd = next(i for i, x in enumerate(T) if x.startswith('TO YOU'))
mi = by_heads(29345, [(h, None) for h in MI], end=r'^SOME RECENT POETRY$', after=dd + 3)
text = ' '.join(b for _, b in mi)
def hill(b):  # the parts of The Hill Wife as subheadings
    return re.sub(r'(?m)^(LONELINESS|HOUSE FEAR|THE SMILE|THE OFT-REPEATED DREAM|THE IMPULSE)$', lambda x: '#### ' + sentence(x.group(1), text), b)
mi = [[tidy(sentence(t.replace('_', ''), text)).replace('"out, out--', '“Out, Out—”').replace("Brown's descent", "Brown's descent"), hill(b)] for t, b in mi]
mi = [[t, b] for t, b in mi]
ded = '\n\n'.join(pg_text.block_markdown(b) for b in B[dd:dd + 2])
C['en-dec-mountain-interval'] = [['To you who least need reminding', ded]] + [[f'Poems {k + 1}', ''] for k in []] + \
    [['The road not taken – Bond and free', group(mi[:10])], ['Birches – The hill wife', group(mi[10:18])], ['The bonfire – The vanishing red', group(mi[18:26])], ['Snow – The sound of the trees', group(mi[26:])]]
import canterbury
C['en-dec-the-canterbury-tales-and-other-poems'] = build.finish(canterbury.build()[0], 'en')
def rejoin(b):
    ps = b.split('\n\n'); out = [ps[0]]
    for q in ps[1:]:
        last = out[-1].split('  \n')[-1]
        if (q[:1].islower() or (len(last.split()) == 1 and last[-1:].isalpha())) and not re.search(r'[.!?:;"\'”’]$', last):
            out[-1] += (' ' if len(last.split()) <= 2 else '  \n') + q
        else: out.append(q)
    return '\n\n'.join(out)
C['en-dec-cautionary-tales-for-children'] = [(t, rejoin(b)) for t, b in C['en-dec-cautionary-tales-for-children']]
for k in C: C[k] = [(t, re.sub(r'\n\n(\\\*\s*)+$', '', b.replace('\\_', '')).rstrip()) for t, b in C[k] if b.strip()]
for k in sys.argv[1:] or C: print(k, len(C[k]), sum(len(b) for _, b in C[k])); outline(C[k])
json.dump(C, open(os.path.expanduser('~/Ghemotoc/dec-raw/missingbooks/g3.json'), 'w'), ensure_ascii=False)
