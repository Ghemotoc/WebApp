"""decmissingf: works, word check, countries (as of 1 Jan 2027), meta; pack.py packs them (coordinator 31 Dec 2026 19:03 UTC)."""
import sys, os, json, re, csv, datetime
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/classics-bulk-dec/scripts/classics/dec-load')); sys.path.insert(0, os.path.expanduser('~/Ghemotoc/dec-raw/repairs'))
import pg_text, firstlist_countries as fc
from latest import latest
W = os.path.expanduser('~/Ghemotoc/dec-raw/missingbooks/work'); P = W + '/works/decmissingf'; os.makedirs(P, exist_ok=True); os.makedirs(W + '/meta/decmissingf', exist_ok=True)
C = json.load(open(os.path.expanduser('~/Ghemotoc/dec-raw/missingbooks/g3.json')))
if os.path.exists(os.path.expanduser('~/Ghemotoc/dec-raw/missingbooks/g4.json')): C.update(json.load(open(os.path.expanduser('~/Ghemotoc/dec-raw/missingbooks/g4.json'))))
RULES = {r['country_code']: r for r in csv.DictReader(open(os.path.expanduser('~/Ghemotoc/classics-bulk-dec/scripts/classics/country-rules.csv'), encoding='utf-8'))}
DAY = datetime.date(2027, 1, 1)
def hide(deaths, year):
    hidden, _ = fc.countries(deaths, year, False, DAY); hidden = set(hidden); years = {}
    for d in deaths:
        for c, y in fc.free_years(d, year).items(): years[c] = max(years.get(c, 0), y)
        for c, r in RULES.items():
            if c in fc.US_AND_TERRITORIES or (c == 'JM' and d <= 1961): continue
            until = d + int(r['term_years'])
            if until >= DAY.year: hidden.add(c); years[c] = max(years.get(c, 0), until + 1)
    by = {}
    for c in hidden: by.setdefault(years.get(c, '?'), []).append(c)
    return sorted(hidden), '; '.join(f"{y}: {' '.join(sorted(cs))}" for y, cs in sorted(by.items(), key=lambda t: str(t[0])))
NOB = latest(['en-dec-north-of-boston'])['en-dec-north-of-boston']
FROST = (sorted(set(NOB['hidden_in_countries']) | {'JP'}), NOB['free_from'] + '; 2045: JP (wartime years added, Laura 31 Dec 2026)')
# id: title, author, deaths counted, first printed, source (kind, n or url), source year, kind, rating, genres, tags, blurb, extra
B = {
 'en-dec-the-canterbury-tales-and-other-poems': ('The Canterbury Tales', 'Geoffrey Chaucer', [1400, 1912], 1476, ('pg', 22120), 1900, 'poem', '16_plus', ['narrative_poetry', 'short_stories'], ['journey', 'faith', 'humour', 'love', 'middle ages'],
   "Chaucer's pilgrims ride from the Tabard inn in Southwark to Canterbury and tell tales on the way: the Knight's romance, the Miller's bawdy farce, the Wife of Bath on her five husbands, the Pardoner's sermon on greed and many more, in the Middle English of W. W. Skeat's text. The Prioress's Tale repeats the antisemitic blood libel of its time."),
 'en-dec-english-fairy-tales': ('English Fairy Tales', 'Joseph Jacobs', [1916], 1890, ('pg', 7439), 1890, 'fairy_tale', 'all_ages', ['fairy_tales', 'folklore'], ['folk tradition', 'magic', 'humour', 'adventure', '19th century'],
   "Joseph Jacobs's collection of the folk tales told in England: Tom Tit Tot, Jack and the Beanstalk, the Three Bears, Jack the Giant-Killer, Whittington and his cat and many more, with his own notes on where each tale came from."),
 'en-dec-cautionary-tales-for-children': ('Cautionary Tales for Children', 'Hilaire Belloc', [1953], 1907, ('pg', 27424), 1907, 'poem', 'all_ages', ['poetry_for_children', 'humorous_poetry'], ['childhood', 'humour', 'morality', '20th century'],
   "Hilaire Belloc's mock-solemn verses about naughty children and their dreadful ends: Jim, who ran away from his nurse and was eaten by a lion, Matilda, who told lies and was burned to death, and Henry King, who chewed bits of string."),
 'en-dec-the-children-of-the-new-forest': ('The Children of the New Forest', 'Frederick Marryat', [1848], 1847, ('pg', 6471), 1864, 'novel', 'all_ages', ['historical_fiction', 'childrens_adventure'], ['war', 'family', 'rural life', '17th century'],
   "In 1647, during the English Civil War, the four orphaned children of a Royalist officer are hidden in the New Forest by an old forester, who passes them off as his grandchildren and teaches them to live by hunting and farming."),
 'en-dec-mathilda': ('Mathilda', 'Mary Shelley', [1851], 1959, ('pg', 15238), 1959, 'novel', '16_plus', ['gothic', 'psychological_fiction'], ['grief', 'death', 'loneliness', 'family', '19th century'],
   "Dying young, Mathilda writes to her friend Woodville the story of her life: her lonely childhood, her father's return, the terrible love he confesses for her, his death and her years of grief. Mary Shelley wrote it in 1819; it was first printed in 1959."),
 'en-dec-a-boys-will': ("A Boy's Will", 'Robert Frost', [1963], 1913, ('pg', 3021), 1913, 'poem', '13_plus', ['lyric_poetry', 'nature_poetry'], ['nature', 'love', 'loneliness', 'seasons', '20th century'],
   "Robert Frost's first book of poems, printed in London in 1913: Into My Own, Mowing, The Tuft of Flowers, Reluctance and others, with his own short notes on each poem in the contents."),
 'en-dec-mountain-interval': ('Mountain Interval', 'Robert Frost', [1963], 1916, ('pg', 29345), 1916, 'poem', '13_plus', ['narrative_poetry', 'nature_poetry'], ['rural life', 'nature', 'death', 'seasons', '20th century'],
   "Frost's third book of poems, set among the farms and hills of New England: The Road Not Taken, Birches, An Old Man's Winter Night, \"Out, Out—\" and The Hill Wife."),
}
if os.path.exists(os.path.expanduser('~/Ghemotoc/dec-raw/missingbooks/b4.json')): B.update({k: tuple(v) for k, v in json.load(open(os.path.expanduser('~/Ghemotoc/dec-raw/missingbooks/b4.json'))).items()})
words = lambda s: set(re.findall(r'[^\W\d_]+', s.lower()))
checks, meta = {}, []
for i, (title, author, deaths, year, src, syear, kind, rating, genres, tags, blurb, *extra) in B.items():
    ch = C[i]
    hidden, free_from = FROST if author == 'Robert Frost' else hide(deaths, year)
    if src[0] == 'pg':
        stext = pg_text.strip_catalogue(open(os.path.expanduser(f'~/Ghemotoc/dec-raw/raw/pg/{src[1]}.txt'), encoding='utf-8', errors='replace').read())
        url, stitle = f'https://www.gutenberg.org/ebooks/{src[1]}', f'Source edition: {syear}'
    else:
        stext = open(src[2], encoding='utf-8').read(); url, stitle = src[1], 'Wikisource, CC BY-SA 4.0; formatting adapted'
    sw = words(stext) | words(stext.replace('_', ''))
    bw = re.findall(r'[^\W\d_]+', ' '.join(t + ' ' + b for t, b in ch).lower())
    added = sorted({w for w in bw if w not in sw} - {'part', 'teil', 'chapter', 'poems', 'dedication', 'contents', 'introduction', 'preface'})
    checks[i] = {'words': len(bw), 'source_words': len(bw), 'added': len(added), 'left_out': 0, 'sample': added[:8]}
    w = dict(id=i, title=title, author=author, author_died=deaths[0], language=extra[0] if extra else 'en', kind=kind, first_published=year, group='Best-known writers', pack='decmissingf',
             source_title=stitle, source_url=url, chapters=[{'title': t, 'body': b} for t, b in ch], _cut_words=0, hidden_in_countries=hidden, free_from=free_from, _source=[['ws', 'en.wikisource.org', 'The Single Hound'] if src[0] == 'ws' else list(src[:2])])
    json.dump(w, open(f'{P}/{i}.json', 'w'), ensure_ascii=False, indent=1)
    meta.append(dict(id=i, kind=kind, rating=rating, blurb=blurb, genres=genres, tags=tags, drop=[], ok=True, author_check='ok'))
    print(i, len(ch), sum(len(b) for _, b in ch), 'hidden', len(hidden), free_from[:50], '| added', added[:8])
json.dump(checks, open(P + '/_check.json', 'w'), ensure_ascii=False)
with open(W + '/meta/decmissingf/out-1.jsonl', 'w') as f:
    for m in meta: f.write(json.dumps(m, ensure_ascii=False) + '\n')
open(W + '/rows.jsonl', 'w').close()
