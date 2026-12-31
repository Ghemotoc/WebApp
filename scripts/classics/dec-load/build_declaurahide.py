"""declaurahide (coordinator 31 Dec 2026 16:11 UTC, Laura's rights answers): hide rows only, the method of
dectranslatorhide; nothing is deleted. Countries a pack hid before are kept unless Laura opens them."""
import gzip, json, os, sys, datetime
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/classics-bulk-dec/scripts/classics/dec-load'))
from firstlist_countries import countries, US_AND_TERRITORIES
from prepare import ALL_COUNTRIES
P = os.path.expanduser('~/Ghemotoc/classics-bulk-dec/content/classics/bulk-2026-11'); D = os.path.expanduser('~/Ghemotoc/dec-raw/logs')
TODAY = datetime.date(2026, 12, 31)
IDS = ['eng-dec-bible-in-basic-english-bible', 'hat-dec-bib-la-bible', 'mya-dec-common-language-bible-bible',
       'ron-dec-1924-bible', 'vie-dec-kinh-thanh-bible', 'pt-dec-o-japao']
latest, hidden = {}, {}
for line in open(f'{D}/loaded-packs.txt'):
    for p in line.split():
        if not os.path.exists(f'{P}/works-{p}.jsonl.gz'): continue
        for x in gzip.open(f'{P}/works-{p}.jsonl.gz', 'rt', encoding='utf-8'):
            if not any(i in x[:400] for i in IDS): continue
            r = json.loads(x); i = r.get('id')
            if i not in IDS: continue
            latest.setdefault(i, {}).update({k: v for k, v in r.items() if k in ('title', 'author', 'author_died', 'language', 'source_url', 'first_published') and v is not None})
            if 'hidden_in_countries' in r: hidden[i] = (r['hidden_in_countries'] or [], p)
def base(i):
    b = latest[i]
    return dict(id=i, title=b['title'], author=b['author'], language=b['language'], source_url=b['source_url'],
                details_only=True, flags_only=True, chapters=[], **({'author_died': b['author_died']} if 'author_died' in b else {}))
ALL = sorted(ALL_COUNTRIES); US = set(US_AND_TERRITORIES); before = lambda i: set(hidden.get(i, ([], ''))[0])
rows = []
h, ff = countries([1968], 1965, False, TODAY)
rows.append(dict(base(IDS[0]), hidden_in_countries=sorted((set(h) | before(IDS[0])) - US),
    free_from=(ff + '; ' if ff else '') + 'translation committee under S. H. Hooke (died 1968), whole Bible 1965; open in the US and its territories (Laura, 31 Dec 2026)'))
rows.append(dict(base(IDS[1]), hidden_in_countries=sorted(set(ALL) - US),
    free_from='Check: shown only in the US and its territories (Laura, 31 Dec 2026)'))
rows.append(dict(base(IDS[2]), hidden_in_countries=sorted(before(IDS[2]) | {'MM'}),
    free_from='Check: hidden in Myanmar (Laura, 31 Dec 2026)'))
h, ff = countries([1975], 1924, False, TODAY)
rows.append(dict(base(IDS[3]), hidden_in_countries=sorted(set(h) | before(IDS[3]) | {'IN', 'CA'}),
    free_from=ff + '; IN CA hidden too (Dumitru Cornilescu died 1975; Laura, 31 Dec 2026)'))
rows.append(dict(base(IDS[4]), hidden_in_countries=ALL,
    free_from='Check: translators of the 1934 Vietnamese Bible and their death years not yet proven by two sources; hidden everywhere until then (Laura, 31 Dec 2026)'))
rows.append(dict(base(IDS[5]), hidden_in_countries=sorted(before(IDS[5]) | {'GB'}),
    free_from='Check: first printed 1984 (posthumous); hidden in GB too, the US stays hidden (Laura, 31 Dec 2026)'))
with gzip.open(P + '/works-declaurahide.jsonl.gz', 'wt', encoding='utf-8') as f:
    for r in rows: f.write(json.dumps(r, ensure_ascii=False) + '\n')
for r in rows:
    print(r['id'], '| before', len(before(r['id'])), 'from', hidden.get(r['id'], ([], '-'))[1], '| now', len(r['hidden_in_countries']), '| US hidden:', 'US' in r['hidden_in_countries'], '|', r['free_from'][:90])
