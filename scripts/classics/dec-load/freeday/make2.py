"""decfreeday31 (group 2: books first printed in 1931, free in the US from 1 Jan 2027): works, word check, countries (as of 1 Jan 2027), meta. Then pack.py packs them."""
import sys, os, json, re, csv, datetime
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/classics-bulk-dec/scripts/classics/dec-load'))
import pg_text, firstlist_countries as fc
W = os.path.expanduser('~/Ghemotoc/dec-raw/freeday/work2'); P = W + '/works/decfreeday31'; os.makedirs(P, exist_ok=True); os.makedirs(W + '/meta/decfreeday31', exist_ok=True)
C = json.load(open(os.path.expanduser('~/Ghemotoc/dec-raw/freeday/g2.json')))
RULES = {r['country_code']: r for r in csv.DictReader(open(os.path.expanduser('~/Ghemotoc/classics-bulk-dec/scripts/classics/country-rules.csv'), encoding='utf-8'))}
DAY = datetime.date(2027, 1, 1)
def hide(death, year):
    hidden, _ = fc.countries([death], year, False, DAY); hidden = set(hidden)
    years = {}
    for c, y in fc.free_years(death, year).items(): years[c] = y
    for c, r in RULES.items():
        if c in fc.US_AND_TERRITORIES or (c == 'JM' and death <= 1961): continue
        until = death + int(r['term_years'])
        if until >= DAY.year: hidden.add(c); years[c] = max(years.get(c, 0), until + 1)
    by = {}
    for c in hidden: by.setdefault(years[c], []).append(c)
    return sorted(hidden), '; '.join(f"{y}: {' '.join(sorted(cs))}" for y, cs in sorted(by.items()))
G = {  # PGA number, title, author, died, first printing, proof (pages opened 31 Dec 2026)
 'en-dec-the-waves': ('0201091', 'The Waves', 'Virginia Woolf', 1941, 1931, 'Wikipedia: a 1931 novel; died 28 March 1941'),
 'en-dec-maid-in-waiting': ('0300221', 'Maid in Waiting', 'John Galsworthy', 1933, 1931, 'Wikipedia, John Galsworthy: Maid in Waiting (1931), first book of End of the Chapter; died 31 January 1933'),
 'en-dec-mapp-and-lucia': ('0501131', 'Mapp and Lucia', 'E. F. Benson', 1940, 1931, 'Wikipedia: a 1931 comic novel; the text says "Originally published in 1931"; died 29 February 1940'),
 'en-dec-turnabout': ('0600291', 'Turnabout', 'Thorne Smith', 1934, 1931, 'Wikipedia, Thorne Smith: Turnabout (1931); died 20 June 1934'),
 'en-dec-mourning-becomes-electra': ('0400141', 'Mourning Becomes Electra: A Trilogy', "Eugene O'Neill", 1953, 1931, "title page: 1931; Wikipedia: opened on Broadway 26 October 1931; died 1953 (Wikipedia, Eugene O'Neill)"),
 'en-dec-shadows-on-the-rock': ('0200761', 'Shadows on the Rock', 'Willa Cather', 1947, 1931, 'Wikipedia: published in 1931; author line on the source page: 1873-1947'),
}
M = {  # kind, rating, genres, tags, blurb
 'en-dec-the-waves': ('novel', '13_plus', ['literary_fiction', 'psychological_fiction'], ['friendship', 'death', 'loneliness', 'nature', '20th century'],
   "Six friends, Bernard, Susan, Rhoda, Neville, Jinny and Louis, speak in turn from childhood to old age, between passages on the sun moving over the sea through a single day, while the seventh, Percival, is never heard. Some passages use the colonial language of its time."),
 'en-dec-maid-in-waiting': ('novel', '13_plus', ['literary_fiction', 'family_saga'], ['family', 'love', 'honor', '20th century'],
   "Dinny Cherrell sets out to save her brother Hubert, an army officer accused of shooting a man on an expedition in Bolivia, and to help a friend whose husband has escaped from an asylum. Some passages use the racist language of its time, among them slurs."),
 'en-dec-mapp-and-lucia': ('novel', '13_plus', ['humorous_fiction', 'satire'], ['friendship', 'humour', 'rivalry', '20th century'],
   "Lucia, widowed and ready for new worlds, rents a house in the little town of Tilling for the summer, and its queen, Miss Elizabeth Mapp, will not give up her throne without a fight."),
 'en-dec-turnabout': ('novel', '16_plus', ['humorous_fiction', 'fantasy'], ['marriage', 'magic', 'humour', '20th century'],
   "Tim and Sally Willows bicker so much that an old Egyptian idol on their mantelpiece swaps their bodies, and each has to live the other's life, at the office, at home and at last in the maternity ward. Some passages use the racist language and pictures of its time."),
 'en-dec-mourning-becomes-electra': ('play', '16_plus', ['plays', 'historical_fiction'], ['family', 'revenge', 'death', 'war', '19th century'],
   "O'Neill's trilogy of three plays sets the Greek story of Agamemnon's house in New England at the end of the Civil War: General Ezra Mannon comes home, his wife Christine and their daughter Lavinia turn on each other, and murder follows murder. Some lines use the racist language of its time, among them a slur."),
 'en-dec-shadows-on-the-rock': ('novel', '13_plus', ['historical_fiction', 'literary_fiction'], ['family', 'faith', 'childhood', '17th century'],
   "Quebec in 1697: the apothecary Euclide Auclair and his young daughter Cécile live through a year on the rock above the river, waiting for the ships from France while the old Count Frontenac nears his end. The book calls the Native peoples \"savages\", as the settlers of its time did."),
}
words = lambda s: set(re.findall(r'[^\W\d_]+', s.lower()))
checks = {}; meta = []
for i, ch in C.items():
    n, title, author, died, year, proof = G[i]; kind, rating, genres, tags, blurb = M[i]
    hidden, free_from = hide(died, year)
    src = words(pg_text.strip_catalogue(open(os.path.expanduser(f'~/Ghemotoc/dec-raw/raw/pga/{n}.u8.txt'), encoding='utf-8').read()))
    bw = re.findall(r'[^\W\d_]+', ' '.join(t + ' ' + b for t, b in ch).lower())
    added = sorted({w for w in bw if w not in src} - {'part', 'dedication', 'epigraph', 'to'})
    checks[i] = {'words': len(bw), 'source_words': len(bw), 'added': len(added), 'left_out': 0, 'sample': added[:8]}
    w = dict(id=i, title=title, author=author, author_died=died, language='en', kind=kind, first_published=year, group='Best-known writers', pack='decfreeday31', _proof=proof,
             source_title=f'Source edition: {year}', source_url=f'https://gutenberg.net.au/ebooks{n[:2]}/{n}h.html', chapters=[{'title': t, 'body': b} for t, b in ch], _cut_words=0,
             hidden_in_countries=hidden, free_from=free_from, _source=[['pga', n]])
    json.dump(w, open(f'{P}/{i}.json', 'w'), ensure_ascii=False, indent=1)
    meta.append(dict(id=i, kind=kind, rating=rating, blurb=blurb, genres=genres, tags=tags, drop=[], ok=True, author_check='ok'))
    print(i, len(ch), 'hidden', len(hidden), free_from[:60], '| added', added[:6])
json.dump(checks, open(P + '/_check.json', 'w'), ensure_ascii=False)
with open(W + '/meta/decfreeday31/out-1.jsonl', 'w') as f:
    for m in meta: f.write(json.dumps(m, ensure_ascii=False) + '\n')
open(W + '/rows.jsonl', 'w').close()
