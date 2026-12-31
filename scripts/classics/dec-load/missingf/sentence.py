import re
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
