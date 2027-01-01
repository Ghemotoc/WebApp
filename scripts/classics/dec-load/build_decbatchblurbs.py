# decbatchblurbs: one plain sentence at the end of the blurb where a real introduction, commentary or set of notes
# by an editor or translator is left out of our text. Not for contents lists, adverts or publisher's pages.
# Details only (found by id); no chapter is touched. The sentence is in the blurb's language; no blurb is cut.
# Coordinator 1 Jan 2027 09:40 UTC; Robert's yes 09:43:58 UTC.
# Usage: build_decbatchblurbs.py <blurb-kinds.tsv> <out dir for the table>
import csv, gzip, json, os, re, sys
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/dec-raw/ddrun')); import merged
R = os.path.expanduser('~/Ghemotoc/classics-bulk-dec'); B = f'{R}/content/classics/bulk-2026-11'
KINDS, OUT = sys.argv[1:3]
PACK = 'decbatchblurbs'
LIMIT = 300
SAY = {
    'en': {'introduction': "The editor's introduction is not included here.", 'notes': "The editor's notes are not included here.",
           'both': "The editor's introduction and notes are not included here."},
    'fr': {'introduction': "L'introduction de l'éditeur n'est pas reprise ici.", 'notes': "Les notes de l'éditeur ne sont pas reprises ici.",
           'both': "L'introduction et les notes de l'éditeur ne sont pas reprises ici."},
    'de': {'introduction': 'Die Einleitung des Herausgebers ist hier nicht enthalten.', 'notes': 'Die Anmerkungen des Herausgebers sind hier nicht enthalten.',
           'both': 'Die Einleitung und die Anmerkungen des Herausgebers sind hier nicht enthalten.'},
    'es': {'introduction': 'La introducción del editor no se incluye aquí.', 'notes': 'Las notas del editor no se incluyen aquí.',
           'both': 'La introducción y las notas del editor no se incluyen aquí.'},
    'it': {'introduction': "L'introduzione del curatore non è inclusa qui.", 'notes': 'Le note del curatore non sono incluse qui.',
           'both': "L'introduzione e le note del curatore non sono incluse qui."},
    'nl': {'introduction': 'De inleiding van de bezorger is hier niet opgenomen.', 'notes': 'De aantekeningen van de bezorger zijn hier niet opgenomen.',
           'both': 'De inleiding en de aantekeningen van de bezorger zijn hier niet opgenomen.'},
    'pt': {'introduction': 'A introdução do editor não está incluída aqui.', 'notes': 'As notas do editor não estão incluídas aqui.',
           'both': 'A introdução e as notas do editor não estão incluídas aqui.'},
    'sv': {'introduction': 'Utgivarens inledning finns inte med här.', 'notes': 'Utgivarens kommentarer finns inte med här.',
           'both': 'Utgivarens inledning och kommentarer finns inte med här.'},
    'fi': {'introduction': 'Toimittajan johdanto ei ole mukana tässä.', 'notes': 'Toimittajan huomautukset eivät ole mukana tässä.',
           'both': 'Toimittajan johdanto ja huomautukset eivät ole mukana tässä.'},
    'hu': {'introduction': 'A szerkesztő bevezetője itt nem szerepel.', 'notes': 'A szerkesztő jegyzetei itt nem szerepelnek.',
           'both': 'A szerkesztő bevezetője és jegyzetei itt nem szerepelnek.'},
}
WORDS = {'en': 'the and of is in with his her', 'fr': 'le la les et des est une dans', 'de': 'der die und das ist mit ein eine',
         'es': 'el la los las y de que una', 'it': 'il la le e di che una del', 'nl': 'de het een en van is met zijn',
         'pt': 'o a os as e de que uma', 'sv': 'och en ett som är av på med', 'fi': 'ja on joka hän sekä kun se ovat',
         'hu': 'a az és egy hogy is meg nem'}

def lang_of(blurb, language):
    """The blurb's own language, by its commonest small words; the book's language settles a near tie."""
    w = re.findall(r"\w+", (blurb or '').lower())
    score = {c: sum(w.count(x) for x in WORDS[c].split()) for c in WORDS}
    book = [c for c in re.split(r'[;,\s]+', language or '') if c in SAY]
    best = max(score, key=lambda c: (score[c], c in book))
    if book:  # the book's own language wins unless another has clearly more small words (Télémaque read as Spanish)
        own = max(book, key=lambda c: score[c])
        if score[own] >= 2 and 2 * score[own] >= score[best]: return own
    return best if score[best] >= 2 else None

# the coordinator, 1 Jan 2027 10:42 UTC: the sentence must be true for each single book, so each row needs the
# source's own heading that shows it (an introduction, notes, who wrote it); no heading, no sentence. A translator who
# wrote it gets the translator's wording; a blurb that would pass 300 signs gets the short "Without …" form.
ROLE = {'en': ("the editor's", "the translator's"), 'fr': ("de l'éditeur", 'du traducteur'), 'de': ('des Herausgebers', 'des Übersetzers'),
        'es': ('del editor', 'del traductor'), 'it': ('del curatore', 'del traduttore'), 'nl': ('van de bezorger', 'van de vertaler'),
        'pt': ('do editor', 'do tradutor'), 'sv': ('utgivarens', 'översättarens'), 'fi': ('toimittajan', 'suomentajan'),
        'hu': ('a szerkesztő', 'a fordító')}
LONG = {'en': ("{R} introduction is not included here.", "{R} notes are not included here.", "{R} introduction and notes are not included here."),
        'fr': ("L'introduction {r} n'est pas reprise ici.", "Les notes {r} ne sont pas reprises ici.", "L'introduction et les notes {r} ne sont pas reprises ici."),
        'de': ('Die Einleitung {r} ist hier nicht enthalten.', 'Die Anmerkungen {r} sind hier nicht enthalten.', 'Die Einleitung und die Anmerkungen {r} sind hier nicht enthalten.'),
        'es': ('La introducción {r} no se incluye aquí.', 'Las notas {r} no se incluyen aquí.', 'La introducción y las notas {r} no se incluyen aquí.'),
        'it': ("L'introduzione {r} non è inclusa qui.", 'Le note {r} non sono incluse qui.', "L'introduzione e le note {r} non sono incluse qui."),
        'nl': ('De inleiding {r} is hier niet opgenomen.', 'De aantekeningen {r} zijn hier niet opgenomen.', 'De inleiding en de aantekeningen {r} zijn hier niet opgenomen.'),
        'pt': ('A introdução {r} não está incluída aqui.', 'As notas {r} não estão incluídas aqui.', 'A introdução e as notas {r} não estão incluídas aqui.'),
        'sv': ('{R} inledning finns inte med här.', '{R} kommentarer finns inte med här.', '{R} inledning och kommentarer finns inte med här.'),
        'fi': ('{R} johdanto ei ole mukana tässä.', '{R} huomautukset eivät ole mukana tässä.', '{R} johdanto ja huomautukset eivät ole mukana tässä.'),
        'hu': ('{R} bevezetője itt nem szerepel.', '{R} jegyzetei itt nem szerepelnek.', '{R} bevezetője és jegyzetei itt nem szerepelnek.')}
SHORT = {'en': ("Without {r} introduction.", "Without {r} notes.", "Without {r} introduction and notes."),
         'fr': ("Sans l'introduction {r}.", 'Sans les notes {r}.', "Sans l'introduction ni les notes {r}."),
         'de': ('Ohne die Einleitung {r}.', 'Ohne die Anmerkungen {r}.', 'Ohne Einleitung und Anmerkungen {r}.'),
         'es': ('Sin la introducción {r}.', 'Sin las notas {r}.', 'Sin la introducción ni las notas {r}.'),
         'it': ("Senza l'introduzione {r}.", 'Senza le note {r}.', "Senza l'introduzione e le note {r}."),
         'nl': ('Zonder de inleiding {r}.', 'Zonder de aantekeningen {r}.', 'Zonder de inleiding en de aantekeningen {r}.'),
         'pt': ('Sem a introdução {r}.', 'Sem as notas {r}.', 'Sem a introdução e as notas {r}.'),
         'sv': ('Utan {r} inledning.', 'Utan {r} kommentarer.', 'Utan {r} inledning och kommentarer.'),
         'fi': ('Ilman {r} johdantoa.', 'Ilman {r} huomautuksia.', 'Ilman {r} johdantoa ja huomautuksia.'),
         'hu': ('{R} bevezetője nélkül.', '{R} jegyzetei nélkül.', '{R} bevezetője és jegyzetei nélkül.')}
# the coordinator, 1 Jan 2027 11:16 UTC: where the writer is neither the editor nor the translator, the writer's name as
# the source prints it ("The introduction by G. K. Chesterton is not included here.")
NAMED = {'en': ('The introduction by {n} is not included here.', 'The notes by {n} are not included here.', 'The introduction and notes by {n} are not included here.'),
         'fr': ("L'introduction de {n} n'est pas reprise ici.", 'Les notes de {n} ne sont pas reprises ici.', "L'introduction et les notes de {n} ne sont pas reprises ici."),
         'de': ('Die Einleitung von {n} ist hier nicht enthalten.', 'Die Anmerkungen von {n} sind hier nicht enthalten.', 'Die Einleitung und die Anmerkungen von {n} sind hier nicht enthalten.'),
         'es': ('La introducción de {n} no se incluye aquí.', 'Las notas de {n} no se incluyen aquí.', 'La introducción y las notas de {n} no se incluyen aquí.'),
         'it': ("L'introduzione di {n} non è inclusa qui.", 'Le note di {n} non sono incluse qui.', "L'introduzione e le note di {n} non sono incluse qui."),
         'nl': ('De inleiding van {n} is hier niet opgenomen.', 'De aantekeningen van {n} zijn hier niet opgenomen.', 'De inleiding en de aantekeningen van {n} zijn hier niet opgenomen.'),
         'pt': ('A introdução de {n} não está incluída aqui.', 'As notas de {n} não estão incluídas aqui.', 'A introdução e as notas de {n} não estão incluídas aqui.'),
         'sv': ('Inledningen av {n} finns inte med här.', 'Kommentarerna av {n} finns inte med här.', 'Inledningen och kommentarerna av {n} finns inte med här.'),
         'hu': ('{n} bevezetője itt nem szerepel.', '{n} jegyzetei itt nem szerepelnek.', '{n} bevezetője és jegyzetei itt nem szerepelnek.')}
NAMED_SHORT = {'en': ('Without the introduction by {n}.', 'Without the notes by {n}.', 'Without the introduction and notes by {n}.')}
def sentence(code, kind, who, short=False):
    k = ('introduction', 'notes', 'both').index(kind)
    if who.startswith('named:'):
        n = who[6:]
        t = (NAMED_SHORT if short and code in NAMED_SHORT else NAMED)[code][k]
        return t.replace('{n}', n)
    r = ROLE[code][who == 'translator']
    t = (SHORT if short else LONG)[code][('introduction', 'notes', 'both').index(kind)]
    return t.replace('{R}', r[0].upper() + r[1:]).replace('{r}', r)

PROOF = os.path.expanduser('~/Ghemotoc/dec-raw/authorown/proof.tsv')
# a heading proves an introduction by someone else only when it says so: an introduction, an editor's or
# translator's piece, a notice, memoir or essay; a bare "Preface" or "Vorwort" may be the author's own, so it needs a writer line
OTHERS = re.compile(r"(?i)nachwort|postface|afterword|introduc|einleitung|inleiding|introduzione|johdanto|bevezet|inledning|editor|éditeur|herausgeber|bezorger|"
                    r"curatore|toimittaja|szerkesztő|utgivare|translator|traducteur|übersetzer|vertaler|traductor|traduttore|tradutor|"
                    r"suomentaja|fordító|översättar|notice|notizia|memoir|life of|vie de|leben|essay|étude|estudio|saggio|studie|appreciation")
TRANS = re.compile(r"(?i)translator|traducteur|übersetzer|vertaler|traductor|traduttore|tradutor|suomentaja|fordító|översättar|translated by|traduit|übersetzt|vertaald|tradotto|traducido")
OWN = re.compile(r"(?i)author'?s|de l'auteur|des verfassers|des autors|del autor|dell'autore|van den schrijver|van de schrijver|författarens|tekijän|a szerző")

NOTBY = re.compile(r"(?i)print|publish|sold|illustrat|verlag|drawings|engrav|translated by|traducid|übersetzt|traduit")
def proofs(rows_of):
    """id -> {'introduction': (heading, writer line), 'notes': (...)} from the proof scan, only runs whose heading shows
    it. A bare heading ("PREFACE", "VORWORT", "NOTE") counts only with a line that names its writer ("With a Preface by
    …", "Prefatory note by …") who is not the author, or names the book's own translator."""
    P = {}
    for r in csv.DictReader(open(PROOF, encoding='utf-8'), delimiter='\t'):
        h, w = r['heading'].strip(), r['writer'].strip()
        if not h or OWN.search(h): continue  # the author's own preface is never an editor's introduction
        row = rows_of.get(r['id']) or {}
        au = (row.get('author') or '').split()
        tr = (row.get('translator_name') or row.get('translator') or '').split()
        named = lambda x, n: bool(n) and re.search(rf"(?i)\b{re.escape(n[-1])}\b", x)
        if r['kind'] == 'introduction' and not OTHERS.search(h):
            line = h if re.search(r'(?i)\bby\b', h) else w
            by_other = (re.search(r'(?i)(preface|foreword|note|introduction|vorwort|préface|prefacio|nachwort)\W+(\w+\W+){0,3}by\b', line)
                        and not NOTBY.search(line) and not named(line, au))
            by_translator = named(line, tr) and not named(line, au) and not NOTBY.search(line)
            if not (by_other or by_translator): continue
            if by_translator: h = h + ' (the translator, ' + ' '.join(tr) + ')'
        if re.search(r'\d+\s*$', h): continue  # a line of a contents list, not a heading
        who = writer_of(r['id'], r['kind'], h, au, tr)
        if not who: continue  # nothing in the source says who wrote it
        P.setdefault(r['id'], {}).setdefault(r['kind'], (h, who[1], who[0]))
    return P

PG = os.path.expanduser('~/Ghemotoc/dec-raw/raw/pg')
ST = {r['classic_id']: r for r in csv.DictReader(open(f'{R}/scripts/classics/status/classics-status.csv', encoding='utf-8'))}
BYLINE = re.compile(r"(?i:\b(introduc\w*|preface|foreword|prefatory \w+|notes?|edited|translated|rendered|einleitung|anmerkungen|"
                    r"herausgegeben|übersetzt|übertragen|inleiding|aanteekeningen|aantekeningen|vertaald|bewerkt|introduction|notice|"
                    r"notes|publiée?s?|traduit\w*|traduc\w+|edición|prólogo|notas|introduzione|note|tradott\w*|johdanto|suomentanut|"
                    r"suomennos|toimittanut|bevezet\w*|fordította|jegyzet\w*)\b[^.\n]{0,80}?\b(by|par|von|door|di|por|af|av|de)\b)[ \t_]+"
                    r"((?:(?:Rev|Dr|Prof|Professor|Sir|Mr|Mrs|Miss|M|REV|DR|PROF|PROFESSOR|SIR|MR|MRS|MISS)\.?[ \t]+)*[A-ZÀ-Ý][\w'’-]*\.?(?:[ \t]+(?:[A-ZÀ-Ý][\w'’-]*\.?|de|van|von|der|la|le)){0,4})")
EDITWORD = re.compile(r"(?i)\b(edited|herausgegeben|bewerkt|toimittanut|edición|publiée?s?|bezorgd)\b")
FI = re.compile(r"(?i)^\s*(suomentanut|suomentaja|toimittanut|fordította|bevezetéssel ellátta)\s*:?\s*([A-ZÀ-Ý][\w.'’ -]{2,40})$")
_front = {}
def front(i):
    if i in _front: return _front[i]
    url = (ST.get(i) or {}).get('source_url', '')
    n = re.findall(r'gutenberg\.org/(?:ebooks|files|cache/epub)/(\d+)', url)
    t = ''
    if n and os.path.exists(f'{PG}/{n[0]}.txt'):
        src = open(f'{PG}/{n[0]}.txt', encoding='utf-8', errors='replace').read()
        m = re.search(r'\*\*\* ?START OF[^\n]*\n', src); src = src[m.end():] if m else src
        lines = [l.strip() for l in src.split('\n') if l.strip()][:90]
        t = '\n'.join(lines)
    _front[i] = t; return t
JUNK = re.compile(r"(?:[ \t]+(?:THE|The|PUBLISHERS|Publishers|LONDON|London|NEW|New|YORK|York|DENT|Contents|CONTENTS|AND|And|WITH|With|Instructions|G\.|P\.|Putnam[’']s|PARIS|Paris|LIBRAIRIE|HODDER|I\.|GOD))+$")
def clean(name):
    name = name.strip(' _.,;')
    while True:
        m = JUNK.search(name)
        if not m: break
        name = name[:m.start()].rstrip(' _.,;')
    return name + ('.' if re.search(r'\b[A-Z]$', name) else '')
def role(name, au, tr, called_editor=False):
    last = name.split()[-1].strip('.,').lower() if name.split() else ''
    if not last or len(last) < 3: return ''
    if au and last == au[-1].strip('.,').lower(): return ''   # the author's own
    if tr and last == tr[-1].strip('.,').lower(): return 'translator'
    if called_editor: return 'editor'
    n = re.sub(r'^(?:THE|The)[ \t]+', '', clean(name))
    if n == 'RIGHT HON': n = 'the Earl of Shaftesbury'  # the title page: "INTRODUCTION BY THE RIGHT HON. / THE EARL OF SHAFTESBURY, K.G."
    if n.isupper():  # normal capitals (the coordinator, 11:30 UTC): CHARLES DICKENS -> Charles Dickens, REV. G. MARGOLIOUTH -> G. Margoliouth
        n = re.sub(r'^REV\.?[ \t]+', '', n)
        n = ' '.join(w if re.fullmatch(r'[A-Z]\.', w) else w[:1] + w[1:].lower() for w in n.split())
    # a title without the name ("THE RIGHT HON", "HIS GRACE") does not say who wrote it
    if re.match(r'(?i)(right hon|his grace|his eminence|lord|earl)\b', n) and 'Shaftesbury' not in n or len(n.split()) < 2: return ''
    n = {'Robert D. Richardson': 'Robert D. Richardson, Jr.'}.get(n, n)  # as the title page prints it
    return 'named:' + n
def writer_of(i, kind, head, au, tr):
    """('editor' | 'translator' | 'named:<name>', evidence) where the source itself names who wrote this piece, else ''."""
    if TRANS.search(head): return ('translator', head)
    if re.search(r"(?i)\beditor'?s\b|herausgeber|éditeur|bezorger|curatore|toimittajan|szerkesztő", head): return ('editor', head)
    m = re.search(r"(?i:\b(?:by|par|von|door|di|por))[ \t]+((?:(?:Rev|Dr|Prof|Sir|Mr|REV|DR|PROF|SIR|MR)\.?[ \t]+)*[A-ZÀ-Ý][\w'’-]*\.?(?:[ \t]+[A-ZÀ-Ý][\w'’-]*\.?){0,3})", head)
    if m: return (role(m.group(1), au, tr), head) if role(m.group(1), au, tr) else ''
    t = front(i)
    want = r'introduc|preface|foreword|prefatory|einleitung|inleiding|notice|prólogo|introduzione|johdanto|bevezet' if kind == 'introduction' \
        else r'notes?|anmerkungen|aanteekeningen|aantekeningen|notas|note|jegyzet'
    for m in BYLINE.finditer(t):
        if re.match(rf'(?i){want}', m.group(1)) or re.search(rf'(?i){want}', m.group(0).split(m.group(2))[0]):
            r_ = role(m.group(3), au, tr, bool(EDITWORD.search(m.group(0))))
            if r_: return (r_, m.group(0)[:120])
    return ''

# read by hand on 1 Jan 2027: the line found does not prove who wrote the piece, so no sentence
HELD = {'comic-tragedies': 'the foreword is by Meg, one of the two authors',
        'notes-on-the-new-testament-explanatory': 'the heading found is a reference in a note',
        'the-causes-of-the-corruption-of-the-tr': 'no line names the writer', 'the-eleven-comedies': 'the heading found is a note',
        'the-essays-of-adam-smith': 'no line names the writer', 'the-guide-for-the-perplexed': 'no line names the writer',
        'the-life-and-legends-of-saint-francis-': 'the line found is the author\'s preface', 'reina-valera-new-testament-of-the-bibl': 'unclear',
        'philosophumena-or-the-refutation-of-al': 'the line found is inside the text', 'humes-political-discourses': 'the notes may be Hume\'s own',
        'theocritus-bion-and-moschus-rendered-i': 'the Life may be the translated ancient Life', 'bewicks-select-fables-of-sop-and-other': 'the Life may be part of the book',
        'the-lyrical-dramas-of-aeschylus-transl': 'the Life may be the translator\'s', 'god-and-the-state': 'two editors, not one',
        'tyll-ulenspiegel-und-lamm-goedzak': 'it is an afterword; there is no wording for one'}
def main():
    ids = sorted({r['id'] for r in csv.DictReader(open(PROOF, encoding='utf-8'), delimiter='\t')})
    M0 = merged.merged(ids)
    P = proofs({i: (M0[i].get('row') or {}) for i in ids})
    M = M0
    rows, table, left = [], [], []
    seen = {r['id'] for r in csv.DictReader(open(KINDS, encoding='utf-8'), delimiter='\t')}
    for i in sorted(seen - set(P)): left.append((i, 'no heading in the source shows an introduction or notes by someone else'))
    for i, pr in sorted(P.items()):
        held = next((v for k, v in HELD.items() if k in i), None)
        if held: left.append((i, 'held: ' + held)); continue
        o = M[i]; row = o['row']
        if not row or o.get('gone') or not o['chapters']: left.append((i, 'not live')); continue
        if row.get('hidden_in_countries'): left.append((i, 'hidden somewhere')); continue
        code = lang_of(row.get('blurb'), row.get('language'))
        if not code: left.append((i, f"no sentence yet for language {row.get('language')}")); continue
        kind = 'both' if len(pr) == 2 else next(iter(pr))
        # who wrote it, from the headings (a title page's "Translated by" line says nothing about the preface)
        roles = {x[2] for x in pr.values()}
        who = next(iter(roles)) if len(roles) == 1 else ''
        if not who: left.append((i, 'introduction and notes by different people')); continue
        blurb = (row.get('blurb') or '').rstrip()
        if re.search(r"(?i)not included|n'est pas reprise|no se incluye|nicht enthalten|non è inclus|niet opgenomen|\bwithout the editor", blurb):
            left.append((i, 'the blurb says it already')); continue
        new = (blurb + ' ' + sentence(code, kind, who)).strip()
        if len(new) > LIMIT: new = (blurb + ' ' + sentence(code, kind, who, short=True)).strip()
        if len(new) > LIMIT: left.append((i, f'would pass {LIMIT} signs even short ({len(new)})')); continue
        r = {k: v for k, v in row.items() if not k.startswith(('_', 'patch')) and not k.endswith(('_from', '_to'))
             and k != 'hidden_in_countries'}
        r.update(blurb=new, details_only=True, chapters=[])
        rows.append(r)
        table.append(dict(id=i, title=row['title'], language=code, kind=kind, who=who,
                          proof={k: dict(heading=h, writer=w) for k, (h, w, _) in pr.items()}, blurb=new))
    # the coordinator, 1 Jan 2027 10:36 UTC: Bossuet's edition ends with sermons by other preachers, left out
    EXTRA = {'fr-dec-oraisons-funebres': ("Les sermons d'autres prédicateurs qui terminent cette édition ne sont pas repris ici.",
                                          'BOURDALOUE | FLÉCHIER | MASSILLON | LACORDAIRE (source 77452)')}
    for i, (say, head) in EXTRA.items():
        row = merged.merged([i])[i]['row']
        new = ((row.get('blurb') or '').rstrip() + ' ' + say).strip()
        if len(new) > LIMIT:
            left[:] = [x for x in left if x[0] != i] + [(i, f'the other preachers sentence would pass {LIMIT} signs ({len(new)}); the blurb is 282 already')]; continue
        r = {k: v for k, v in row.items() if not k.startswith(('_', 'patch')) and not k.endswith(('_from', '_to'))
             and k != 'hidden_in_countries'}
        r.update(blurb=new, details_only=True, chapters=[]); rows.append(r)
        left[:] = [x for x in left if x[0] != i]
        table.append(dict(id=i, title=row['title'], language='fr', kind='other preachers', who='other authors',
                          proof={'sermons': dict(heading=head, writer='')}, blurb=new))
    with gzip.open(f'{B}/works-{PACK}.jsonl.gz', 'wt', encoding='utf-8') as f:
        for r in rows: f.write(json.dumps(r, ensure_ascii=False) + '\n')
    os.makedirs(OUT, exist_ok=True)
    json.dump(dict(books=table, left=left), open(f'{OUT}/{PACK}-table.json', 'w'), ensure_ascii=False, indent=1)
    print(len(rows), 'blurbs get the sentence;', len(left), 'left out')

main()
