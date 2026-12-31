# dectitlesnum: the printed number back in front of chapter titles that lost it (status/chapter-titles-number-missing.tsv),
# the same rule as dectitlesgap: the printed heading, then our title words. "from" is the title read signed out on the live page.
import csv, json, gzip, re, os, collections
T = os.path.expanduser('~/Ghemotoc/classics-bulk-dec/scripts/classics/status/chapter-titles-number-missing.tsv')
OUT = os.path.expanduser('~/Ghemotoc/classics-bulk-dec/content/classics/bulk-2026-11/works-dectitlesnum.jsonl.gz')
rows = collections.defaultdict(list)
for r in csv.DictReader(open(T, encoding='utf-8'), delimiter='\t'): rows[r['classic_id']].append(r)
P = {json.loads(l)['id']: json.loads(l) for l in open('probe.jsonl')}
plain = lambda s: re.sub(r'\s+', ' ', re.sub(r'[_*"“”]', '', s or '')).strip(' .').upper()
NUM = re.compile(r'^((CHAPTER|CHAP|CHAPITRE|CAPÍTULO|CAPITOLO|KAPITEL|BOOK|LIVRE|LIBRO|HOOFDSTUK|LETTER|LETTRE|PART|PARTIE|CANTO|SECTION|LECTURE|ESSAY)\.?\s+)?([IVXLCDM]+|\d+)\b[.:]?(\s*[—–-]+)?', re.I)
keep, held, n, done = [], [], 0, []
for i, rs in rows.items():
    p = P.get(i); f = p and p['found']
    if not f: held += [(i, r['chapter'], 'live page not found') for r in rs]; continue
    if f.get('likes') or f.get('comments'): held += [(i, r['chapter'], 'likes or comments') for r in rs]; continue
    live = {c[0]: c[1] for c in f['chapters']}; ch = []
    for r in rs:
        k = int(r['chapter']); lv = live.get(k); now = r['title now']
        if lv is None: held.append((i, k, 'no such chapter on the live page')); continue
        m = NUM.match(r['printed heading'].strip())
        if not m: held.append((i, k, f"printed heading '{r['printed heading']}' has no number in front")); continue
        num = m.group(0).strip()
        if re.match(re.escape(plain(num).rstrip('.:—–-')) + r'\b', plain(lv), re.I): done.append((i, k)); continue
        if re.search(r'(^|[\s(.])' + re.escape(m.group(3)) + r'(\.|\s|$)', lv): held.append((i, k, f"number {m.group(3)} already inside the live title '{lv}'")); continue
        if lv != now and plain(lv) != plain(now): held.append((i, k, f"live '{lv}' not '{now}'")); continue
        ch.append({'number': k, 'from': lv, 'to': f"{num} {lv.strip()}"})
    if ch:
        keep.append({'chapter_title_by_address': {'slug': f['addr'].split('/s/')[1], 'title': f['title'], 'language': f['lang'], 'chapters': ch,
                     'reason': 'the numbered heading line the source prints, lost in our chapter titles (title-only rows, coordinator 31 Dec 2026)'}}); n += len(ch)
with gzip.open(OUT, 'wt', encoding='utf-8') as fo:
    for r in keep: fo.write(json.dumps(r, ensure_ascii=False) + '\n')
print('books', len(keep), 'titles', n, 'already numbered live', len(done), 'held', len(held))
for h in held: print('HELD', *h)
json.dump(held, open('held.json', 'w'), ensure_ascii=False)
