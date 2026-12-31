"""Index of where each classic id has a file: pack rows (id -> packs, bytes of the row) and laptop files under dec-raw
whose name is the id. Output: ids.json. Reads only; changes nothing."""
import gzip, json, os, glob, re, collections
R = os.path.expanduser('~/Ghemotoc'); out = collections.defaultdict(lambda: {'packs': [], 'files': []})
for p in sorted(glob.glob(R + '/classics-bulk-dec/content/classics/bulk-2026-11/works-*.jsonl.gz')):
    name = os.path.basename(p)[6:-9]
    with gzip.open(p, 'rt', encoding='utf-8') as f:
        for line in f:
            m = re.match(r'\{"id": "([^"]+)"', line)
            if m: out[m.group(1)]['packs'].append([name, len(line.encode())])
for root, dirs, files in os.walk(R + '/dec-raw'):
    for fn in files:
        stem = re.sub(r'\.(json|txt|html|jsonl|gz|md)$', '', fn); stem = re.sub(r'\.(json|txt)$', '', stem)
        if '-' in stem and len(stem) > 6:
            p = os.path.join(root, fn)
            try: out[stem]['files'].append([os.path.relpath(p, R), os.path.getsize(p)])
            except OSError: pass
json.dump(out, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'ids.json'), 'w'))
print(len(out), 'ids indexed')
