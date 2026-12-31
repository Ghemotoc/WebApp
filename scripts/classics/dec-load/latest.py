"""latest(ids): the newest value of every field of each work over the loaded packs, in load order (no chapters)."""
import gzip, json, os
P = os.path.expanduser('~/Ghemotoc/classics-bulk-dec/content/classics/bulk-2026-11'); D = os.path.expanduser('~/Ghemotoc/dec-raw/logs')
def latest(ids):
    ids = set(ids); out = {}
    for line in open(f'{D}/loaded-packs.txt'):
        for p in line.split():
            f = f'{P}/works-{p}.jsonl.gz'
            if not os.path.exists(f): continue
            for x in gzip.open(f, 'rt', encoding='utf-8'):
                if not any(i in x[:500] for i in ids): continue
                r = json.loads(x)
                if r.get('id') not in ids: continue
                d = out.setdefault(r['id'], {'_packs': []}); d['_packs'].append(p)
                d.update({k: v for k, v in r.items() if k not in ('chapters', 'details_only', 'flags_only', 'labels_only') and v is not None})
    return out
