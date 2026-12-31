"""decfreeday group 1: writers who died in 1956, books printed by 1930, from Project Gutenberg (coordinator, 31 Dec 2026 18:01 UTC)."""
import sys, os, json, re
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/classics-bulk-dec/scripts/classics/dec-load'))
import build, pg_text
W = os.path.expanduser('~/Ghemotoc/dec-raw/freeday/work')
BOOKS = [  # id, PG number, title, author, language, first printing, proof of first printing
 ('en-dec-the-house-at-pooh-corner', 73011, 'The House at Pooh Corner', 'A. A. Milne', 'en', 1928, 'title page: copyright 1928, first printing September 1928'),
 ('en-dec-when-we-were-very-young', 70271, 'When We Were Very Young', 'A. A. Milne', 'en', 1924, 'title page: first published 1924'),
 ('en-dec-now-we-are-six', 70516, 'Now We Are Six', 'A. A. Milne', 'en', 1927, 'title page: copyright 1927, first printing September 1927'),
 ('en-dec-the-red-house-mystery', 1872, 'The Red House Mystery', 'A. A. Milne', 'en', 1922, 'Wikipedia: published in 1922'),
 ('en-dec-memoirs-of-a-midget', 39122, 'Memoirs of a Midget', 'Walter de la Mare', 'en', 1921, 'title page: copyright 1922 (US edition); first printed in London 1921'),
 ('en-dec-peacock-pie', 3753, 'Peacock Pie: A Book of Rhymes', 'Walter de la Mare', 'en', 1913, 'Wikipedia, Walter de la Mare: Peacock Pie (1913)'),
 ('en-dec-the-listeners-and-other-poems', 22569, 'The Listeners and Other Poems', 'Walter de la Mare', 'en', 1912, 'Wikipedia, Walter de la Mare: The Listeners (1912)'),
 ('en-dec-zuleika-dobson', 1845, 'Zuleika Dobson; or, An Oxford Love Story', 'Max Beerbohm', 'en', 1911, 'Wikipedia: Heinemann, 26 October 1911'),
 ('en-dec-trents-last-case', 2568, "Trent's Last Case", 'E. C. Bentley', 'en', 1913, 'Wikipedia: a 1913 detective novel'),
 ('de-dec-jakob-von-gunten', 24176, 'Jakob von Gunten: Ein Tagebuch', 'Robert Walser', 'de', 1909, 'title page: 1909'),
 ('de-dec-geschwister-tanner', 36172, 'Geschwister Tanner', 'Robert Walser', 'de', 1907, 'Wikipedia: a 1907 novel'),
 ('de-dec-der-gehulfe', 27598, 'Der Gehülfe', 'Robert Walser', 'de', 1908, 'Wikipedia: a 1908 novel'),
 ('en-dec-in-defense-of-women', 1270, 'In Defense of Women', 'H. L. Mencken', 'en', 1918, 'Wikipedia: Mencken\'s 1918 book (the text is the revised edition of 1922)'),
 ('en-dec-early-autumn', 72406, 'Early Autumn', 'Louis Bromfield', 'en', 1926, 'title page: copyright 1926'),
 ('es-dec-el-arbol-de-la-ciencia', 60464, 'El árbol de la ciencia', 'Pío Baroja', 'es', 1911, 'title page: copyright 1918 edition; first printed 1911'),
 ('es-dec-zalacain-el-aventurero', 13264, 'Zalacaín el aventurero', 'Pío Baroja', 'es', 1909, 'title page: Madrid 1919 edition; first printed 1909'),
]
out = {}
for i, n, t, a, lang, y, proof in BOOKS:
    ch, year = pg_text.book(W, [n], lang); ch = build.finish(ch, lang)
    out[i] = dict(n=n, title=t, author=a, lang=lang, year=y, proof=proof, chapters=ch)
    print(i, n, len(ch), sum(len(b) for _, b in ch), '|', ' / '.join(x[0][:25] for x in ch[:6]), '...', ch[-1][0][:25])
json.dump(out, open(W + '/group1.json', 'w'), ensure_ascii=False)
