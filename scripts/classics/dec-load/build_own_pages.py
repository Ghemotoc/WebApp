"""build_own_pages.py: writes works-decownpage.jsonl.gz, the "own page by address" pack (OWN-PAGE,
23 Dec 2026), from content/classics/plan-2026-12/merged-pages-plan.tsv.

Before LABELS-1, 62 books were written onto the page of another book with the same title. This
pack gives each lost book that is complete and not a second printing of the same text a page of
its own ("own_page": the live page's address and the source it holds, checked by the loader), and
corrects the live page's title where its source names it apart (a labels_only row; the address
stays). Rows left out go to ~/Ghemotoc/dec-raw/held/taken-out-2026-12-23.jsonl with the reason.
Who runs it: a person, from the repository root: python3 scripts/classics/dec-load/build_own_pages.py
"""
import csv, gzip, glob, json, os, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
PACKS = os.path.join(ROOT, 'content/classics/bulk-2026-11')
PLAN = os.path.join(ROOT, 'content/classics/plan-2026-12/merged-pages-plan.tsv')
HELD = os.path.expanduser('~/Ghemotoc/dec-raw/held/taken-out-2026-12-23.jsonl')
OUT = os.path.join(PACKS, 'works-decownpage.jsonl.gz')


def rows_by_id(ids):
    found = {}
    for path in sorted(glob.glob(os.path.join(PACKS, 'works-*.jsonl.gz'))):
        pack = os.path.basename(path)[6:-9]
        if pack.startswith('decrepair') or pack in ('decowntext', 'decownpage'):
            continue
        with gzip.open(path, 'rt', encoding='utf-8') as f:
            for line in f:
                w = json.loads(line)
                if w.get('id') in ids and w.get('chapters') and w['id'] not in found:
                    found[w['id']] = (pack, w)
    return found


def main():
    plan = list(csv.DictReader(open(PLAN, encoding='utf-8'), delimiter='\t'))
    rows = rows_by_id({p['book'] for p in plan})
    by_page = {}
    for p in plan:
        by_page.setdefault(p['live page'], []).append(p)
    out, held = [], []
    for page, books in by_page.items():
        live = [b for b in books if b['action'].startswith('stays')]
        for b in books:
            action, new_title = b['action'], b['new title']
            if action.startswith(('held', 'waiting', 'nothing')):
                if action.startswith('held') and b['book'] in rows:
                    held.append({'pack': rows[b['book']][0], 'why': action, 'row': rows[b['book']][1]})
                continue
            if False:
                if b['book'] in rows:
                    held.append({'pack': rows[b['book']][0], 'why': action, 'row': rows[b['book']][1]})
                continue
            pack, w = rows[b['book']]
            if action.startswith('stays'):
                translator = b.get('translator') or ''
                if (new_title and new_title != w['title']) or translator:
                    fix = {k: w[k] for k in ('id', 'author', 'author_died', 'language', 'source_url',
                                             'translator_name', 'translator_died_year', 'translation_rights') if k in w}
                    fix.update(title=new_title or w['title'], details_only=True, labels_only=True, chapters=[])
                    if new_title and new_title != w['title']:
                        fix['was_title'] = w['title']
                    if translator:
                        name, died = translator.split('|')
                        fix.update(translator_name=name, translator_died_year=int(died), translation_rights='public_domain')
                    out.append(fix)
                continue
            if action == 'own page':
                assert b['live source'], page
                w = dict(w)
                w.pop('was_title', None)
                w['title'] = new_title or w['title']
                w['own_page'] = {'from': page, 'live_source': b['live source']}
                out.append(w)
                continue
            if action == 'full text onto live page':
                live_row = rows[live[0]['book']][1]
                w = dict(w)
                w['title'] = live_row['title']
                w['replaces_source'] = [b['live source']]
                out.append(w)
                continue
            sys.exit('unknown action: ' + action)
    with gzip.open(OUT, 'wt', encoding='utf-8') as f:
        for w in out:
            f.write(json.dumps(w, ensure_ascii=False) + '\n')
    known = set()
    if os.path.exists(HELD):
        known = {json.loads(l)['row'].get('id') for l in open(HELD, encoding='utf-8')}
    with open(HELD, 'a', encoding='utf-8') as f:
        for h in held:
            if h['row'].get('id') not in known:
                f.write(json.dumps(h, ensure_ascii=False) + '\n')
    # TWINS-1 (23 Dec 2026): the pack is refused if a row's id, source or text is live under another title.
    from twin_check import refuse_twins
    refuse_twins([os.path.basename(OUT)[6:-9]])
    pages = sum(1 for w in out if 'own_page' in w)
    labels = sum(1 for w in out if w.get('labels_only'))
    full = sum(1 for w in out if 'replaces_source' in w)
    size = sum(len(c['body'].encode()) for w in out for c in w.get('chapters') or [])
    print(f'{len(out)} rows: {pages} new pages, {labels} title fixes, {full} full texts onto live pages; '
          f'{size} bytes of text; {len(held)} held')


if __name__ == '__main__':
    main()
