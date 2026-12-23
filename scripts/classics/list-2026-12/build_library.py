"""Build the "All classics" sheet: one row per classic, live or planned.

Why: Robert (16 Dec 2026) wants ONE source of truth for every classic.
Inputs: a checkout of content/classics (packs, tags, not-loaded.csv) and the
to-add lists in /home/user/nf. Re-run after every load and re-import the sheet.
Usage: python3 -I build_library.py <content/classics dir> <nf dir> <out.xlsx>
"""
import csv, glob, gzip, json, sys
import openpyxl

classics_dir, nf_dir, out_path = sys.argv[1], sys.argv[2], sys.argv[3]
HEADER = ['Status', 'Group', 'Language', 'Title', 'Author', 'Author died', 'Kind',
          'First published', 'Source', 'Hidden in', 'Id', 'Note']
rows = []

# Step 1: live classics. A classic is live when the tags file holds it
# (every load is followed by a tags run); metadata comes from the packs.
packs = {}
for pack in sorted(glob.glob(f'{classics_dir}/bulk-2026-11/*.jsonl.gz')):
    for line in gzip.open(pack, 'rt', encoding='utf-8'):
        work = json.loads(line)
        packs[work['id']] = work
tagged = {json.loads(l)['id'] for l in open(f'{classics_dir}/tags/classic-tags.jsonl', encoding='utf-8')}
for work_id, w in sorted(packs.items(), key=lambda kv: (kv[1].get('language') or '', kv[1].get('title') or '')):
    status = 'Live' if work_id in tagged else 'In a pack, not tagged (check)'
    hidden = ', '.join(w.get('hidden_in_countries') or [])
    rows.append([status, 'Library', w.get('language'), w.get('title'), w.get('author'), w.get('author_died'),
                 w.get('kind'), w.get('first_published'), w.get('source_title') or w.get('source_url'),
                 hidden, work_id, ''])

# Step 2: works chosen earlier but never loaded, with the reason.
for r in csv.DictReader(open(f'{classics_dir}/bulk-2026-11/not-loaded.csv', encoding='utf-8')):
    if r['id'] in packs: continue
    rows.append(['Not loaded', 'Earlier lists', r['id'].split('-')[0], r['title'], '', '', '', '', '', '', r['id'], r['why']])

# Step 3: works waiting for Robert's approval (16 Dec 2026 lists).
def add_planned(group, path, title_key='title', note=lambda r: ''):
    for r in csv.DictReader(open(path, encoding='utf-8')):
        rows.append(['To add (awaiting approval)', group, r.get('language', ''), r[title_key], r.get('author', ''),
                     r.get('author_died', ''), r.get('kind', ''), r.get('year', ''), r.get('source_url', '') or r.get('source_to_use', '') or r.get('source', '') or (('Catalogue ' + r['catalogue_ids']) if r.get('catalogue_ids') else ''),
                     '', '', note(r)])

goes = json.load(open(f'{nf_dir}/rodump/ro_goes.json', encoding='utf-8'))
for r in csv.DictReader(open(f'{nf_dir}/rodump/ro_list.csv', encoding='utf-8')):
    key = f"{r['author']}|{r['title']}"
    if key in goes: continue  # inside an anthology row below
    rows.append(['To add (awaiting approval)', 'Romanian', 'ro', r['title'], r['author'], r['author_died'], r['kind'],
                 r['year'], r['source_url'], '', '', ''])
for r in csv.DictReader(open(f'{nf_dir}/anthologies.csv', encoding='utf-8')):
    rows.append(['To add (awaiting approval)', 'Romanian anthologies', 'ro', r['anthology'], r['author'], '', 'anthology',
                 '', 'ro.wikisource.org', '', '', f"Edited by {r['edited_by']}; {r['pieces']} pieces"])
add_planned('World non-fiction', f'{nf_dir}/world_list.csv')
add_planned('Religious other works', f'{nf_dir}/rel_list.csv')
add_planned('Also to find', f'{nf_dir}/extra.csv', note=lambda r: r.get('note', ''))
for r in csv.DictReader(open(f'{nf_dir}/scripture2/scripture_v2.csv', encoding='utf-8')):
    status = 'Already listed' if r['status'] == 'Already on list' else 'To add (awaiting approval)'
    rows.append([status, 'Scripture', r['language'], r['title'], r['tradition (writer shown)'], '', 'scripture',
                 r['edition'], r['source'], '', '', '; '.join(x for x in (r['status'], r['note']) if x)])
for r in csv.DictReader(open(f'{nf_dir}/ancient/ancient_list.csv', encoding='utf-8')):
    rows.append(['To add (awaiting approval)', 'Ancient', r['language'], r['title'], r['author'], r['author_died'], '', '',
                 'Catalogue ' + r['catalogue_ids'], '', '', ('Translated by ' + r['translators']) if r['translators'] else ''])
for r in csv.DictReader(open(f'{nf_dir}/ancient/curated.csv', encoding='utf-8')):
    rows.append(['To add (awaiting approval)', 'Ancient', r['language'], r['title'], r['author'], r['author_died'], '', '',
                 r['source'], '', '', '; '.join(x for x in (('Translated by ' + r['translators']) if r['translators'] else '', r['note']) if x)])
for r in csv.DictReader(open(f'{nf_dir}/myths/myth_list.csv', encoding='utf-8')):
    rows.append(['To add (awaiting approval)', 'Myths and legends', r['language'], r['title'], r['author'], r['author_died'], '', '',
                 'Catalogue ' + r['catalogue_ids'], '', '', ('Translated by ' + r['translators']) if r['translators'] else ''])
for r in csv.DictReader(open(f'{nf_dir}/myths/curated.csv', encoding='utf-8')):
    rows.append(['To add (awaiting approval)', 'Myths and legends', r['language'], r['title'], r['author'], r['author_died'], '', '',
                 r['source'], '', '', '; '.join(x for x in (('Translated by ' + r['translators']) if r['translators'] else '', r['note']) if x)])
for r in csv.DictReader(open(f'{nf_dir}/tales/tale_list.csv', encoding='utf-8')):
    rows.append(['To add (awaiting approval)', 'Fairy tales and folklore', r['language'], r['title'], r['author'], r['author_died'], '', '',
                 'Catalogue ' + r['catalogue_ids'], '', '', '; '.join(x for x in (('Translated by ' + r['translators']) if r['translators'] else '', r.get('note') or '') if x)])
for r in csv.DictReader(open(f'{nf_dir}/tales/curated.csv', encoding='utf-8')):
    status = 'Already listed' if r['note'].startswith('LIVE') else 'To add (awaiting approval)'
    rows.append([status, 'Fairy tales and folklore', r['language'], r['title'], r['author'], r['author_died'], '', '',
                 r['source'], '', '', '; '.join(x for x in (('Translated by ' + r['translators']) if r['translators'] else '', r['note']) if x)])
# Neil Gaiman's sources (Robert, 16 Dec 2026): only the new ones become rows; live and listed ones are already counted.
for r in csv.DictReader(open(f'{nf_dir}/gaiman/gaiman.csv', encoding='utf-8')):
    if not r['status'].startswith('To add'): continue
    rows.append(['To add (awaiting approval)', "Gaiman's sources", r['language'], r['title'], r['author'], r['author_died'], '', '',
                 r['source'], '', '', f"Behind {r['gaiman_book']}; {r['note']}"])
# Works found only on Gallica, DBNL or Cervantes Virtual (Robert chose to copy them, 16 Dec 2026).
for lang, title, author, died, published, fame, where, gnote in openpyxl.load_workbook(f'{nf_dir}/library/gallica_only.xlsx', read_only=True).active.iter_rows(min_row=2, values_only=True):
    rows.append(['To add (awaiting approval)', 'Only on Gallica DBNL Cervantes', lang, title, author, died, '', published or '',
                 where, '', '', gnote or ''])
# Russian classics (Robert, 16 Dec 2026): catalogue translations plus missing originals.
for r in csv.DictReader(open(f'{nf_dir}/russian/catalogue.csv', encoding='utf-8')):
    rows.append(['To add (awaiting approval)', 'Russian classics', r['language'], r['title'], r['author'], r['author_died'], '', '',
                 'Catalogue ' + r['catalogue_ids'], '', '', ('Translated by ' + r['translators']) if r['translators'] else ''])
for r in csv.DictReader(open(f'{nf_dir}/russian/curated.csv', encoding='utf-8')):
    rows.append(['To add (awaiting approval)', 'Russian classics', r['language'], r['title'], r['author'], r['author_died'], '', '',
                 r['source'], '', '', r['note']])
# Science (Robert, 16 Dec 2026): Newton, Darwin, Nobel and the like.
for r in csv.DictReader(open(f'{nf_dir}/science/catalogue.csv', encoding='utf-8')):
    rows.append(['To add (awaiting approval)', 'Science', r['language'], r['title'], r['author'], r['author_died'], '', '',
                 'Catalogue ' + r['catalogue_ids'], '', '', ('Translated by ' + r['translators']) if r['translators'] else ''])
# Women writers and pen names (Robert, 16 Dec 2026): Eliot, Brontës, Sand, Gaskell, Alcott, Vernon Lee, Egerton.
for f, src_key in ((f'{nf_dir}/pennames/catalogue.csv', 'catalogue_ids'), (f'{nf_dir}/pennames/curated.csv', 'source')):
    for r in csv.DictReader(open(f, encoding='utf-8')):
        src = ('Catalogue ' + r[src_key]) if src_key == 'catalogue_ids' else r[src_key]
        note = '; '.join(x for x in (r.get('note', ''), ('Translated by ' + r['translators']) if r.get('translators') else '') if x)
        rows.append(['To add (awaiting approval)', 'Women writers and pen names', r['language'], r['title'], r['author'], r['author_died'], '', '', src, '', '', note])
# Curated groups with a hidden_in column: science originals, African American women writers.
for f, group in ((f'{nf_dir}/science/curated.csv', 'Science'), (f'{nf_dir}/aaww/list.csv', 'African American women writers')):
    for r in csv.DictReader(open(f, encoding='utf-8')):
        status = 'Not loaded (protected)' if r['note'].startswith('NOT FREE') else ('To find' if r['note'].startswith('To find') else 'To add (awaiting approval)')
        rows.append([status, group, r['language'], r['title'], r['author'], r['author_died'], '', '', r['source'], r['hidden_in'], '', r['note']])
# More for the new shelves (Robert, 16 Dec 2026, 18:37 UTC): other-language editions on Wikisource,
# Russian originals on ru Wikisource (single poems grouped into anthologies) and more catalogue works.
for r in csv.DictReader(open(f'{nf_dir}/trans/translations_new.csv', encoding='utf-8')):
    rows.append(['To add (awaiting approval)', r['group'], r['language'], r['title'], r['author'], '', '', '', r['url'], '', '', r['note']])
for r in csv.DictReader(open(f'{nf_dir}/more/ru_works.csv', encoding='utf-8')):
    rows.append(['To add (awaiting approval)', 'Russian classics', 'ru', r['title'], r['author'], r['author_died'], '', '', r['source'], '', '', r['note']])
for r in csv.DictReader(open(f'{nf_dir}/more/catalogue.csv', encoding='utf-8')):
    note = '; '.join(x for x in (r['note'], ('Translated by ' + r['translators']) if r['translators'] else '') if x)
    rows.append(['To add (awaiting approval)', r['group'], r['language'], r['title'], r['author'], r['author_died'], '', '', 'Catalogue ' + r['catalogue_ids'], r['hidden_in'], '', note])
# Science fiction (Robert, 16 Dec 2026, 18:42 UTC): all of Jules Verne and the catalogue's
# Science Fiction shelf. Authors who died after 1955 are US-only (copyright not renewed).
for r in csv.DictReader(open(f'{nf_dir}/scifi/catalogue.csv', encoding='utf-8')):
    status = 'To add (US only)' if r['us_only'] else 'To add (awaiting approval)'
    rows.append([status, 'Science fiction', r['language'], r['title'], r['author'], r['author_died'], '', '', 'Catalogue ' + r['catalogue_ids'], r['hidden_in'], '', r['note']])
for r in csv.DictReader(open(f'{nf_dir}/scifi/verne_ws.csv', encoding='utf-8')):
    status = 'To add (US only)' if 'outside the US' in r['hidden_in'] else 'To add (awaiting approval)'
    rows.append([status, 'Science fiction', r['language'], r['title'], r['author'], r['author_died'], '', '', r['source'], r['hidden_in'], '', r['note']])
# Anthems and hymns registry (Robert, 16 Dec 2026): every anthem worldwide and every hymn
# with a Wikisource text, built by hymns/build.py from Wikidata.
for path in (f'{nf_dir}/hymns/registry.csv', f'{nf_dir}/carols/carols.csv', f'{nf_dir}/regions/regions.csv'):
  for r in csv.DictReader(open(path, encoding='utf-8')):
    rows.append([r['status'], r['group'], r['language'], r['title'], r['author'], r['author_died'], r['kind'],
                   r['first_published'], r['source'], r['hidden_in'], '', r['note']])
# Copyright check (16 Dec 2026): an author who died 1946-1955 is free in life+70 countries but still
# protected in Spain (life+80 for deaths before 1987), Mexico (life+100), Colombia (life+80),
# Cote d'Ivoire (life+99), Guatemala and Honduras (life+75). Fill Hidden in where it is empty.
LONG_TERMS = 'Spain, Mexico, Colombia, Cote d\'Ivoire, Guatemala, Honduras (longer terms)'
for row in rows:
    try:
        died = int(float(row[5]))
    except (TypeError, ValueError):
        continue
    if row[0].startswith('To add') and 1946 <= died <= 1955 and not row[9]:
        row[9] = LONG_TERMS
interwar = f'{nf_dir}/library/interwar.csv'
try:
    for r in csv.DictReader(open(interwar, encoding='utf-8')):
        rows.append(['To find', 'Romanian interwar', 'ro', r['title'], r['author'], r['author_died'], r['kind'], r['year'], '', '', '', r['note']])
except FileNotFoundError:
    pass

# Step 3b: resolve every To find row (tofind/resolve.py, Robert 16 Dec 2026, 19:01 UTC).
import importlib.util
spec = importlib.util.spec_from_file_location('resolve', f'{nf_dir}/tofind/resolve.py')
resolve_module = importlib.util.module_from_spec(spec); spec.loader.exec_module(resolve_module)
rows, removed_rows = resolve_module.resolve(rows, nf_dir)
print('removed', len(removed_rows))

# Step 4: write the workbook, one sheet, with a filter row.
book = openpyxl.Workbook()
sheet = book.active
sheet.title = 'All classics'
sheet.append(HEADER)
for row in rows:
    sheet.append(['' if v is None else v for v in row])
sheet.auto_filter.ref = sheet.dimensions
sheet.freeze_panes = 'A2'
book.save(out_path)
from collections import Counter
print(len(rows), Counter(r[0] for r in rows))
