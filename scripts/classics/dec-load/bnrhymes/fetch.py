# খুকুমণির ছড়া: the 389 numbered rhyme pages of bn.wikisource, as wikitext, 50 a request, one request at a time, 8 s apart.
import json, os, time, urllib.parse, urllib.request
D = os.path.expanduser('~/Ghemotoc/dec-raw/bnrhymes/raw'); API = 'https://bn.wikisource.org/w/api.php'
def get(params):
    params.update(format='json', maxlag='5')
    for i in range(6):
        req = urllib.request.Request(API + '?' + urllib.parse.urlencode(params), headers={'User-Agent': 'classics-text-checker/1.0'})
        try:
            with urllib.request.urlopen(req, timeout=60) as r: d = json.load(r)
        except urllib.error.HTTPError as e:
            if e.code in (429, 503): time.sleep(60 * (i + 1)); continue
            raise
        if d.get('error', {}).get('code') == 'maxlag': time.sleep(30); continue
        return d
    raise SystemExit('gave up')
t = [x['title'] for x in get(dict(action='query', list='allpages', apprefix='খুকুমণির ছড়া', aplimit='500'))['query']['allpages']]
json.dump(t, open(f'{D}/titles.json', 'w'), ensure_ascii=False); time.sleep(8)
out = {}
for i in range(0, len(t), 50):
    d = get(dict(action='query', prop='revisions', rvprop='content|ids', rvslots='main', titles='|'.join(t[i:i+50])))
    for p in d['query']['pages'].values():
        rv = p['revisions'][0]; out[p['title']] = {'revid': rv['revid'], 'text': rv['slots']['main']['*']}
    print(i, len(out), flush=True); time.sleep(8)
json.dump(out, open(f'{D}/pages.json', 'w'), ensure_ascii=False)
print('ok', len(out))
