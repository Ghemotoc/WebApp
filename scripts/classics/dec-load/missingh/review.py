# decmissingh: my read-through verdicts, written after prep.sh (which rebuilds the work folder).
import json, os
W = os.path.expanduser('~/Ghemotoc/dec-raw/missingbooks2/work/works/decmissingh/_review.json')
R = "read: chapter starts and ends, front and back matter, every bracket and note"
V = {
 'en-dec-the-chinese-fairy-book': R + " (Wilhelm's own 'Note:' paragraphs stay; Martens's preface left out)",
 'en-dec-original-stories-from-real-life': R + " (Wollstonecraft's preface and her chapter summaries stay)",
 'en-dec-the-wouldbegoods': R + " (Nesbit's dedication and her notes in The Canterbury pilgrims stay)",
 'en-dec-the-new-treasure-seekers': R + " (Nesbit's dedication stays; the transcriber's notes left out)",
 'pl-dec-sad-ozyrysa': R + " (the licence line left out)",
 'uk-dec-725ad1a4b7': R + " (her own date at the end stays)",
 'pl-dec-sawa': R + " (the 1935 contents page and the whole-text page left out)",
 'it-dec-i-pitocchi-fortunati': R, 'it-dec-il-mostro-turchino': R + " (a broken speaker template turned into the speaker's name)",
 'it-dec-laugellino-belverde': R + " (Gozzi's own stage notes stay)", 'it-dec-zeim-re-de-genj': R,
 'en-dec-fairy-tales-and-folk-lore-of-new-zealand-and-the-south-seas': R + " (Tregear's word lists stay; The Flower of Lanai and The Stolen Wife left out, a scan page is missing)",
 'pt-dec-contos-populares-portuguezes': R + " (Coelho's preface, his place notes and his one bracket stay)",
 'it-dec-versi-editi-ed-inediti': R + " (printer's notice, editor's preface and list of editions left out; Giusti's letters and dedications stay)",
}
json.dump({k: {'verdict': 'ok', 'why': v} for k, v in V.items()}, open(W, 'w'), ensure_ascii=False, indent=1)
print(len(V))
