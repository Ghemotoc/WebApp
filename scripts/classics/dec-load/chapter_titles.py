"""Chapter-title check (coordinator, 27 Dec 2026 02:31 UTC, big-names review).

A chapter title is weak when it is not the work's own division:
  - "Text…" (the builder's stand-in for a book without headings);
  - a word such as Footnotes, Notes, Contents (Tartalom, Innehåll, Inhalt, Table, Índice, Cuprins…);
  - a printer's or publisher's line (NYOMDA, TYPOGRAPHIA, IMPRIMERIE, VERLAG, BUCH-GEMEINSCHAFT…);
  - an end word alone (FIN, FIM, ENDE, END, THE END, SFÂRȘIT, KONIEC);
  - the marks "_", "=", "<1>", "[1]", "#" inside the title;
  - a letter's opening line ("MY DEAR MR. HARDING,", "MY LORD,--") or any title ending in a comma
    (a salutation, or a long title cut short);
  - dots or dashes only; a publisher's advertisement (a price); a contents line with a page number.
A book is weak when any chapter title is weak, or when more than half of its chapters are a
size cut ("… (part N)") of fewer real titles: such a book needs chapters rebuilt from its headings.
Usage: python3 chapter_titles.py <pack.jsonl.gz> ...   prints one line per weak book."""
import gzip, json, re, sys

TEXT = re.compile(r'^\s*text\b', re.I)
WORDS = re.compile(r'^\W*(foot ?notes?|notes?|endnotes|contents|table( des matières)?|table of contents|index|'
                   r'tartalom|tartalomjegyzék|innehåll|inhalt|inhaltsverzeichnis|índice|indice|sumário|sommaire|'
                   r'cuprins|indholdsfortegnelse|innhold|inhoud|spis treści|содержание|оглавление|目次|目录)\W*$', re.I)
PRINTER = re.compile(r'(nyomd|typograph|tipograf|imprimerie|imprenta|druck(erei)?\b|verlag|buch-?gemeinsch|'
                     r'librair|printed by|printing|press\b.*\d{4}|editora|editorial\b|tipografia|könyvnyomda|'
                     r'boktryckeri|bogtrykkeri|stamperia|rue [a-z]+,? \d|\bdepositad)', re.I)
END = re.compile(r'^\W*(f\s*i\s*n|f\s*i\s*m|e\s*n\s*d\s*e|the end|end|sfârșit|sfîrșit|koniec|vége|slut|конец|完)\W*$', re.I)
MARKS = re.compile(r'(?:^|[^\w])_|_(?:$|[^\w])|=\S|\S=|<\d+>|&lt;\d+&gt;|\[\d+\]|#')
SALUT = re.compile(r'(?i)^\W*((my|mon|ma|mein|meine|mi)\s+)?(dear|dearest|cher|chère|lieber|liebe|querid[oa])\b|,\s*(--|—)?\s*$')
DOTS = re.compile(r'^[\W_]*$')
ADVERT = re.compile(r'(?i)\b(precio|prix|preis|price)\b\s*:?\s*[\d$£€]|\bptas\.?$|\bfin de la table\b')
RANGE = re.compile(r'^[\dIVXLCivxlc.\s]+\s+–\s+[\dIVXLCivxlc.\s]+$')
PART = re.compile(r'^(.*?)\s*\((?:part|parte|partie|teil|del|deel|część|rész|часть|partea|osa|parte)\s*\d+\)\s*$', re.I)


def weak_title(title):
    t = (title or '').strip()
    if not t: return 'empty title'
    if TEXT.match(t): return 'stand-in title "Text"'
    base = PART.match(t).group(1) if PART.match(t) else t
    if WORDS.match(base): return 'notes or contents as a chapter'
    if END.match(base): return 'end word as a chapter'
    if PRINTER.search(base): return 'printer or publisher line'
    if MARKS.search(base): return 'marks in the title'
    if RANGE.match(base): return 'a range of bare numbers as a title'
    if DOTS.match(base): return 'dots or dashes only'
    if ADVERT.search(base): return 'advertisement or contents line'
    if SALUT.search(base): return 'letter opening or a title cut short'
    return None


def book_faults(row):
    chapters = row.get('chapters') or []
    faults = {}
    for c in chapters:
        w = weak_title(c.get('title'))
        if w: faults.setdefault(w, 0); faults[w] += 1
    parts = [PART.match(c.get('title') or '') for c in chapters]
    cut = sum(1 for p in parts if p)
    if chapters and cut > len(chapters) / 2 and len(chapters) >= 3:
        bases = {p.group(1) for p in parts if p}
        faults[f'mostly size cuts ({cut} of {len(chapters)} chapters from {len(bases)} titles)'] = cut
    return faults


if __name__ == '__main__':
    for path in sys.argv[1:]:
        for line in gzip.open(path, 'rt', encoding='utf-8'):
            row = json.loads(line)
            if not row.get('chapters'): continue
            f = book_faults(row)
            if f: print(row['id'], row.get('language'), row.get('title'), len(row['chapters']), '; '.join(f'{k} ({v})' for k, v in f.items()), sep='\t')
