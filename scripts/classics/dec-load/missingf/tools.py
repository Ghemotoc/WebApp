"""Splitting by an ordered list of headings (decmissingf). Every word kept comes from the source file."""
import sys, os, re
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/dec-raw/freeday')); sys.path.insert(0, os.path.expanduser('~/Ghemotoc/dec-raw/missingbooks'))
from split import blocks_of, flat, outline, cut
import pg_text
from sentence import sentence
def norm(s): return re.sub(r'[\W_]+', ' ', s).strip().lower()
def by_heads(n, heads, end=None, sub=0, after=0, blocks=None):
    """heads: list of (heading text or regex, title or None). Found in order, each as a whole block, after the previous one."""
    B = blocks if blocks is not None else blocks_of(n); T = [flat(b) for b in B]
    pos, idx = after, []
    for h, title in heads:
        rx = h if h.startswith('^') else '^' + re.escape(norm(h)) + '$'
        j = next((i for i in range(pos, len(T)) if re.search(rx, norm(T[i]) if not h.startswith('^') else T[i])), None)
        if j is None: raise SystemExit(f'{n}: heading not found after block {pos}: {h!r}')
        idx.append((j, title or T[j])); pos = j + 1
    e = next((i for i in range(pos, len(T)) if end and re.search(end, T[i])), len(T))
    out = []
    for k, (j, title) in enumerate(idx):
        z = idx[k + 1][0] if k + 1 < len(idx) else e; s = j + 1
        for _ in range(sub):
            if s < z and len(T[s]) < 160: title += ' – ' + T[s]; s += 1
        body = '\n\n'.join(pg_text.block_markdown(b) for b in B[s:z]).strip()
        out.append([cut(title.strip()), body])
    return out
