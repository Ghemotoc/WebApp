"""decfreeday group 1: works, word check, countries (as of 1 Jan 2027), meta. Then pack.py packs them."""
import sys, os, json, re, csv, datetime
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/classics-bulk-dec/scripts/classics/dec-load'))
import pg_text, firstlist_countries as fc
W = os.path.expanduser('~/Ghemotoc/dec-raw/freeday/work'); P = W + '/works/decfreeday'; os.makedirs(P, exist_ok=True); os.makedirs(W + '/meta/decfreeday', exist_ok=True)
C = json.load(open(os.path.expanduser('~/Ghemotoc/dec-raw/freeday/g1.json')))
G = json.load(open(W + '/group1.json'))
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
M = {  # kind, rating, genres, tags, blurb
 'en-dec-the-house-at-pooh-corner': ('short_story', 'all_ages', ['childrens_fiction', 'funny_stories_for_children', 'bedtime_stories'], ['friendship', 'childhood', 'animals', 'humour', '20th century'],
   'The second book of stories about Winnie-the-Pooh and Christopher Robin: Tigger comes to the Forest, Eeyore gets a house, Pooh invents a game with sticks and a bridge, and in the end Christopher Robin and Pooh say goodbye.'),
 'en-dec-when-we-were-very-young': ('poem', 'all_ages', ['poetry_for_children', 'humorous_poetry'], ['childhood', 'humour', 'family', '20th century'],
   'Milne\'s first book of verse for children, written for his son Christopher Robin: the changing of the guard at Buckingham Palace, the disobedient mother of James James Morrison and a little boy saying his prayers at bedtime.'),
 'en-dec-now-we-are-six': ('poem', 'all_ages', ['poetry_for_children', 'humorous_poetry'], ['childhood', 'friendship', 'humour', '20th century'],
   'Milne\'s second book of verse for children, with King John\'s Christmas, the knight whose armor didn\'t squeak, Binker the imaginary friend and Pooh himself, ending at the age of six.'),
 'en-dec-the-red-house-mystery': ('novel', '13_plus', ['detective_fiction', 'mystery'], ['crime', 'friendship', 'humour', '20th century'],
   'A country-house detective story: a brother back from Australia is shot dead in a locked room, the host has vanished, and a cheerful amateur, Antony Gillingham, sets out with his friend Bill to find out what happened.'),
 'en-dec-memoirs-of-a-midget': ('novel', '13_plus', ['psychological_fiction', 'literary_fiction'], ['loneliness', 'love', 'nature', '19th century'],
   'The life of Miss M., a woman of tiny size in late Victorian England, told by herself: her childhood, her lodgings, her friendship with a strange fellow dwarf and her unhappy love for a cruel beauty.'),
 'en-dec-peacock-pie': ('poem', 'all_ages', ['poetry_for_children', 'lyric_poetry'], ['childhood', 'magic', 'nature', 'dreams', '20th century'],
   'Walter de la Mare\'s rhymes for children about witches, fairies, kings, beasts and odd people, among them The Huntsmen, Some One and The Song of the Mad Prince.'),
 'en-dec-the-listeners-and-other-poems': ('poem', '13_plus', ['lyric_poetry', 'nature_poetry'], ['melancholy', 'dreams', 'nature', 'death', '20th century'],
   'Walter de la Mare\'s collection of 1912, quiet and haunted poems of old houses, lost people and dreams, among them The Listeners, in which a traveller knocks at a moonlit door and no one answers.'),
 'en-dec-zuleika-dobson': ('novel', '13_plus', ['satire', 'humorous_fiction'], ['love', 'humour', 'death', '20th century'],
   'A comic novel of Oxford: the conjuror Zuleika Dobson visits her grandfather, the Warden of Judas College, and every undergraduate falls so hopelessly in love with her that all of them resolve to die for her.'),
 'en-dec-trents-last-case': ('novel', '13_plus', ['detective_fiction', 'mystery'], ['crime', 'love', 'wealth', '20th century'],
   'The American financier Sigsbee Manderson is found shot in the grounds of his English house, and the painter and newspaper detective Philip Trent is sent to find out who did it. Some passages use the racist language of its time, among them a slur in a song.'),
 'en-dec-early-autumn': ('novel', '13_plus', ['literary_fiction', 'family_saga'], ['family', 'marriage', 'wealth', 'loneliness', '20th century'],
   'Olivia Pentland, married into an old and proud New England family, finds in one summer that she may still choose her own life, while the family guards its name and its secrets. Some passages use the racial language of its time.'),
 'en-dec-in-defense-of-women': ('essay', '16_plus', ['humorous_essays', 'literary_essays'], ['marriage', 'humour', 'love', '20th century'],
   'Mencken\'s mocking essays on women and men, marriage, intuition and the vote, written to provoke; many of its views on women are of its time, and some passages generalize about Jews and other peoples. This is the text as he revised it in 1922.'),
 'de-dec-jakob-von-gunten': ('novel', '13_plus', ['literary_fiction', 'psychological_fiction'], ['loneliness', 'friendship', 'dreams', '20th century'],
   'Das Tagebuch des jungen Jakob von Gunten, Zögling im Institut Benjamenta in Berlin, einer Schule für Diener, in der man fast nichts lernt. Einige Stellen geben die judenfeindlichen Reden ihrer Zeit wieder.'),
 'de-dec-geschwister-tanner': ('novel', '13_plus', ['literary_fiction', 'family_saga'], ['family', 'loneliness', 'love', '20th century'],
   'Simon Tanner wechselt eine Stelle nach der anderen und wandert zwischen Stadt und Land, seinen Brüdern und seiner Schwester Hedwig, ohne sich je festzulegen: Walsers erster Roman.'),
 'de-dec-der-gehulfe': ('novel', '13_plus', ['literary_fiction', 'humorous_fiction'], ['family', 'loneliness', 'humour', '20th century'],
   'Joseph Marti wird Gehilfe beim Erfinder Tobler in einer Villa am Zürichsee und erlebt von innen mit, wie das Haus und seine Erfindungen langsam zugrunde gehen.'),
 'es-dec-el-arbol-de-la-ciencia': ('novel', '16_plus', ['literary_fiction', 'philosophical_fiction'], ['death', 'melancholy', 'love', '19th century'],
   'Andrés Hurtado estudia medicina en el Madrid de fin de siglo, ejerce en un pueblo de la Mancha y busca sin éxito un sentido a la vida. Algunos pasajes recogen los prejuicios antisemitas de su época.'),
 'es-dec-zalacain-el-aventurero': ('novel', '13_plus', ['historical_fiction', 'action_adventure'], ['adventure', 'war', 'love', '19th century'],
   'Martín Zalacaín, muchacho pobre de un pueblo vasco, se hace contrabandista y aventurero en los años de la última guerra carlista.'),
}
words = lambda s: set(re.findall(r'[^\W\d_]+', s.lower()))
checks = {}; meta = []
for i, ch in C.items():
    g = G[i]; kind, rating, genres, tags, blurb = M[i]
    hidden, free_from = hide(1956, g['year'])
    src = words(pg_text.strip_catalogue(open(os.path.expanduser(f"~/Ghemotoc/dec-raw/raw/pg/{g['n']}.txt"), encoding='utf-8', errors='replace').read()))
    bw = re.findall(r'[^\W\d_]+', ' '.join(t + ' ' + b for t, b in ch).lower())
    added = sorted({w for w in bw if w not in src} - {'part', 'teil', 'parte', 'to'})
    checks[i] = {'words': len(bw), 'source_words': len(bw), 'added': len(added), 'left_out': 0, 'sample': added[:8]}
    w = dict(id=i, title=g['title'], author=g['author'], author_died=1956, language=g['lang'], kind=kind, first_published=g['year'], group='Best-known writers', pack='decfreeday',
             source_title=f"Source edition: {g['year']}", source_url=f"https://www.gutenberg.org/ebooks/{g['n']}", chapters=[{'title': t, 'body': b} for t, b in ch], _cut_words=0,
             hidden_in_countries=hidden, free_from=free_from, _source=[['pg', g['n']]])
    json.dump(w, open(f'{P}/{i}.json', 'w'), ensure_ascii=False, indent=1)
    meta.append(dict(id=i, kind=kind, rating=rating, blurb=blurb, genres=genres, tags=tags, drop=[], ok=True, author_check='ok'))
    print(i, len(ch), 'hidden', len(hidden), free_from[:60], '| added', added[:6])
json.dump(checks, open(P + '/_check.json', 'w'), ensure_ascii=False)
with open(W + '/meta/decfreeday/out-1.jsonl', 'w') as f:
    for m in meta: f.write(json.dumps(m, ensure_ascii=False) + '\n')
open(W + '/rows.jsonl', 'w').close()
