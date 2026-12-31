"""The Canterbury Tales, Skeat's text (Oxford 1894, 2nd ed. 1900). Kept: Chaucer's verse and prose and the manuscripts' own rubrics.
Left out (Skeat's matter): introduction, variant-reading notes, page and line references, his remarks, and the Tale of Gamelyn (appendix, not Chaucer's)."""
import sys, os, re
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/dec-raw/missingbooks'))
from tools import *
SIG = re.compile(r'\b(E|Hn|Hl|Cp|Pt|Ln|Cm|Harl|Ha|Tyr|Dd|Sl)\.|_rest_|_om\._|^HEADING\.')
def is_variant(b):
    return all(l.startswith('    ') for l in b if l.strip()) and (SIG.search(b[0].strip()) or re.match(r'\s{4}\d+(, \d+)*\. ', b[0])) and len(SIG.findall(' '.join(b))) >= 1
def clean(b):
    out = []
    for l in b:
        if re.fullmatch(r'\s*\[\d+(: [^\]]*)?\]\s*', l) or re.fullmatch(r'\s*\[[ivxl]+\]\s*', l): continue
        l = re.sub(r'\s*\[\d+: T\. [^\]]*\]', '', l); l = re.sub(r' \[[ivxlc]+\]$|\s\[\d+\]$', '', l)
        l = re.sub(r'(\S)\s{3,}\(?\d+\)?\s*$', r'\1', l); l = re.sub(r'^(\s*)=', r'\1', l); l = re.sub(r'=\s*$', '', l); l = re.sub(r'/(\d+)\b', '/', l)
        l = re.sub(r'=([^=]+)=', r'\1', l)
        l = re.sub(r'\s*\[T\. [^\]]*?(\]|$)', '', l); l = re.sub(r'\s*\[\d{1,3}\]\s*', ' ', l).rstrip() if re.search(r'\[\d{1,3}\]', l) else l
        l = re.sub(r'(\S)\s{3,}=[^=]*=?\s*$', r'\1', l); l = re.sub(r'\[([^\W\d_][\w-]*)\]', r'\1', l)
        if not l.strip(): continue
        out.append(l)
    return out
def build():
    B = blocks_of(22120); T = [flat(b) for b in B]
    s = next(i for i, x in enumerate(T) if x.startswith('GROUP A. THE PROLOGUE')); e = next(i for i, x in enumerate(T) if i > s and x.startswith('APPENDIX TO GROUP A'))
    star = lambda i: bool(re.fullmatch(r'[* ]+', T[i]))
    DROP = ('*** _For a spurious', '_It seems to have been Chaucer')
    ch, group, dropped, pend = [], '', {'variant': 0, 'note': 0}, False
    for i in range(s, e):
        x = T[i]
        if star(i): continue
        letters = [c for c in x if c.isalpha()]
        if (star(i - 1) or pend) and letters and sum(c.isupper() for c in letters) / len(letters) > 0.8 and not x.startswith(('=', '‘', 'HERE', 'HEER')):
            m = re.match(r'^GROUP ([A-I])\.?\s*(.*)$', x)
            if m:
                group = m.group(1)
                if not m.group(2): pend = True; continue
                x = m.group(2)
            pend = False
            if ch and not ch[-1][1]: ch[-1][1].append(pg_text.block_markdown(clean(B[i]))); continue
            ch.append([sentence(x.strip('[]. '), ' ') + (f' (group {group})' if group else ''), []]); group = ''; continue
        pend = False
        if x.startswith(DROP) or re.match(r'^[\[(]_', x) or re.match(r'^\[?\d+(, \d+)*\. (_|MSS|All|So |I supply|Misnumbered)', x) \
           or x.startswith(('NOTE. _', 'COLOPHON. ', '*** ', '(NERO', 'followed by—')) or (len(x) < 400 and re.search(r'Tyrwhitt|\bT\. \d+ sqq|_see_ p\. \d+', x)): dropped['note'] += 1; continue
        if is_variant(B[i]): dropped['variant'] += 1; continue
        if not ch: continue
        b = clean(B[i])
        if b and any(l.strip() for l in b): ch[-1][1].append(pg_text.block_markdown(b))
    fix = lambda b: re.sub(r'(?m)(\S) {3,}\(?\d+\)?(  )?$', r'\1\2', re.sub(r'\s*\\\[Statius, \*Theb\.\* xii\. 519\.\\\]', '', b))
    return [(t, fix('\n\n'.join(bs))) for t, bs in ch if bs], dropped
if __name__ == '__main__':
    ch, d = build(); print(d, len(ch), sum(len(b) for _, b in ch))
    for t, b in ch: print(f'  [{t}] {len(b)} | {b[:60]!r} ... {b[-50:]!r}')
