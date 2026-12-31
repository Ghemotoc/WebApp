# খুকুমণির ছড়া: the scan pages (Page: namespace) the rhyme pages transclude, wikitext and proofread level, 50 a request, 8 s apart.
import json, os, time, urllib.parse, urllib.request
D = os.path.expanduser('~/Ghemotoc/dec-raw/bnrhymes/raw'); API = 'https://bn.wikisource.org/w/api.php'
IDX = 'খুকুমণির ছড়া - যোগীন্দ্রনাথ সরকার.pdf'
def get(params):
    params.update(format='json', maxlag='5')
    for i in range(6):
        req = urllib.request.Request(API, data=urllib.parse.urlencode(params).encode(), headers={'User-Agent': 'classics-text-checker/1.0'})  # POST: 50 long titles overflow a URL
        try:
            with urllib.request.urlopen(req, timeout=60) as r: d = json.load(r)
        except urllib.error.HTTPError as e:
            if e.code in (429, 503): time.sleep(60 * (i + 1)); continue
            raise
        if d.get('error', {}).get('code') == 'maxlag': time.sleep(30); continue
        return d
    raise SystemExit('gave up')
ns = get(dict(action='query', meta='siteinfo', siprop='namespaces'))['query']['namespaces']
page_ns = [k for k, v in ns.items() if v.get('canonical') == 'Page'][0]; time.sleep(8)
titles, cont = [], {}
while True:
    d = get(dict(action='query', list='allpages', apnamespace=page_ns, apprefix=IDX, aplimit='500', **cont))
    titles += [x['title'] for x in d['query']['allpages']]; time.sleep(8)
    if 'continue' not in d: break
    cont = {'apcontinue': d['continue']['apcontinue']}
print('scan pages', len(titles), flush=True)
out = {}
for i in range(0, len(titles), 50):
    d = get(dict(action='query', prop='revisions|proofread', rvprop='content|ids', rvslots='main', titles='|'.join(titles[i:i+50])))
    for p in d['query']['pages'].values():
        rv = p['revisions'][0]; out[p['title']] = {'revid': rv['revid'], 'level': (p.get('proofread') or {}).get('quality'), 'text': rv['slots']['main']['*']}
    print(i, len(out), flush=True); time.sleep(8)
json.dump(out, open(f'{D}/scan.json', 'w'), ensure_ascii=False)
print('ok', len(out))
