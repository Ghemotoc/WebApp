import csv, sys, os, re, json, collections
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/dec-raw/ddrun')); import merged
S = os.path.expanduser('~/Ghemotoc/classics-bulk-dec/scripts/classics/status/chapter-titles-speech-or-cut.tsv')
rows = [r for r in csv.DictReader(open(S, encoding='utf-8'), delimiter='\t') if r['kind'] in ('speaker name as title', 'speech')]
by = collections.defaultdict(list)
for r in rows: by[r['id']].append(r)
M = merged.merged([i for i, v in by.items() if len(v) >= 2])
PLAY = re.compile(r'(?m)^\W*(ACT|ACTE|ACTO|AKT|ATTO|AKTE|AKTUS|SCENE|SCÈNE|SCENA|ESCENA|SZENE|AUFTRITT|JORNADA|DRAMATIS PERSONAE|PERSONNAGES|PERSONAS|PERSONEN|PERSONAGGI)\b', re.I)
out = []
for i, v in by.items():
    if i not in M: continue
    ch = M[i]['chapters']; row = M[i]['row']
    marks = sum(len(PLAY.findall(c.get('body') or '')) for c in ch) + sum(1 for c in ch if PLAY.match(c.get('title') or ''))
    if marks < 3: continue
    out.append((i, row['title'], row.get('author_name') or row.get('author') or '', row['language'], len(ch), len(v), marks, ' | '.join(f"{r['chapter']} {r['chapter title'][:30]}" for r in v[:5])))
out.sort(key=lambda r: -r[5])
with open('plays.tsv', 'w', encoding='utf-8') as f:
    f.write('classic_id\ttitle\tauthor\tlanguage\tchapters\tchapters titled with a speaker or speech\tact or scene marks\texamples\n')
    for r in out: f.write('\t'.join(map(str, r)) + '\n')
for r in out: print('\t'.join(map(str, r))[:220])
