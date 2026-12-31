# decmissingh: words for peoples that old texts often used as insults, per book, with a few contexts to judge by.
import json, glob, re, os, collections
W = os.path.expanduser('~/Ghemotoc/dec-raw/missingbooks2/work/works/decmissingh')
SL = {'en': r"\b(nigg\w*|darke?y|darkies|coons?|chinks?|chinam[ae]n|dagoes?|injuns?|redskins?|savages?|pickaninn\w*|heathen chinee|jews?|gipsy|gipsies|gypsy|gypsies|blacks?|negro\w*)\b",
      'pl': r"\b(murzyn\w*|żyd\w*|żydzi\w*|cygan\w*|parch\w*)\b",
      'uk': r"\b(жид\w*|циган\w*|арап\w*)\b",
      'it': r"\b(negr\w*|giude\w*|ebre\w*|zingar\w*|mor[oi]\b|turc\w*)",
      'pt': r"\b(pret[oa]s?|negr\w*|ciganos?|judeus?|judia|mour[oa]s?)\b"}
for f in sorted(glob.glob(W + '/*.json')):
    if os.path.basename(f).startswith('_'): continue
    w = json.load(open(f)); lang = w['id'][:2]
    t = '\n'.join(c['body'] for c in w['chapters'])
    m = list(re.finditer(SL[lang], t, re.I))
    c = collections.Counter(x.group(0).lower() for x in m)
    print(f"{w['id']}\t{len(m)}\t{dict(c.most_common(8))}")
    for x in m[:3]: print('   ', repr(t[max(0, x.start()-70):x.end()+50]))
