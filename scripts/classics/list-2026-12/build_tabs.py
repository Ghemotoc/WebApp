"""Build every list tab of the classics Sheet with the same 12 columns and look.

Why: Robert (16 Dec 2026) asked for every tab to share one column set and format.
Columns are those of "All classics"; each tab is that sheet's rows for one group,
except Romanian (all works, anthology pieces included, with their anthology),
Gaiman's sources (live and already-listed works too) and the Gallica-only list.
Usage: python3 -I build_tabs.py <all_classics.xlsx> <nf dir> <out.xlsx>
"""
import csv, json, sys
import openpyxl
from openpyxl.styles import Font, PatternFill, Alignment
from openpyxl.utils import get_column_letter

all_path, nf_dir, out_path = sys.argv[1:4]
HEADER = ['Status', 'Group', 'Language', 'Title', 'Author', 'Author died', 'Kind',
          'First published', 'Source', 'Hidden in', 'Id', 'Note']
WIDTHS = [26, 24, 10, 48, 30, 12, 14, 14, 36, 18, 30, 60]

# Step 1: read All classics once; group rows by the Group column.
source = openpyxl.load_workbook(all_path, read_only=True).active
all_rows = [list(r) for r in source.iter_rows(min_row=2, values_only=True)]
def by_group(*groups):
    return [r for r in all_rows if r[1] in groups]

tabs = {'All classics': all_rows}

# Step 2: Romanian keeps every work; a piece inside an anthology says which one.
goes = json.load(open(f'{nf_dir}/rodump/ro_goes.json', encoding='utf-8'))
romanian = []
for r in csv.DictReader(open(f'{nf_dir}/rodump/ro_list.csv', encoding='utf-8')):
    anthology = goes.get(f"{r['author']}|{r['title']}")
    note = f'Inside the anthology "{anthology}"' if anthology else 'Own book'
    romanian.append(['To add (awaiting approval)', 'Romanian', 'ro', r['title'], r['author'], r['author_died'],
                     r['kind'], r['year'], r['source_url'], '', '', note])
tabs['Romanian'] = romanian
tabs['Romanian anthologies'] = by_group('Romanian anthologies')
tabs['World non-fiction'] = by_group('World non-fiction')
tabs['Also to find'] = by_group('Also to find', 'Romanian interwar')
tabs['Religious other works'] = by_group('Religious other works')
tabs['Scripture (every language)'] = by_group('Scripture')
tabs['Ancient'] = by_group('Ancient')
tabs['Myths and legends'] = by_group('Myths and legends')
tabs['Fairy tales and folklore'] = by_group('Fairy tales and folklore')
tabs['Russian classics'] = by_group('Russian classics')
tabs['Science'] = by_group('Science')
tabs['Science fiction'] = by_group('Science fiction')
tabs['Women writers and pen names'] = by_group('Women writers and pen names')
tabs['African American women writers'] = by_group('African American women writers')
tabs['Anthems'] = by_group('Anthems')
tabs['Hymns'] = by_group('Hymns')
tabs['Christmas carols'] = by_group('Christmas carols')
for shelf in ('Latin America', 'Caribbean', 'Sub-Saharan Africa', 'Arabic and Persian', 'Asia'):
    tabs[shelf] = by_group(shelf)

# Step 3: Gaiman's sources list every source, live and already listed too.
gaiman = []
for r in csv.DictReader(open(f'{nf_dir}/gaiman/gaiman.csv', encoding='utf-8')):
    status = 'To add (awaiting approval)' if r['status'].startswith('To add') else r['status']
    gaiman.append([status, "Gaiman's sources", r['language'], r['title'], r['author'], r['author_died'], '', '',
                   r['source'], '', '', f"Behind {r['gaiman_book']}" + (f"; {r['note']}" if r['note'] else '')])
tabs["Gaiman's sources"] = gaiman

# Step 4: works found only on Gallica, DBNL or Cervantes (Robert chose to copy them, 16 Dec).
gallica_book = openpyxl.load_workbook(f'{nf_dir}/library/gallica_only.xlsx', read_only=True).active
gallica = []
for lang, title, author, died, published, fame, where, note in gallica_book.iter_rows(min_row=2, values_only=True):
    fame_note = f'Wikipedia in {fame} languages'
    gallica.append(['To add (awaiting approval)', 'Only on Gallica DBNL Cervantes', lang, title, author, died, '',
                    published or '', where, '', '', '; '.join(x for x in (note, fame_note) if x)])
tabs['Only on Gallica DBNL Cervantes'] = gallica

# Step 5: write every tab with one look: bold white header on plum, frozen, filtered, same widths.
book = openpyxl.Workbook()
book.remove(book.active)
header_font = Font(bold=True, color='FFFFFF')
header_fill = PatternFill('solid', fgColor='7F319A')
for name, rows in tabs.items():
    sheet = book.create_sheet(name)
    sheet.append(HEADER)
    for row in rows:
        sheet.append(['' if v is None else v for v in row])
    for index, width in enumerate(WIDTHS, start=1):
        sheet.column_dimensions[get_column_letter(index)].width = width
        cell = sheet.cell(row=1, column=index)
        cell.font, cell.fill = header_font, header_fill
        cell.alignment = Alignment(vertical='center')
    sheet.freeze_panes = 'A2'
    sheet.auto_filter.ref = sheet.dimensions
    print(name, len(rows))
book.save(out_path)
