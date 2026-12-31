# declaurafix: two country corrections from Laura's answers (31 Dec 2026), flags only, text unchanged.
# 1. Khukumanir Chhara (Jogindranath Sarkar, died 1937, first printed in India 1899 in his lifetime): no restored
#    US copyright (India's 60 years after death had ended before 1996), so it opens in the US and its territories.
#    The preface by Ramendrasundar Trivedi (scan pages 4-14) is not in our text; no rhyme is signed by anybody else.
# 2. Sława (Janusz Korczak): counted from 1946 where the term is longer than 70 years; the US stays to the end of 2030
#    (the 1925 printing in the Korczak repository is page images only, so our text could not be compared).
import gzip, json, os, sys
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/dec-raw/repairs')); from latest import latest
OUT = 'content/classics/bulk-2026-11/works-declaurafix.jsonl.gz'
FIX = {
 'bn-dec-khukumanir-chhara': (['AQ', 'CI', 'ER', 'MX', 'SO', 'SS'], '2037: CI; 2038: AQ ER MX SO SS; US and its territories open (Laura, 31 Dec 2026: first printed in India in 1899 in the author\'s lifetime; India\'s term ended before 1996, so no US restoration)'),
 'pl-dec-sawa': (['AQ', 'AS', 'CI', 'ER', 'GU', 'MP', 'MX', 'PR', 'SO', 'SS', 'UM', 'US', 'VI'], '2046: CI; 2047: AQ ER MX SO SS; 2031: AS GU MP PR UM US VI (Laura, 31 Dec 2026: counted from 1946 where the term is longer than 70 years; the US to the end of 2030 unless our text matches a printing before 1931)'),
}
L = latest(list(FIX))
with gzip.open(OUT, 'wt', encoding='utf-8') as f:
    for i, (hid, ff) in FIX.items():
        r = L[i]
        f.write(json.dumps({'id': i, 'title': r['title'], 'author': r['author'], 'language': r['language'], 'source_url': r['source_url'],
                            'details_only': True, 'flags_only': True, 'chapters': [], 'hidden_in_countries': sorted(hid), 'free_from': ff}, ensure_ascii=False) + '\n')
print('rows', len(FIX))
