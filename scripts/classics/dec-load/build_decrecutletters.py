# decrecutletters: chapters cut at a letter's signature, a letter's heading or a single stanza go back into the
# printed chapter before them. Every word stays in order; the cut line becomes a line of the text again.
# Coordinator 31 Dec 2026 22:56 UTC (decrechapter step). Old rows kept in content/classics/rechapter-before/.
import sys, os, re, json, gzip
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from live_now import live  # noqa: E402
from build_batchlostlines import whole  # noqa: E402
R = os.path.expanduser('~/Ghemotoc/classics-bulk-dec'); B = f'{R}/content/classics/bulk-2026-11'
pack = sys.argv[1]; FOLD = json.load(open(sys.argv[2]))
# optional: write the rows and the before-copies to these files instead (laptop), for a combined pack
OUT_ROWS = sys.argv[3] if len(sys.argv) > 3 else None; OUT_BEFORE = sys.argv[4] if len(sys.argv) > 4 else None
LIMIT = 100000
def keep_rule(i, ch):
    f = FOLD[i]
    if isinstance(f, dict):  # {"keep": regex, "also_keep": [numbers]}
        rx = re.compile(f['keep']); also = set(f.get('also_keep', []))
        return {k for k, c in enumerate(ch, 1) if k != 1 and k not in also and not rx.search(c['title'])}
    return set(f)
def split_long(t, body):
    if len(body) <= LIMIT: return [(t, body)]
    paras = body.split('\n\n'); n = -(-len(body) // LIMIT); size = len(body) / n
    out, cur = [], []
    for p in paras:
        if cur and len('\n\n'.join(cur + [p])) > size and len(out) < n - 1: out.append(cur); cur = []
        cur.append(p)
    out.append(cur)
    return [(t if j == 0 else f'{t} (part {j + 1})', '\n\n'.join(x)) for j, x in enumerate(out)]
# the live state: every loaded patch and live chapter-title change applied (live_now), so no row undoes them
M = live(list(FOLD))
assert not any(M[i]['gone'] for i in M)
if not OUT_BEFORE: os.makedirs(f'{R}/content/classics/rechapter-before', exist_ok=True)
rows, before_rows, table = [], [], []
norm = lambda s: re.sub(r'\s+', ' ', s).split()
for i in FOLD:
    row = {k: v for k, v in M[i]['row'].items() if not k.endswith(('_from', '_to'))}; ch = M[i]['chapters']
    old = dict(row); old['chapters'] = ch; before_rows.append(old)
    fold = keep_rule(i, ch)
    new = []
    for k, c in enumerate(ch, 1):
        if k in fold and new:
            t, b = new[-1]
            new[-1] = (t, b.rstrip() + '\n\n' + c['title'].strip() + '\n\n' + (c['body'] or '').lstrip())
        else:
            new.append((c['title'], c['body'] or ''))
    out = []
    for t, b in new: out += split_long(t, b)
    # proof: the full text, titles included, is the same word for word apart from the "(part N)" of new cuts
    bw = [w for c in ch for w in norm(c['title']) + norm(c['body'] or '')]
    aw = [w for t, b in out for w in norm(re.sub(r' \(part \d+\)$', '', t) if not any(t == c['title'] for c in ch) else t) + norm(b)]
    # a new "(part N)" chapter repeats its title: drop repeated titles of new parts before comparing
    aw2 = []
    for t, b in out:
        if re.search(r' \(part \d+\)$', t) and not any(t == c['title'] for c in ch): aw2 += norm(b)
        else: aw2 += norm(t) + norm(b)
    assert aw2 == bw, (i, len(aw2), len(bw))
    # whole row through the move guard; a row that repairs text carries no country list
    row = whole(M[i], [dict(title=t, body=b) for t, b in out])
    rows.append(row)
    gone = [f"{k} {ch[k-1]['title'][:40]}" for k in sorted(fold)]
    table.append({'id': i, 'title': row['title'], 'chapters_before': len(ch), 'chapters_after': len(out),
                  'words_before': sum(len(norm(c['body'] or '')) for c in ch), 'words_after': sum(len(norm(b)) for t, b in out),
                  'titles_that_become_text': gone, 'new_parts': [t for t, b in out if re.search(r' \(part \d+\)$', t) and not any(t == c['title'] for c in ch)],
                  'longest_chapter_chars': max(len(b) for t, b in out)})
# keep the chapter fields the pack uses (kind etc.) from the old chapter with the same title where present
with gzip.open(OUT_ROWS or f'{B}/works-{pack}.jsonl.gz', 'wt', encoding='utf-8') as f:
    for r in rows: f.write(json.dumps(r, ensure_ascii=False) + '\n')
with gzip.open(OUT_BEFORE or f'{R}/content/classics/rechapter-before/{pack}-before.jsonl.gz', 'wt', encoding='utf-8') as f:
    for r in before_rows: f.write(json.dumps(r, ensure_ascii=False) + '\n')
json.dump(table, open(f'{pack}-table.json', 'w'), ensure_ascii=False, indent=1)
for t in table: print(t['title'][:40], t['chapters_before'], '->', t['chapters_after'], '|', t['words_before'], '->', t['words_after'], '| longest', t['longest_chapter_chars'], '| parts', t['new_parts'])
