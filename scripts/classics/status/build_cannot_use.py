"""scripts/classics/status/cannot-use.tsv (the coordinator, 31 Dec 2026 17:04 UTC, for Robert's ask of 17:04:28 UTC):
one row per book we cannot use now, with where our file is, the reason and a proposal. Deletes nothing."""
import csv, json, os, re, gzip
R = os.path.expanduser('~/Ghemotoc'); B = R + '/classics-bulk-dec'
idx = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'ids.json')))
st = list(csv.DictReader(open(B + '/scripts/classics/status/classics-status.csv', encoding='utf-8')))
def where(i):
    e = idx.get(i) or {'packs': [], 'files': []}
    parts = [f"pack {p} ({s // 1024 or 1} KB)" for p, s in e['packs']]
    files = [f for f in e['files'] if not re.search(r'/(backup|before-)', f[0])] or e['files']
    if files:
        tot = sum(s for _, s in files)
        parts.append(f"laptop: {files[0][0]}" + (f" and {len(files) - 1} more" if len(files) > 1 else '') + f" ({tot // 1024 or 1} KB)")
    return '; '.join(parts) or 'no file kept'
def propose(r):
    s, n = r['status'], r['note']
    if s.startswith('Hidden everywhere'): return 'ask Robert', 'Hidden in every country for copyright; the page shows only its details, and no opening date is known.'
    if s.startswith('Withdrawn'): return 'delete', 'Taken off the site by a repair pack; a better page or edition replaced it.'
    if s.startswith('Deleted'): return 'delete', 'The page was deleted (' + n[:120] + ').'
    if s.startswith('Not on the site'): return 'keep', 'Still protected in some countries; opens on a known date (' + n[n.find('author died'):][:60] + ').'
    if s.startswith('Live, to be removed'): return 'keep', 'A double page; it waits for its own go to be removed.'
    # The coordinator's sort of the ask rows (31 Dec 2026 17:21 UTC)
    if re.search(r'death year not proven|not checked one by one|year of death not known|death year not known|author not certain|translator and their year of death are not known', n):
        return 'keep', 'Waits for a fact (a death year or the author): ' + n[:150]
    if re.search(r'first printed 1959', n): return 'keep', 'Can load hidden in the US and its territories (first printed 1959, after 1930), open elsewhere: ' + n[:100]
    if re.search(r'no Romanian diacritics', n): return 'keep', 'Already live under another page (Mihai Eminescu: Poezii, with diacritics): ' + n[:100]
    if re.search(r'\blive as |live under |, live \(', n): return 'keep', 'Already live under another page: ' + n[:150]
    if re.search(r'loader keeps one author', n): return 'keep', 'Waits until a book can carry more than one author: ' + n[:120]
    if re.search(r'overlap: all 8 tales already held', n):
        return 'delete', 'All 8 tales are already live in other books (6 in the Quiroga selection, 2 as single works), so the book that stays holds all of it.'
    if re.search(r'overlap:', n) and re.search(r'not in the held book|lacks|adds the verse', n):
        return 'keep', 'Overlap, but under 97%: this edition has tales the book we keep lacks: ' + n[:120]
    if re.search(r'overlap:', n): return 'keep', 'Overlap with a book we hold; delete only if 97% of its text is in the book that stays (to measure): ' + n[:120]
    if re.search(r'not Bunyan|not by Chaucer|an essay by|not Goncharov|not Camões|Wrong book|dramatization is by|out for good|stays out \(safety', n):
        return 'delete', 'Not the work we wanted or cannot be used at all: ' + n[:160]
    if re.search(r'out of order|is missing|missing its|lost its|Only the first volume|only volume|tomo I only|stops after|only the editor|first series \(1871\) and the third|mid-sentence|never proofrea|Incomplete|incomplete|no proofread scan|source not proofread|critical study|out out of order|list of editions|disambiguation|no text on the|gave no text|Thalia fragments|picture book|are missing|dialects|series preface signed|clean choice is Skeat|page not found', n):
        return 'keep', 'Broken or partial: one search for a proofread full text in our allowed sources is to come (found: load later; not found: delete): ' + n[:130]
    if re.search(r'word check|held for Laura|held: |waits|set aside to read|translator not named|already live as|the same text as|single volume', n):
        return 'keep', 'Waits for a fix, a check or an answer: ' + n[:160]
    if re.search(r'No author death year|no proven first publication', n): return 'keep', 'Waits for a fact: it cannot be loaded until a death year or first printing is proven: ' + n[:140]
    if re.search(r'Project Gutenberg was down|did not render|not fetched yet|Not on Romanian Wikisource', n):
        return 'keep', 'Waits for another fetch: no usable text came out yet, but the source may give it on another try: ' + n[:140]
    if re.search(r'Only \d+ characters|Contents page|Scan index only|Too short|Two editions mixed|Held back: only|no-scan|unproofread|unfinished|too little|no piece left|an anthology of|a magazine|Wikisource index|read-through|scholarly edition', n):
        return 'delete', 'The text came out broken, cut or unproofread and there is no better free text in our sources: ' + n[:150]
    return 'ask Robert', n[:180]
BS = {l.split('\t')[0]: l.rstrip('\n').split('\t')[1:] for l in open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'cannot-use-broken-search.tsv' if os.path.exists(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'cannot-use-broken-search.tsv')) else 'broken-search.tsv'), encoding='utf-8')}
rows = []
for r in st:
    if not re.match(r'(Not loaded|Deleted|Hidden everywhere|Withdrawn|Not on the site|Live, to be removed)', r['status']): continue
    p, why = propose(r)
    k = r['classic_id'] or r['title']
    if why.startswith('Broken or partial') and k in BS:
        res, where_ = BS[k]
        if res == 'found': why = 'Broken or partial here; a proofread full text was found, so it loads later with the missing books: ' + where_
        elif res == 'not found': p, why = 'delete', 'Broken or partial, and one search found no proofread full text: ' + where_ + '. (' + r['note'][:100] + ')'
        else: why = 'Broken or partial; ' + where_
    rows.append([r['classic_id'], r['title'], r['author'], r['language'], r['site_address'], r['status'], where(r['classic_id']) if r['classic_id'] else 'no file kept', why, p])
# books in packs that never loaded and wait on purpose
for pack, why in (('dechmcheck', 'Held pack: waits for its own check before loading.'), ('histdocheld', 'Held pack: the English Mein Kampf waits for its own decision.'),
                  ('decmakrygiannis', 'Repair pack waiting to load.'), ('deccarolfix', 'Repair pack waiting to load.')):
    for l in gzip.open(f'{B}/content/classics/bulk-2026-11/works-{pack}.jsonl.gz', 'rt', encoding='utf-8'):
        w = json.loads(l); i = w.get('id') or w.get('classic_id') or w.get('from_id') or ''
        if any(x[0] == i for x in rows): continue
        rows.append([i, w.get('title', ''), w.get('author', ''), w.get('language', ''), w.get('address', ''), 'In a pack that has not loaded', where(i) if i else f'pack {pack}', why, 'keep'])
with open(B + '/scripts/classics/status/cannot-use.tsv', 'w', encoding='utf-8', newline='') as f:
    wr = csv.writer(f, delimiter='\t', lineterminator='\n')
    wr.writerow(['id', 'title', 'author', 'language', 'address', 'status', 'our file (pack or laptop) and size', 'reason', 'proposal'])
    wr.writerows(rows)
import collections
print(len(rows), collections.Counter(r[8] for r in rows), collections.Counter(r[6] == 'no file kept' for r in rows))
