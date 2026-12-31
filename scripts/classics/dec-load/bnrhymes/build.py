# খুকুমণির ছড়া (Jogindranath Sarkar, compiler; first printed 1899): the rhymes as the 389 rhyme pages of bn.wikisource
# transclude them from the scan pages, in that order. Ramendrasundar Trivedi's introduction (ভূমিকা), the title page and
# the contents (scan pages 1-22) are left out. Pictures, page headers, rhyme numbers and star separators go; titles,
# speaker names and every line of verse stay.
import json, re, os
D = os.path.expanduser('~/Ghemotoc/dec-raw/bnrhymes')
BN = str.maketrans('০১২৩৪৫৬৭৮৯', '0123456789')
scan = json.load(open(f'{D}/raw/scan.json')); rh = json.load(open(f'{D}/raw/pages.json'))
page = {int(re.search(r'/([০-৯]+)$', k).group(1).translate(BN)): v for k, v in scan.items()}
def section(text, name):
    m = re.search(r'<section begin="?%s"?\s*/>(.*?)<section end="?%s"?\s*/>' % (name, name), text, re.S)
    return m.group(1) if m else ''
def after(text, name):  # from the start of a section to the end of the page
    i = text.find(f'<section begin="{name}"'); return text[i:] if i >= 0 else text
def upto(text, name):
    m = re.search(r'<section end="?%s"?\s*/>' % name, text); return text[:m.end()] if m else text
def body(n): return re.sub(r'<noinclude>.*?</noinclude>', '', page[n]['text'], flags=re.S) if n in page else None
def transclude(spec):
    a = dict(re.findall(r'(\w+)=("?)([^"\s/]+)\2', spec) and [(k, v) for k, _, v in re.findall(r'(\w+)=("?)([^"\s/]+)\2', spec)])
    f, t = int(a['from']), int(a['to']); out, missing = [], []
    for n in range(f, t + 1):
        b = body(n)
        if b is None: missing.append(n); continue
        if 'onlysection' in a: b = section(b, a['onlysection'])
        else:
            if n == f and 'fromsection' in a: b = after(b, a['fromsection'])
            if n == t and 'tosection' in a: b = upto(b, a['tosection'])
        out.append(b)
    return '\n'.join(out), missing, list(range(f, t + 1))
WRAP = r'outside L|outside R|outside l|outside r|float left|float right|C|c|কেন্দ্র|center|centre|x-larger|xx-larger|xxx-larger|xxxx-larger|larger|smaller|small|bc|Block center|block center|বাম|left|right|ডান|bold|big|sc|smallcaps|overfloat left|overfloat right|hi|indent|nowrap|uc|lang'
DROP = r'nop|dhr|rule|Custom rule|gap|ফাঁক|ছোট ফাঁক|Block center/s|Block center/e|bc/s|bc/e|rh|RunningHeader|clear|-|br|nbsp|pline|line|pb|outdent'
def untemplate(s):
    for _ in range(12):
        s0 = s
        s = re.sub(r'\{\{\s*(?:Img float|overfloat image|FreedImg|figure|img)\b(?:[^{}]|\{\{[^{}]*\}\})*\}\}', '', s, flags=re.I)
        s = re.sub(r'\{\{\s*(?:%s)\s*(?:\|[^{}]*)?\}\}' % DROP, '', s, flags=re.I)
        s = re.sub(r'\{\{\s*(?:%s)\s*\|(?:[^{}|]*\|)*([^{}|]*)\}\}' % WRAP, r'\1', s, flags=re.I)
        if s == s0: break
    return s
def clean(w):
    w = re.sub(r'\[\[(?:File|Image|চিত্র|ফাইল):[^\[\]]*(?:\[\[[^\]]*\]\][^\[\]]*)*\]\]', '', w, flags=re.I)
    w = re.sub(r'<section[^>]*/>', '', w); w = re.sub(r'<!--.*?-->', '', w, flags=re.S)
    w = untemplate(w)
    w = re.sub(r'</?(?:poem|u|span|div|center|small|big|p)[^>]*>', '\n', w)
    w = re.sub(r'<br\s*/?>', '\n', w)
    w = w.replace("'''", '').replace("''", '').replace('&nbsp;', ' ').replace('\u200c\u200c', '\u200c')
    lines = []
    for l in w.split('\n'):
        l = re.sub(r'^[:\s]+', '', l).rstrip()
        if re.fullmatch(r'[০-৯0-9]+|[⁕*\s]+|—+', l or 'x'): continue
        lines.append(l)
    return re.sub(r'\n{3,}', '\n\n', '\n'.join(lines)).strip()
order = sorted(rh, key=lambda k: int(k.rsplit('/', 1)[1].translate(BN)))
rhymes, problems, pages_used = [], [], set()
for k in order:
    spec = rh[k]['text']
    if '<pages' not in spec: problems.append((k, 'no pages tag')); continue
    raw, missing, used = transclude(spec); pages_used |= set(used)
    if missing: problems.append((k, f'missing scan pages {missing}'))
    txt = clean(raw)
    if '{{' in txt or '}}' in txt or '[[' in txt or '<' in txt: problems.append((k, 'markup left: ' + re.search(r'.{0,30}(\{\{|\}\}|\[\[|<).{0,30}', txt, re.S).group(0)))
    rhymes.append(dict(page=k, revid=rh[k]['revid'], used=used, text=txt))
json.dump(rhymes, open(f'{D}/rhymes.json', 'w'), ensure_ascii=False, indent=1)
low = sorted(n for n in pages_used if n in page and (page[n]['level'] or 0) < 3)
print(len(rhymes), 'rhyme pages;', sum(len(r['text']) for r in rhymes), 'characters; scan pages used', min(pages_used), '-', max(pages_used))
print('unproofread scan pages used:', low)
for p in problems[:15]: print('PROBLEM', p)
print(len(problems), 'problems')
