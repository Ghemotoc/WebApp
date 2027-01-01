"""Stage lists for the January packs. F = the approved list (the pack as built). O = countries that open only today.
hidden(t) = F | (O & not_yet(t)). Proof: (a) every country of O is hidden at t until its own midnight; (b) hidden(end) == F."""
import csv, datetime, gzip, json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, os.path.expanduser('~/Ghemotoc/dec-raw/janopen'))
import tztable
UTC = datetime.timezone.utc
REPO = os.path.expanduser('~/Ghemotoc/classics-bulk-dec'); PACKS = REPO + '/content/classics/bulk-2026-11'
RULES = {r['country_code']: r for r in csv.DictReader(open(REPO + '/scripts/classics/country-rules.csv', encoding='utf-8'))}
ALL = set(RULES)
US_T = {'US', 'AS', 'GU', 'MP', 'PR', 'UM', 'VI'}
def rows(pack): return [json.loads(l) for l in gzip.open(f'{PACKS}/works-{pack}.jsonl.gz', 'rt', encoding='utf-8')]
def opening_new(row):
    """A book not live before: countries outside F where it was not already free on 31 Dec 2026. In doubt: opening."""
    F = set(row['hidden_in_countries']); died = int(row['author_died']); pub = int(row['first_published'])
    assert not row.get('translator_name'), row['id']
    O = set()
    for c in ALL - F:
        if c in US_T:
            if pub >= 1931: O.add(c)       # 1931 books: 95 years end on 31 Dec 2026
            continue
        if c == 'JM' and died <= 1961: continue
        if died + int(RULES[c]['term_years']) >= 2026: O.add(c)
    return O
def stage(F, O, t): return sorted(F | (O & tztable.not_yet(t)))
