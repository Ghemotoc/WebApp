"""Fetch the group 2 Wikisource works, one request at a time with pauses (Wikimedia rule)."""
import sys, os, time
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/classics-bulk-dec/scripts/classics/eu-download/tools'))
import wsview, wsfetch_eu
orig = wsview.view
def slow(host, title):
    time.sleep(6); return orig(host, title)
wsfetch_eu.view = slow
OUT = os.path.expanduser('~/Ghemotoc/dec-raw/missingbooks2/ws')
for wid, host, title, author in [
        ('pl-dec-sad-ozyrysa', 'pl.wikisource.org', 'Sąd Ozyrysa (1912)', 'Henryk Sienkiewicz'),
        ('uk-dec-725ad1a4b7', 'uk.wikisource.org', 'Думи і мрії/Давня казка', 'Lesya Ukrainka'),
        ('pl-dec-sawa', 'pl.wikisource.org', 'Sława (Korczak)', 'Janusz Korczak'),
        ('it-dec-i-pitocchi-fortunati', 'it.wikisource.org', 'I Pitocchi Fortunati', 'Carlo Gozzi'),
        ('it-dec-il-mostro-turchino', 'it.wikisource.org', 'Il Mostro Turchino', 'Carlo Gozzi'),
        ('it-dec-laugellino-belverde', 'it.wikisource.org', "L'Augellino Belverde", 'Carlo Gozzi'),
        ('it-dec-zeim-re-de-genj', 'it.wikisource.org', "Zeim Re de' Genj", 'Carlo Gozzi'),
        ('en-dec-fairy-tales-and-folk-lore-of-new-zealand-and-the-south-seas', 'en.wikisource.org', 'Fairy Tales and Folk-Lore of New Zealand and the South Seas', 'Edward Tregear'),
        ('it-the-life-of-vittorio-alfieri', 'it.wikisource.org', 'Vita (Alfieri, 1804)', 'Vittorio Alfieri'),
        ('rom116', 'pt.wikisource.org', 'Contos Populares Portuguezes', 'Adolfo Coelho'),
        ('bn-khukumanir-chhara', 'bn.wikisource.org', 'খুকুমণির ছড়া', 'Jogindranath Sarkar'),
        ('it-poems-856', 'it.wikisource.org', 'Versi editi ed inediti di Giuseppe Giusti', 'Giuseppe Giusti')]:
    if os.path.exists(f'{OUT}/{wid}.json'): continue
    try:
        wsfetch_eu.fetch(wid, host, title, OUT, author); print('ok', wid, flush=True)
    except Exception as e:
        print('FAIL', wid, e, flush=True)
