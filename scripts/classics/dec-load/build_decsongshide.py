"""decsongshide (coordinator, 31 Dec 2026 22:00 UTC, on status/songs-without-death-year.tsv): Brazilian songs that are
not a national, state or city hymn. "Unclear means hidden everywhere until it is clear": hide rows only, no text
changes, nothing deleted. Two author labels corrected as the source page writes them. Loads after decjanuaryopen
(1 Jan 2027), so the countries are counted as of that day.
- Writer's death known: hidden where the term still runs; the US and its territories hidden with no date, since
  no first printing before 1931 is proven.
- Writer's death unknown: hidden in every country, no date.
São Paulo law 14.472 of 10 July 2007, arts. 12 to 14 (checked on saopaulo.sp.leg.br/iah/fulltext/leis/L14472.pdf):
it names when the Moóca, Zona Leste and Interlagos songs are played; the coordinator holds that this does not make
their words an official text."""
import gzip, json, os, sys, datetime
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/classics-bulk-dec/scripts/classics/dec-load'))
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/dec-raw/repairs'))
import firstlist_countries as fc
from latest import latest
P = os.path.expanduser('~/Ghemotoc/classics-bulk-dec/content/classics/bulk-2026-11')
DAY = datetime.date(2027, 1, 1)
ALL = sorted(fc.ALL_COUNTRIES); US = sorted(fc.US_AND_TERRITORIES)
# id: (writer's death year or None, why)
HIDE = {
    'pt-dec-cancao-da-escola-de-sargentos-das-armas': (1981, 'José Venturelli Sobrinho died 1981; army school song, no law'),
    'pt-dec-cidade-maravilhosa': (1974, 'André Filho died 1974; city hymn of Rio by law, words not yet seen in the law'),
    'pt-dec-hino-a-caxias': (1956, 'Francisco de Aquino Correia died 1956; no law'),
    'pt-dec-hino-da-mooca': (None, 'writer\'s death unknown; São Paulo law 14.472/2007 art. 12 says only when it is played'),
    'pt-dec-hino-da-zona-leste': (None, 'writer\'s death unknown; São Paulo law 14.472/2007 art. 13'),
    'pt-dec-hino-da-formula-1': (None, 'writer\'s death unknown; São Paulo law 14.472/2007 art. 14 (there "Hino de Interlagos")'),
    'pt-dec-hino-da-artilharia-brasileira': (None, 'writer\'s death unknown; army song, no law'),
    'pt-dec-hino-da-policia-militar-do-estado-do-maranhao': (None, 'writer\'s death unknown; police song, no law found'),
    'pt-dec-hino-do-iii-centenario-do-municipio-de-sao-roque': (None, 'writer\'s death unknown; anniversary hymn, no law found'),
    'pt-dec-hino-do-centenario-de-ascurra': (None, 'writer\'s death unknown; anniversary hymn, no law found'),
    'pt-dec-hino-do-sesquicentenario-do-municipio-de-mar-de-espanha': (None, 'writer\'s death unknown; anniversary hymn, no law found'),
    'pt-dec-hino-a-bandeira-do-municipio-de-rafard': (None, 'writer\'s death unknown; no town law adopting it found'),
    'pt-dec-hino-a-bandeira-do-municipio-de-unai': (None, 'writer\'s death unknown; no town law adopting it found'),
}
LABEL = {'pt-dec-hino-da-formula-1': 'Adolphino Rosário Cruz', 'pt-dec-cancao-de-amor-a-palmas': 'Neuzinha Bahia'}
L = latest(list(HIDE) + list(LABEL))
rows = []
for i, new in LABEL.items():
    b = L[i]
    rows.append(dict(id=i, title=b['title'], author=new, was_author=b['author'], language='pt', source_url=b['source_url'], labels_only=True, chapters=[]))
for i, (died, why) in HIDE.items():
    b = L[i]; before = set(b.get('hidden_in_countries') or [])
    if died:
        hidden, free = fc.countries([died], 1926, False, DAY)
        hidden = sorted(set(hidden) | set(US) | before)
        free = (free + '; ' if free else '') + 'no date (first printing before 1931 not proven): ' + ' '.join(US)
    else:
        hidden = sorted(set(ALL) | before); free = 'no date: ' + why
    r = dict(id=i, title=b['title'], author=LABEL.get(i, b['author']), language='pt', source_url=b['source_url'],
             details_only=True, flags_only=True, chapters=[], hidden_in_countries=hidden, free_from=free + ' (coordinator, 31 Dec 2026)')
    if died: r['author_died'] = died
    if i in LABEL: r['was_author'] = b['author']
    rows.append(r)
with gzip.open(P + '/works-decsongshide.jsonl.gz', 'wt', encoding='utf-8') as f:
    for r in rows: f.write(json.dumps(r, ensure_ascii=False) + '\n')
for r in rows:
    print(r['id'], '|', r['author'], '|', 'label' if r.get('labels_only') else f"hidden {len(r['hidden_in_countries'])} of {len(ALL)}", '|', (r.get('free_from') or '')[:150])
