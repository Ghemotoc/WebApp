"""decsmallrepairs: the next small repairs (status/next-small-repairs.tsv) plus the eleven Everyone books whose text uses
a slur as a slur (coordinator 31 Dec 2026 21:20 and 21:23 UTC, Nora's rule): each goes all_ages -> 13_plus by its address
(rating_by_address) and gets one plain sentence at the end of its blurb (a details_only row, found by id, text untouched).
The Seven Seas also gets a blurb naming only poems in it (The Ballad of East and West is not). Bhagat Singh's essay gets its
translator credit (labels_only fills an empty credit only); its text already starts at the essay, without the 1934 preface.
The Danish New Testament's blurb names the whole New Testament. No text changes, no countries change."""
import gzip, json, os, sys
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/dec-raw/ddrun')); import merged
OUT = os.path.expanduser('~/Ghemotoc/classics-bulk-dec/content/classics/bulk-2026-11/works-decsmallrepairs.jsonl.gz')
SOME = 'Some passages use the racist words and ideas of its time.'
ONE = 'One passage uses a racist word of its time.'
JEW = 'One passage uses an antisemitic word of its time.'
WHY = 'a slur used as a slur in the text: 13+ and one sentence in the blurb (Nora\'s rule; coordinator 31 Dec 2026 21:20 UTC)'
# id, address, title as the live page shows it, sentence, new blurb in place of the live one (None keeps it)
BOOKS = [
 ('en-the-four-million-incl-the-gift-of-the-magi', 'the-four-million-0nuze4', 'The Four Million', SOME, None),
 ('en-kim', 'kim-cswjcd', 'Kim', SOME, None),
 ('en-verses-1889-1896', 'the-seven-seas-gdnyz0', 'The Seven Seas', ONE,
  "Kipling's poems of 1896 on the sea, the Empire and the soldiers who served it, with M'Andrew's Hymn, The Mary Gloster and the second set of Barrack-Room Ballads."),
 ('en-dec-poems-of-childhood', 'poems-of-childhood-zxaodb', 'Poems of Childhood', SOME, None),
 ('en-dec-spinning-wheel-stories', 'spinning-wheel-stories-eem1yy', 'Spinning-Wheel Stories', SOME, None),
 ('en-dec-pepper-salt-or-seasoning-for-young-folk', 'pepper-salt-or-seasoning-for-young-folk-satb8g', 'Pepper & Salt; or, Seasoning for Young Folk', ONE, None),
 ('en-dec-legends-of-florence-collected-from-the-people-first-series', 'legends-of-florence-collected-from-the-people-first-series-8puhm9', 'Legends of Florence: Collected from the People, First Series', ONE, None),
 ('en-dec-stories-and-folk-lore-of-west-cornwall-third-series', 'stories-and-folk-lore-of-west-cornwall-third-series-zpei9j', 'Stories and folk-lore of West Cornwall. Third Series', ONE, None),
 ('en-dec-pollyanna-grows-up', 'pollyanna-grows-up-k48opb', 'Pollyanna Grows Up', ONE, None),
 ('en-man-and-superman', 'man-and-superman-yeu1t1', 'Man and Superman', JEW, None),
 ('en-dec-fabres-book-of-insects', 'fabre-s-book-of-insects-2nlh79', "Fabre's Book of Insects", ONE, None),
]
M = merged.merged([b[0] for b in BOOKS] + ['ta-dec-607dca115e', 'da-dec-bibelen-det-nye-testamente'])
lines = []
def details(i, blurb, **more):
    o = M[i]; assert not o.get('gone') and o['chapters'], i
    r = {k: v for k, v in o['row'].items() if not k.startswith('_')}
    r.update(blurb=blurb, details_only=True, chapters=[], **more)
    assert len(blurb) <= 300, (i, len(blurb))
    return r
for i, slug, title, sentence, new in BOOKS:
    row = M[i]['row']
    assert row.get('title') == title and row.get('rating') == 'all_ages', (i, row.get('title'), row.get('rating'))
    lines.append({'rating_by_address': {'slug': slug, 'title': title, 'from': 'all_ages', 'to': '13_plus', 'reason': WHY}})
    lines.append(details(i, ((new or row['blurb']).rstrip() + ' ' + sentence), rating='13_plus'))
# Bhagat Singh: the translator credit, as the source writes it; only an empty credit is filled.
b = M['ta-dec-607dca115e']['row']
lines.append({'id': b['id'], 'title': b['title'], 'author': b['author'], 'language': b['language'], 'source_url': b['source_url'],
              'translator_name': 'ப. ஜீவானந்தம்', 'details_only': True, 'labels_only': True, 'chapters': []})
# The Danish New Testament: all 27 books are in it, Matthew to Revelation; the source line stays as it is.
lines.append(details('da-dec-bibelen-det-nye-testamente',
    'Hele Det Nye Testamente i en ældre dansk oversættelse, fra Matthæusevangeliet til Johannes\' Åbenbaring: evangelierne, brevene og Åbenbaringen, vers for vers.'))
with gzip.open(OUT, 'wt', encoding='utf-8') as f:
    for l in lines: f.write(json.dumps(l, ensure_ascii=False) + '\n')
print(len(lines), 'lines')
