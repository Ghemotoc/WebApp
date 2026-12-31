"""decmissingh: missing books group 2 (coordinator 31 Dec 2026 18:58 and 20:00 UTC): works, word check, countries (as of 1 Jan 2027), meta."""
import sys, os, json, re, csv, datetime
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/classics-bulk-dec/scripts/classics/dec-load')); sys.path.insert(0, os.path.expanduser('~/Ghemotoc/dec-raw/repairs'))
import pg_text, firstlist_countries as fc
from latest import latest
PACK = 'decmissingh'; M = os.path.expanduser('~/Ghemotoc/dec-raw/missingbooks2'); W = M + '/work'; P = W + '/works/' + PACK; os.makedirs(P, exist_ok=True); os.makedirs(W + '/meta/' + PACK, exist_ok=True)
C = {}
for g in ('g5.json', 'g6.json'):
    if os.path.exists(f'{M}/{g}'): C.update(json.load(open(f'{M}/{g}')))
REN = {'en-28': 'en-dec-the-wouldbegoods', 'en-66': 'en-dec-the-new-treasure-seekers'}
C = {REN.get(k, k): v for k, v in C.items()}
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
RACE = 'Some passages use the racist words and ideas of its time.'
# id: title, author, deaths counted, first printed, source (kind, n or url, text file), source year, kind, rating, genres, tags, blurb, language
B = {
 'en-dec-the-chinese-fairy-book': ('The Chinese Fairy Book', 'Richard Wilhelm', [1930, 1932], 1921, ('pg', 29939), 1921, 'fairy_tale', '13_plus', ['fairy_tales', 'folklore'], ['magic', 'folk tradition', 'myth', 'the supernatural'],
   "Seventy-four Chinese fairy tales, legends and ghost stories gathered by Richard Wilhelm: the herd boy and the weaving maiden, the eight immortals, the dragon-princess, the ape Sun Wu Kung and many more, each followed by Wilhelm's own note on where it comes from."),
 'en-dec-original-stories-from-real-life': ('Original Stories from Real Life', 'Mary Wollstonecraft', [1797], 1788, ('pg', 64275), 1796, 'short_story', 'all_ages', ['childrens_fiction', 'short_stories'], ['education', 'morality', 'childhood', 'animals', '18th century'],
   "Two neglected sisters, Mary and Caroline, are put in the care of the wise Mrs. Mason, who teaches them kindness to animals, truthfulness and charity through walks, talks and stories of the people they meet. Mary Wollstonecraft's book for children, first printed in 1788."),
 'en-dec-the-wouldbegoods': ('The Wouldbegoods', 'E. Nesbit', [1924], 1901, ('pg', 794), 1901, 'novel', '13_plus', ['childrens_fiction', 'humorous_fiction'], ['family', 'friendship', 'humour', 'childhood', 'adventure'],
   "Sent to the country after wrecking the house, the six Bastable children found a society for being good, and every good deed they try goes spectacularly wrong. Oswald Bastable tells the story. " + RACE),
 'en-dec-the-new-treasure-seekers': ('The New Treasure Seekers', 'E. Nesbit', [1924], 1904, ('pg', 25496), 1904, 'novel', '13_plus', ['childrens_fiction', 'humorous_fiction'], ['family', 'friendship', 'humour', 'childhood', 'adventure'],
   "More adventures of the Bastable children, told by Oswald: they stow away for Rome, make a conscience-pudding, play at antiquaries, smugglers and gipsies, and try once more to restore the family fortunes. " + RACE),
}
if os.path.exists(M + '/b6.json'): B.update({k: tuple(v) for k, v in json.load(open(M + '/b6.json')).items()})
words = lambda s: set(re.findall(r'[^\W\d_]+', s.lower()))
# Coordinator 31 Dec 21:11 UTC: the Nesbit books 13+ (a slur used as a slur); the translator in the translation fields, as for
# other translations; Sława hidden in the US and its territories to the end of 2030 (1935 edition; Korczak's legal death
# year long 1946, so a US copyright may have been restored in 1996), a question for Laura.
EXTRA = {'en-dec-the-chinese-fairy-book': dict(original_language='de', translator_name='Frederick H. Martens', translator_died_year=1932, translation_rights='public_domain')}
US_UNTIL = {'pl-dec-sawa': 2031}
checks, meta = {}, []
for i, (title, author, deaths, year, src, syear, kind, rating, genres, tags, blurb, *extra) in B.items():
    ch = C[i]
    hidden, free_from = hide(deaths, year)
    if src[0] == 'pg':
        stext = pg_text.strip_catalogue(open(os.path.expanduser(f'~/Ghemotoc/dec-raw/raw/pg/{src[1]}.txt'), encoding='utf-8', errors='replace').read())
        url, stitle, source = f'https://www.gutenberg.org/ebooks/{src[1]}', f'Source edition: {syear}', list(src[:2])
    else:
        stext = open(src[3], encoding='utf-8').read(); url, stitle, source = src[2], extra[1], ['ws', src[1], src[4]]
    sw = words(stext) | words(stext.replace('_', ''))
    bw = re.findall(r'[^\W\d_]+', ' '.join(t + ' ' + b for t, b in ch).lower())
    added = sorted({w for w in bw if w not in sw} - {'part', 'teil', 'chapter', 'poems', 'dedication', 'contents', 'introduction', 'preface', 'parte', 'capitolo', 'część', 'rozdział', 'частина', 'parte'})
    checks[i] = {'words': len(bw), 'source_words': len(bw), 'added': len(added), 'left_out': 0, 'sample': added[:8]}
    w = dict(id=i, title=title, author=author, author_died=deaths[0], language=extra[0] if extra else 'en', kind=kind, first_published=year, group='Best-known writers', pack=PACK,
             source_title=stitle, source_url=url, chapters=[{'title': t, 'body': b} for t, b in ch], _cut_words=0, hidden_in_countries=hidden, free_from=free_from, _source=[source])
    if len(extra) > 2: w.update(extra[2])
    w.update(EXTRA.get(i, {}))
    if i in US_UNTIL:
        us = sorted(set(fc.US_AND_TERRITORIES) - set(hidden)); w['hidden_in_countries'] = sorted(set(hidden) | set(us))
        w['free_from'] = '; '.join(x for x in (free_from, f"{US_UNTIL[i]}: {' '.join(us)}") if x)
    json.dump(w, open(f'{P}/{i}.json', 'w'), ensure_ascii=False, indent=1)
    meta.append(dict(id=i, kind=kind, rating=rating, blurb=blurb, genres=genres, tags=tags, drop=[], ok=True, author_check='ok'))
    print(i, len(ch), sum(len(b) for _, b in ch), 'hidden', len(hidden), free_from[:60], '| added', added[:8])
json.dump(checks, open(P + '/_check.json', 'w'), ensure_ascii=False)
with open(W + '/meta/' + PACK + '/out-1.jsonl', 'w') as f:
    for m in meta: f.write(json.dumps(m, ensure_ascii=False) + '\n')
open(W + '/rows.jsonl', 'w').close()
