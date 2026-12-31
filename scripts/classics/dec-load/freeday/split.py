"""Hand-configured splitter for decfreeday: body between a start and an end block, chapters at heading blocks.
Illustration markers go (text only). Every word kept comes from the source file."""
import sys, os, re, json
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/classics-bulk-dec/scripts/classics/dec-load'))
import pg_text, build
PG = os.path.expanduser('~/Ghemotoc/dec-raw/raw/pg')
def blocks_of(n):
    if isinstance(n, str) and n.startswith('pga:'):
        t = open(os.path.expanduser(f'~/Ghemotoc/dec-raw/raw/pga/{n[4:]}.u8.txt'), encoding='utf-8').read().replace('\r', '')
        h = re.search(r'(?m)^-{20,}\s*$', t[t.find('gutenberg.net.au', 200):]) if 'gutenberg.net.au' in t[200:6000] else None
        start = t.find('gutenberg.net.au', 200) + h.end() if h else 0
        end = min([i for i in (t.rfind('End of this Project Gutenberg'), t.rfind('Project Gutenberg Australia')) if i > start] or [len(t)])
        t = re.sub(r'(?s)\[Illustration[^\]]*\]', '\n\n', t[start:end])
        return pg_text.paragraphs(t)
    t = pg_text.strip_catalogue(open(f'{PG}/{n}.txt', encoding='utf-8', errors='replace').read())
    t = re.sub(r'(?s)\[Illustration[^\]]*\]', '\n\n', t)
    return pg_text.paragraphs(t)
def flat(b): return ' '.join(l.strip() for l in b)
def split(n, start, end, head, sub=0, front=(), lang='en', group=True, part=None, psub=0, nth=1, caps=False, name='Text'):
    """start/end: regex on a block's text (first match; end searched after start, exclusive).
    head: regex for a heading block; sub: how many following short blocks join the title.
    front: [(start regex, end regex exclusive, title)] kept before the body (author's own prefaces)."""
    B = blocks_of(n); T = [flat(b) for b in B]
    s = start if isinstance(start, int) else [i for i, x in enumerate(T) if re.search(start, x)][nth - 1]
    ishead = (lambda i: pg_text.is_caps_line(B[i])) if caps else (lambda i: bool(re.search(head, T[i])))
    e = next((i for i in range(s + 1, len(T)) if end and re.search(end, T[i])), len(T))
    chapters = []
    for fs, fe, ft in front:
        a = next(i for i, x in enumerate(T) if re.search(fs, x)); z = next(i for i in range(a + 1, len(T)) if re.search(fe, T[i]))
        chapters.append([ft, B[a + 1:z] if re.fullmatch(r'[\W_]*' + re.escape(ft) + r'[\W_]*', T[a], re.I) else B[a:z]])
    i = s; prefix = ''
    while i < e:
        if part and re.search(part, T[i]):
            prefix = T[i]; i += 1
            for _ in range(psub):
                if i < e and len(T[i]) < 140 and not ishead(i): prefix += ' – ' + T[i]; i += 1
            continue
        if ishead(i):
            title = (prefix + ' – ' if prefix else '') + T[i]; prefix = ''; i += 1
            for _ in range(sub):
                if i < e and len(T[i]) < 140 and not ishead(i): title += ' – ' + T[i]; i += 1
            chapters.append([title, []])
        else:
            if not chapters: chapters.append([None, []])
            chapters[-1][1].append(B[i]); i += 1
    out = []
    for t, bs in chapters:
        body = '\n\n'.join(pg_text.block_markdown(b) for b in bs)
        if body.strip(): out.append((cut((t or name).replace('_', '').strip()), body))
    return build.finish(out, lang) if group else out
def cut(t):
    return t if len(t) <= 120 else t[:t.rfind(' ', 0, 118)].rstrip(' –,') + ' …'
def outline(ch):
    for t, b in ch: print(f'  [{t[:60]}] {len(b)} | {b[:70]!r} ... {b[-60:]!r}')
