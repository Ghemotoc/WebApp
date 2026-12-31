"""Fetch three Wikisource works for decmissingf, one request at a time with 8 s between (Wikimedia rule)."""
import sys, os, time
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/classics-bulk-dec/scripts/classics/eu-download/tools'))
import wsview, wsfetch_eu
orig = wsview.view
def slow(host, title):
    time.sleep(6); return orig(host, title)
wsfetch_eu.view = slow
OUT = os.path.expanduser('~/Ghemotoc/dec-raw/missingbooks/ws')
for wid, host, title, author in [('de-dec-dom-karlos', 'de.wikisource.org', 'Dom Karlos', 'Friedrich Schiller'),
                                 ('cs-dec-matka-capek', 'cs.wikisource.org', 'Matka (Čapek)', 'Karel Čapek'),
                                 ('en-dec-the-single-hound', 'en.wikisource.org', 'The Single Hound', 'Emily Dickinson')]:
    wsfetch_eu.fetch(wid, host, title, OUT, author)
