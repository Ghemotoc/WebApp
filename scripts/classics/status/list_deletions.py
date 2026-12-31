"""deleted-files-2026-12-31.tsv: our own laptop files (dec-raw) of the books marked delete in cannot-use.tsv.
Skips any file whose id is live, keep, ask or in a pack still to load. Packs are never touched. Deletes nothing."""
import csv, json, os, gzip, glob
R = os.path.expanduser('~/Ghemotoc'); B = R + '/classics-bulk-dec'
idx = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'ids.json')))
cu = list(csv.DictReader(open(B + '/scripts/classics/status/cannot-use.tsv', encoding='utf-8'), delimiter='\t'))
st = {r['classic_id']: r for r in csv.DictReader(open(B + '/scripts/classics/status/classics-status.csv', encoding='utf-8'))}
loaded = set(open(R + '/dec-raw/logs/loaded-packs.txt').read().split())
pending = set()
for p in glob.glob(B + '/content/classics/bulk-2026-11/works-*.jsonl.gz'):
    if os.path.basename(p)[6:-9] in loaded or os.path.basename(p)[6:-9] in ('dupdelete', 'dectranslatordelete'): continue  # delete packs, run already
    for l in gzip.open(p, 'rt', encoding='utf-8'):
        try: pending.add(json.loads(l).get('id'))
        except Exception: pass
keep_ids = {r['id'] for r in cu if r['proposal'] != 'delete'}
out, skipped = [], []
for r in cu:
    if r['proposal'] != 'delete' or not r['id']: continue
    i = r['id']; files = (idx.get(i) or {}).get('files', [])
    if not files: continue
    why = None
    if st.get(i, {}).get('status', '').startswith('Live'): why = 'the book is live'
    elif i in keep_ids: why = 'a keep or ask row uses it'
    elif i in pending: why = 'a pack still to load holds it'
    for path, size in files:
        full = os.path.join(R, path)
        if not full.startswith(R + '/dec-raw/') or not os.path.isfile(full): why2 = 'outside dec-raw or gone'
        else: why2 = why
        (skipped if why2 else out).append([path, size, i, why2 or r['reason']])
with open(B + '/scripts/classics/status/deleted-files-2026-12-31.tsv', 'w', encoding='utf-8', newline='') as f:
    w = csv.writer(f, delimiter='\t', lineterminator='\n'); w.writerow(['path (under ~/Ghemotoc)', 'bytes', 'id', 'reason']); w.writerows(out)
with open(B + '/scripts/classics/status/deleted-files-2026-12-31-skipped.tsv', 'w', encoding='utf-8', newline='') as f:
    w = csv.writer(f, delimiter='\t', lineterminator='\n'); w.writerow(['path (under ~/Ghemotoc)', 'bytes', 'id', 'why skipped']); w.writerows(skipped)
print(len(out), 'files', sum(s for _, s, _, _ in out) // 1024 // 1024, 'MB for', len({x[2] for x in out}), 'books;', len(skipped), 'skipped')
