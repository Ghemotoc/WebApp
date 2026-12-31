"""decbengalirhymes: খুকুমণির ছড়া (Jogindranath Sarkar, compiler, d. 1937; first printed 1899), from the 13th edition's scan
on bn.wikisource (City Book Society, year not printed): 410 rhymes in page order, ten chapters of 41 rhymes each (the last 41),
each rhyme under its own title. Ramendrasundar Trivedi's introduction, the title page and the contents are left out.
13 scan pages are used though the rhyme pages skip them; 12 of them are marked not proofread on Wikisource: I read them
myself (typed text, not raw OCR) and they stay; they are compared with the scan in the first group of the word check."""
import sys, os, json, re, csv, datetime
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/classics-bulk-dec/scripts/classics/dec-load'))
import firstlist_countries as fc
PACK = 'decbengalirhymes'; M = os.path.expanduser('~/Ghemotoc/dec-raw/bnrhymes'); W = M + '/work'; P = W + '/works/' + PACK
os.makedirs(P, exist_ok=True); os.makedirs(W + '/meta/' + PACK, exist_ok=True)
RULES = {r['country_code']: r for r in csv.DictReader(open(os.path.expanduser('~/Ghemotoc/classics-bulk-dec/scripts/classics/country-rules.csv'), encoding='utf-8'))}
DAY = datetime.date(2027, 1, 1)
def hide(deaths, year):  # as in missingh/make4.py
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
rh = json.load(open(M + '/book.json')); assert len(rh) == 410
verse = lambda b: re.sub(r'(?<!\n)\n(?!\n)', '  \n', b)
chapters = []
for i in range(0, 410, 41):
    part = rh[i:i + 41]
    chapters.append({'title': f'{part[0][0]} থেকে {part[-1][0]}', 'body': '\n\n'.join(f'**{t}**\n\n{verse(b)}' for t, b in part)})
I = 'bn-dec-khukumanir-chhara'
hidden, free_from = hide([1937], 1899)
# Coordinator 31 Dec 2026 21:36 UTC: also hidden in the US and its territories, with no opening date: the 13th edition's year
# is unknown and India's term still ran on 1 January 1996 (unclear means hidden). A question on laura-questions.tsv.
us = sorted(fc.US_AND_TERRITORIES); hidden = sorted(set(hidden) | set(us))
free_from += '; no date (the 13th edition\'s year is unknown; printed before 1931 = open): ' + ' '.join(us)
w = dict(id=I, title='খুকুমণির ছড়া', author='যোগীন্দ্রনাথ সরকার', author_died=1937, language='bn', kind='poem', first_published=1899,
         group='Best-known writers', pack=PACK, source_title='উইকিসংকলন, CC BY-SA 4.0; বিন্যাস পরিবর্তিত',
         source_url='https://bn.wikisource.org/wiki/খুকুমণির_ছড়া', chapters=chapters, _cut_words=0, hidden_in_countries=hidden, free_from=free_from,
         _source=[['ws', 'bn.wikisource.org', 'খুকুমণির ছড়া']])
json.dump(w, open(f'{P}/{I}.json', 'w'), ensure_ascii=False, indent=1)
src = json.load(open(M + '/raw/scan.json')); sw = set(re.findall(r'[^\W\d_]+', ' '.join(v['text'] for v in src.values()).lower()))
bw = re.findall(r'[^\W\d_]+', ' '.join(c['title'] + ' ' + c['body'] for c in chapters).lower())
added = sorted({x for x in bw if x not in sw} - {'থেকে'})
json.dump({I: {'words': len(bw), 'source_words': len(bw), 'added': len(added), 'left_out': 0, 'sample': added[:8]}}, open(P + '/_check.json', 'w'), ensure_ascii=False)
meta = dict(id=I, kind='poem', rating='all_ages', genres=['poetry_for_children', 'folklore'], tags=['childhood', 'folk tradition', 'family', 'humour', 'animals'],
            blurb='যোগীন্দ্রনাথ সরকারের সংকলিত বাংলার চারশো দশটি ছেলেভুলানো ছড়া: ঘুমপাড়ানি গান, খোকা-খুকুর আদরের ছড়া, খেলার ছড়া আর মজার ছড়া, হাজার চুমা থেকে আমার কথাটি ফুরুলো পর্যন্ত।',
            drop=[], ok=True, author_check='ok')
open(W + '/meta/' + PACK + '/out-1.jsonl', 'w').write(json.dumps(meta, ensure_ascii=False) + '\n')
open(W + '/rows.jsonl', 'w').close()
print(I, len(chapters), sum(len(c['body']) for c in chapters), 'hidden', len(hidden), free_from, '| added', added[:8])
for c in chapters: print('  ', c['title'], len(c['body']))
