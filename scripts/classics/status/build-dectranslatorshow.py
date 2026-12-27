"""works-dectranslatorshow (coordinator, 27 Dec 2026 00:43 UTC, on the table unclear-translator-52.tsv):
1) the books whose translator is known with a death year are shown where the translation is free,
   with the translator's credit; 2) translations printed before 1931 are shown in the US and its
   territories only (free there whoever the translator was), credited as the title page has it;
   Rashomon (1952) too, because its source page marks the translation as not renewed.
Countries: firstlist_countries.countries (the library's free-from rules), joined with any country a
pack hid before dectranslatorhide (the Trotsky books' ID, KR, UA). Adult flags and notes stay."""
import csv, gzip, json, os, re, sys, datetime
sys.path.insert(0, '/Users/robert-marianstanescu/Ghemotoc/classics-bulk-dec/scripts/classics/dec-load')
from firstlist_countries import countries, free_years, US_AND_TERRITORIES
from prepare import ALL_COUNTRIES
R = '/Users/robert-marianstanescu/Ghemotoc/classics-bulk-dec/'; P = R + 'content/classics/bulk-2026-11'
D = '/Users/robert-marianstanescu/Ghemotoc/dec-raw/logs'; S = '/private/tmp/claude-501/s/874525412880/scratchpad'
TODAY = datetime.date(2026, 12, 27)
res = {r['classic_id']: r for r in csv.DictReader(open(f'{S}/unclear52-research.tsv', encoding='utf-8'), delimiter='\t')}
# Latest loaded row of each book, and the countries hidden before dectranslatorhide.
latest, before = {}, {}
seen_hide = False
for line in open(f'{D}/loaded-packs.txt'):
    p = line.strip()
    if p == 'dectranslatorhide': seen_hide = True; continue
    if not os.path.exists(f'{P}/works-{p}.jsonl.gz'): continue
    for x in gzip.open(f'{P}/works-{p}.jsonl.gz', 'rt'):
        if not any(i in x[:300] for i in res): continue
        r = json.loads(x)
        i = r.get('id')
        if i not in res: continue
        cur = latest.setdefault(i, {})
        cur.update({k: v for k, v in r.items() if k in ('title', 'author', 'author_died', 'language', 'source_url', 'first_published') and v is not None})
        if 'hidden_in_countries' in r and not seen_hide: before[i] = r['hidden_in_countries'] or []
# 1) Shown where free, with the translator.
SHOW = {  # id: (credit, [death years], first printed)
 'en-dec-blue-trousers': ('Arthur David Waley', [1966], 1928),
 'en-dec-botchan': ('Yasotarō Mōri', [1959], 1918),
 'en-dec-diaries-of-court-ladies-of-old-japan': ('Annie Shepley Omori, Kōchi Doi', [1943, 1979], 1920),
 'en-dec-the-diary-of-izumi-shikibu': ('Annie Shepley Omori, Kōchi Doi', [1943, 1979], 1920),
 'en-dec-the-diary-of-lady-murasaki': ('Annie Shepley Omori, Kōchi Doi', [1943, 1979], 1920),
 'en-dec-mahatma-gandhi-selected-works-64d1bec1': ('Mahadev Desai, Pyarelal Nayyar', [1942, 1982], 1927),
 'ta-dec-607dca115e': ('ப. ஜீவானந்தம்', [1963], 1932),
 'ta-dec-a6b68ceb34': ('பொ. திருகூடசுந்தரம்', [1969], 1952),
 'te-dec-ff4396c5fa': ('వావిళ్ల వేంకటేశ్వరశాస్త్రి', [1956], 1924),
 'zh-dec-61bd6f99ff': ('周作人', [1967], 1921),
 'zh-dec-6fc8734e77': ('周作人', [1967], 1921),
 'zh-dec-876804115c': ('章士釗', [1973], 1903),
 'zh-dec-e55bda73c8': ('傅雷', [1966], 1946),
 'en-dec-eleven-poems': ('Thomas Walsh, Salomón de la Selva', [1928, 1959], 1916),
 'en-dec-leon-trotsky-selected-works-6c7f91c8': ('Max Shachtman', [1972], 1929),
 'en-dec-leon-trotsky-selected-works-9bb3487a': ('Joseph Vanzler', [1956], 1937),
}
# 2) US and its territories only: printed before 1931 (Rashomon: not renewed, per its source page).
US_ONLY = {  # id: (credit or None, first printed, proof)
 'as-dec-e06017ca00': ('দেবেন্দ্ৰনাথ বেজবৰুৱা', 1925, 'printed 1925 (Wikisource index and DLI record)'),
 'as-dec-e2d8dfbf12': ('ছাখাৱত আলী', 1915, 'printed 1915 (Wikisource index and DLI record)'),
 'en-dec-mahatma-gandhi-selected-works-9e519918': ('A. Rama Iyer', 1921, 'printed 1921 (title page; translator\'s note, July 1921)'),
 'en-dec-three-modern-japanese-plays': ('Yozan T. Iwasaki, Glenn Hughes', 1923, 'printed 1923 (title page)'),
 'id-dec-landru': ('NUMA', 1922, 'printed 1922 (title page: "Tersalin oleh NUMA")'),
 'zh-dec-065278b895': ('林紓, 嚴培南, 嚴璩', 1903, 'printed 1903 (Commercial Press)'),
 'zh-dec-1e4fac9c92': ('陳嘏', 1916, 'printed 1916 (新青年)'),
 'zh-dec-2c59bb8040': ('陳嘏', 1915, 'printed 1915 (新青年)'),
 'zh-dec-d039f82308': ('陳嘏', 1916, 'printed 1916 (新青年)'),
 'zh-dec-49871ae17a': ('林步隨', 1915, 'printed 1915'),
 'en-dec-how-henry-ford-is-regarded-in-brazil': ('Aubrey Stuart', 1926, 'printed 1926 (title page)'),
 'sv-dec-jesu-lilla-lamm-jag-ar': (None, 1908, 'printed by 1908 (Svensk söndagsskolsångbok 1908); the page\'s "C. Ahnström" is not certain, so no name (open list)'),
 'en-dec-rashomon-and-other-stories': ('Takashi Kojima', 1952, 'published 1952; the source revision 15607158 tags the translation PD-US-no-renewal ("copyright was not renewed")'),
}
# The Trotsky books: decpolitical's lists were the old translator blocks; only its political
# countries stay (coordinator, 27 Dec 2026: "ID, KR, UA on top").
for i in ('en-dec-leon-trotsky-selected-works-6c7f91c8', 'en-dec-leon-trotsky-selected-works-9bb3487a'):
    before[i] = ['ID', 'KR', 'UA']
NOT_US = [c for c in ALL_COUNTRIES if c not in US_AND_TERRITORIES]
rows, table = [], []
def base(i):
    b = latest[i]
    return dict(id=i, title=b['title'], author=b['author'], language=b['language'], source_url=b['source_url'],
                details_only=True, chapters=[], **({'author_died': b['author_died']} if 'author_died' in b else {}))
for i, (credit, deaths, pub) in SHOW.items():
    b = latest[i]
    ad = b.get('author_died')
    h, ff = countries(deaths + ([ad] if isinstance(ad, int) and ad > 0 else []), pub, False, TODAY)
    extra = sorted(set(before.get(i, [])) - set(h))
    h = sorted(set(h) | set(before.get(i, [])))
    if extra: ff += f"; kept from before: {' '.join(extra)}"
    rows.append(dict(base(i), labels_only=True, translator_name=credit, translator_died_year=max(deaths), translation_rights='public_domain'))
    rows.append(dict(base(i), flags_only=True, hidden_in_countries=h, free_from=ff))
    table.append([i, b['title'], 'Shown in some countries', credit, str(max(deaths)), str(pub), f'{len(ALL_COUNTRIES) - len(h)} shown, {len(h)} hidden', ff])
for i, (credit, pub, proof) in US_ONLY.items():
    b = latest[i]
    if i != 'en-dec-rashomon-and-other-stories':
        assert pub < 1931 and all(y <= TODAY.year for c, y in free_years(2026, pub).items() if c in US_AND_TERRITORIES), i
    extra = sorted(set(before.get(i, [])) & set(US_AND_TERRITORIES))
    h = sorted(set(NOT_US) | set(extra))
    if credit:
        rows.append(dict(base(i), labels_only=True, translator_name=credit))
    rows.append(dict(base(i), flags_only=True, hidden_in_countries=h,
                     free_from=f'US and its territories only ({proof}); elsewhere hidden until the translator\'s death year is known'))
    table.append([i, b['title'], 'Shown in some countries', credit or '(no name: open list)', '', str(pub), f'{len(ALL_COUNTRIES) - len(h)} shown (US and territories), {len(h)} hidden', proof])
# 3) Laura's answers (27 Dec 2026). Tamil Nadu nationalised books whose own page states CC0 (the
# Tamil Virtual Academy's CC0 1.0 statement) and that are in a nationalised-books category: shown
# everywhere with the translator. Dated copies: dec-raw/later/tamil-2026-12-27/.
TAMIL = {  # id: (credit, death year or None, category)
 'ta-dec-1be58cac22': ('அழ. வள்ளியப்பா', 1989, 'பகுப்பு:நாட்டுடைமை நூல்கள்'),
 'ta-dec-771b72fe6e': ('வல்லிக்கண்ணன்', 2006, 'பகுப்பு:தமிழ்நாடு அரசு நாட்டுடைமை நூல்களின் எழுத்தாக்கங்கள்'),
 'ta-dec-9268ee1975': ('த. கோவேந்தன்', None, 'பகுப்பு:தமிழ்நாடு அரசு நாட்டுடைமை நூல்களின் எழுத்தாக்கங்கள்'),
 'ta-dec-996b8bd9e0': ('த. கோவேந்தன்', None, 'பகுப்பு:தமிழ்நாடு அரசு நாட்டுடைமை நூல்களின் எழுத்தாக்கங்கள்'),
 'ta-dec-a6b68ceb34': ('பொ. திருகூடசுந்தரம்', 1969, 'பகுப்பு:தமிழ்நாடு அரசு நாட்டுடைமை நூல்களின் எழுத்தாக்கங்கள்'),
}
for i, (credit, died, cat) in TAMIL.items():
    if i not in latest:
        b = json.load(open(next(__import__('glob').iglob(f'/Users/robert-marianstanescu/Ghemotoc/dec-raw/works/*/{i}.json'))))
        latest[i] = {k: b[k] for k in ('title', 'author', 'language', 'source_url') if k in b}
        if 'author_died' in b: latest[i]['author_died'] = b['author_died']
    rows[:] = [r for r in rows if r['id'] != i]; table[:] = [t for t in table if t[0] != i]
    lab = dict(base(i), labels_only=True, translator_name=credit)
    if died: lab.update(translator_died_year=died, translation_rights='public_domain')
    rows.append(lab)
    rows.append(dict(base(i), flags_only=True, hidden_in_countries=[], free_from='everywhere: the page states CC0 1.0 and is in ' + cat))
    table.append([i, latest[i]['title'], 'Shown with translator', credit, str(died or ''), '', f'{len(ALL_COUNTRIES)} shown, 0 hidden',
                  'own page states CC0 1.0 (Tamil Nadu nationalised book); category ' + cat + '; dated copy 27 Dec 2026'])
# 一六四〇年英国革命史: CN, DE and SE only (Laura). The edition says: translated from the English
# version, first draft 1936, revised 1941, first printed by the Commercial Press on 1 Aug 1985; it
# names no other corrector. Our text has no 1985 preface and no editors' notes.
i = 'zh-dec-a9a6b32f7b'
if i not in latest:
    b = json.load(open(next(__import__('glob').iglob(f'/Users/robert-marianstanescu/Ghemotoc/dec-raw/works/*/{i}.json'))))
    latest[i] = {k: b[k] for k in ('title', 'author', 'language', 'source_url', 'author_died') if k in b}
rows.append(dict(base(i), labels_only=True, translator_name='伍光建', translator_died_year=1943, translation_rights='public_domain'))
rows.append(dict(base(i), flags_only=True, hidden_in_countries=sorted(set(ALL_COUNTRIES) - {'CN', 'DE', 'SE'}),
                 free_from='CN, DE and SE only (legal, 27 Dec 2026): translator died 1943, first printed 1985'))
table.append([i, latest[i]['title'], 'Shown in some countries', '伍光建', '1943', '1985', f'3 shown (CN DE SE), {len(ALL_COUNTRIES)-3} hidden',
              'edition note: 1936 draft, 1941 revision, first printed 1 Aug 1985 (Commercial Press); no other corrector named; our text starts at Hazlitt\'s note, no 1985 preface or editors\' notes'])
with gzip.open(P + '/works-dectranslatorshow.jsonl.gz', 'wt') as f:
    for r in rows: f.write(json.dumps(r, ensure_ascii=False) + '\n')
with open(R + 'scripts/classics/status/dectranslatorshow.tsv', 'w') as f:
    f.write('classic_id\ttitle\ttranslation\ttranslator credit\ttranslator died\tfirst printed\tcountries\tfree from or proof\n')
    for t in table: f.write('\t'.join(t) + '\n')
print(len(rows), 'rows,', len(table), 'books')
for t in table: print(t[1][:30], '|', t[3][:35], '|', t[6], '|', t[7][:90])
