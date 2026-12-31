"""Missing books group 2, the Wikisource ones (coordinator 31 Dec 2026 18:58 and 20:00 UTC). Every word kept comes from the source page.
Writes g6.json (chapters), b6.json (details for make4.py) and ws/<id>.txt (the source text the word check reads)."""
import sys, os, json, re
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/classics-bulk-dec/scripts/classics/eu-download/tools'))
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/dec-raw/missingbooks'))
sys.path.insert(0, os.path.expanduser('~/Ghemotoc/classics-bulk-dec/scripts/classics/dec-load'))
import convert_ws, build
D = os.path.expanduser('~/Ghemotoc/dec-raw/missingbooks2')
C, B = {}, {}
LIC = re.compile(r'\n+(\* \* \*\n+)?\*Tekst jest \*\*własnością publiczną\*\*.*$', re.S)
def src(i, title):
    r = json.load(open(f'{D}/ws/{i}.json'))
    ch = [list(c[:2]) for c in convert_ws.convert(r, title)]
    open(f'{D}/ws/{i}.txt', 'w').write('\n\n'.join(t + '\n\n' + b for t, b in ch))
    url = f"https://{r['host']}/w/index.php?oldid={r['revid']}"
    return r, ch, url
def have(i): return os.path.exists(f'{D}/ws/{i}.json')
WS = {'pl': 'Wikisource, CC BY-SA 4.0; formatowanie dostosowane', 'uk': 'Вікіджерела, CC BY-SA 4.0; форматування змінено',
      'it': 'Wikisource, CC BY-SA 4.0; formattazione adattata', 'pt': 'Wikisource, CC BY-SA 4.0; formatação adaptada',
      'en': 'Wikisource, CC BY-SA 4.0; formatting adapted', 'bn': 'উইকিসংকলন, CC BY-SA 4.0; বিন্যাস পরিবর্তিত'}
# Sąd Ozyrysa (Sienkiewicz; the 1912 printing): the story; its heading line and the page's licence line go.
if have('pl-dec-sad-ozyrysa'):
    r, ch, url = src('pl-dec-sad-ozyrysa', 'Sąd Ozyrysa'); body = LIC.sub('', ch[0][1]); body = re.sub(r'^SĄD OZYRYSA\n\n', '', body)
    C['pl-dec-sad-ozyrysa'] = [['Sąd Ozyrysa', body]]
    B['pl-dec-sad-ozyrysa'] = ('Sąd Ozyrysa', 'Henryk Sienkiewicz', [1916], 1912, ('ws', r['host'], url, f'{D}/ws/pl-dec-sad-ozyrysa.txt', r['title']), 1912, 'short_story', '13_plus',
        ['satire', 'short_stories'], ['power', 'politics', 'death', 'humour'],
        'Kiedy umiera Psunabudes, wielki minister faraona, Głupota i Mądrość kłócą się przed Ozyrysem, która z nich ma prawo do jego duszy. Satyryczna przypowieść Henryka Sienkiewicza o władzy i karierze.', 'pl', WS['pl'])
# Давня казка (Lesya Ukrainka, 1893, in Думи і мрії): the poem; its heading line and the star line under it go; her date stays.
if have('uk-dec-725ad1a4b7'):
    r, ch, url = src('uk-dec-725ad1a4b7', 'Давня казка'); body = re.sub(r'^ДАВНЯ КАЗКА\.\n\n\* \* \*\n\n', '', ch[0][1])
    C['uk-dec-725ad1a4b7'] = [['Давня казка', body]]
    B['uk-dec-725ad1a4b7'] = ('Давня казка', 'Lesya Ukrainka', [1913], 1899, ('ws', r['host'], url, f'{D}/ws/uk-dec-725ad1a4b7.txt', r['title']), 1899, 'poem', '13_plus',
        ['narrative_poetry', 'fairy_tales'], ['power', 'injustice', 'freedom', 'love'],
        'Віршована казка Лесі Українки про бідного поета, гордого лицаря Бертольда і силу слова, яке переживає мечі й тюрми.', 'uk', WS['uk'])
# Sława (Korczak, 1913; the revised edition of 1935, the page's source): the 18 chapters of its contents; the page's "całość" (whole text on one page) copy, each chapter's heading line and the licence line go.
if have('pl-dec-sawa'):
    r, ch, url = src('pl-dec-sawa', 'Sława')
    ch = [[t, LIC.sub('', re.sub(r'^ROZDZIAŁ [^\n]+\.\n\n', '', b))] for t, b in ch if t != 'całość']
    assert len(ch) == 18 and all(t.startswith('Rozdział') for t, _ in ch)
    C['pl-dec-sawa'] = ch
    B['pl-dec-sawa'] = ('Sława', 'Janusz Korczak', [1942], 1913, ('ws', r['host'], url, f'{D}/ws/pl-dec-sawa.txt', r['title']), 1935, 'novel', 'all_ages',
        ['childrens_fiction', 'novellas'], ['childhood', 'family', 'poverty', 'friendship'],
        'Władek, chłopiec z ubogiej rodziny, marzy o sławie: chce zostać wodzem, wynalazcą, poetą. Powieść Janusza Korczaka dla dzieci o marzeniach, biedzie i dorastaniu.', 'pl', WS['pl'])
# Gozzi's four fiabe not yet live as their own pages (the other six are: Turandot, Il Corvo, Il Re Cervo, La Donna Serpente, La Zobeide,
# L'amore delle tre melarance), set out as those are: Personaggi, then the acts; the lone brace lines of the cast tables go.
GOZZI = {'it-dec-i-pitocchi-fortunati': ('I Pitocchi Fortunati', 'I pitocchi fortunati',
            "Fiaba teatrale di Carlo Gozzi: a Samarcanda il re Usbec, travestito da pitocco, vive tra i mendicanti della città, mentre il gran visir Muzaffer governa al suo posto."),
         'it-dec-il-mostro-turchino': ('Il Mostro Turchino', 'Il mostro turchino',
            "Fiaba teatrale di Carlo Gozzi: il principe Taer e la principessa Dardanè cadono in potere di Zelou, un genio condannato a vivere come mostro turchino finché qualcuno non lo ami."),
         'it-dec-laugellino-belverde': ("L'Augellino Belverde", "L'augellino belverde",
            "Fiaba teatrale di Carlo Gozzi, seguito dell'Amore delle tre melarance: i gemelli Renzo e Barbarina cercano i pomi che cantano, l'acqua d'oro e l'augellino belverde, mentre la vecchia regina Tartagliona trama contro di loro."),
         'it-dec-zeim-re-de-genj': ("Zeim Re de' Genj", "Zeim re de' genj",
            "Fiaba teatrale di Carlo Gozzi: a Balsora il re Suffar, sua sorella Zelica e la schiava Dugmè sono messi alla prova da Zeim, re dei geni, che premia soltanto la virtù.")}
for i, (page, title, blurb) in GOZZI.items():
    if not have(i): continue
    r, ch, url = src(i, page)
    # a speaker template left broken on the page, {{|Sc|Dar.}}, becomes its speaker's name
    ch = [[t, re.sub(r'\{\{\|Sc\|([^}]*)\}\}', r'\1', re.sub(r'\n\n\}\n\n', '\n\n', re.sub(r'(\n\n\* \* \*)+\s*$', '', b)))] for t, b in ch]
    assert ch[0][0] == 'Personaggi' and all(t.startswith('Atto') for t, _ in ch[1:]), [t for t, _ in ch]
    C[i] = ch
    B[i] = (title, 'Carlo Gozzi', [1806], 1772, ('ws', r['host'], url, f'{D}/ws/{i}.txt', r['title']), 1772, 'play', '13_plus', ['plays', 'fairy_tales'], ['magic', 'love', 'power', 'humour'], blurb, 'it', WS['it'])
# Fairy Tales and Folk-Lore of New Zealand and the South Seas (Tregear, 1891): the tales with their place and Tregear's word lists;
# the running head and each "LESSON n." line go, the tale's own title line becomes the chapter title. The Wikisource scan lacks a page in two
# places: The Flower of Lanai stops mid-sentence (scan page 28) and The Stolen Wife starts mid-sentence (page 145); both are left out.
NZ = 'en-dec-fairy-tales-and-folk-lore-of-new-zealand-and-the-south-seas'
if have(NZ):
    r, ch, url = src(NZ, 'Fairy Tales and Folk-Lore of New Zealand and the South Seas'); out = []
    for t, b in ch:
        if t in ('The Flower of Lanai', 'The Stolen Wife'): continue
        b = re.sub(r'^Fairy Tales and Folk-Lore of New Zealand and the South Seas\.\n\n', '', b)
        b = re.sub(r'^LESSON [IVXL]+\.  \n\*\*[^*]+\*\*  \n', '', b)
        b = re.sub(r'(\n\n\* \* \*)+\s*$', '', b)
        assert not b.startswith('LESSON'), t
        out.append([t.replace('’', "'"), b])
    C[NZ] = out
    B[NZ] = ('Fairy Tales and Folk-Lore of New Zealand and the South Seas', 'Edward Tregear', [1931], 1891, ('ws', r['host'], url, f'{D}/ws/{NZ}.txt', r['title']), 1891, 'fairy_tale', 'all_ages',
        ['fairy_tales', 'folklore'], ['myth', 'folk tradition', 'the sea', 'magic'],
        "Maori and Polynesian tales from New Zealand, Hawaii, Mangaia, Samoa, Fiji and other islands of the Pacific, retold by Edward Tregear for young readers: the fairy fishermen, the pet whale, Maui the hero, the goddess of volcanoes and more, each with a short list of hard words.", 'en', WS['en'])
# Contos Populares Portuguezes (Adolfo Coelho, 1879): his preface and the 75 tales of the index, each with the place it was told;
# the number and title lines at the head of a tale (the chapter title carries it), the closing star lines and a sort key left on a page go.
if have('rom116'):
    r, ch, url = src('rom116', 'Contos Populares Portuguezes'); out = []
    for t, b in ch:
        b = re.sub(r'\n*\{\{DEFAULTSORT:[^}\n]*(\}\})?\s*$', '', b)
        b = re.sub(r'(\n\n\* \* \*)+\s*$', '', b)
        b = re.sub(r'^PREFAÇÃO\n\n\* \* \*\n\n', '', b)
        b = re.sub(r'^\*\*[IVXL]+\*\*\n\n(\*\*[^*\n]+\*\*\n\n)+', '', b)
        out.append([t, b])
    assert len(out) == 76 and out[0][0] == 'Prefação'
    C['pt-dec-contos-populares-portuguezes'] = out
    B['pt-dec-contos-populares-portuguezes'] = ('Contos Populares Portuguezes', 'Adolfo Coelho', [1919], 1879, ('ws', r['host'], url, f'{D}/ws/rom116.txt', r['title']), 1879, 'fairy_tale', '13_plus',
        ['fairy_tales', 'folklore'], ['folk tradition', 'magic', 'animals', 'humour'],
        'Setenta e cinco contos populares recolhidos por Adolfo Coelho em Coimbra, Ourilhe, Foz do Douro e outras terras de Portugal: a história da carochinha, Branca-flor, o príncipe sapo, a bicha de sete cabeças e muitos mais, com o prefácio do autor. Alguns contos usam as palavras e ideias racistas do seu tempo.', 'pt', WS['pt'])
import unicodedata
norm_letters = lambda x: ''.join(ch for ch in unicodedata.normalize('NFKD', x.lower()) if ch.isalpha())
# Versi editi ed inediti (Giuseppe Giusti, Le Monnier 1852): his 88 poems as the edition orders them. The printer's notice, the
# editor's preface and the editor's list of editions go (editors' matter); Giusti's own letters and dedications stay.
# The capital title line at the head of a poem goes (the chapter title carries it); the section heading "SONETTI." goes too.
if have('it-poems-856'):
    r, ch, url = src('it-poems-856', 'Versi editi ed inediti'); out = []
    ch = [c for c in ch if c[0] not in ('Avvertenza del tipografo', 'Prefazione', 'Nota delle Edizioni')]
    for t, b in ch:
        b = re.sub(r'^SONETTI\.\n\n', '', b)
        # drop head paragraphs that only repeat the title (letters compared, case and accents aside)
        nt, acc = norm_letters(t), ''
        for _ in range(3):
            first, _, rest = b.partition('\n\n'); nf = acc + norm_letters(first)
            if rest and nf != acc and len(acc) < len(nt) and (nt.startswith(nf) or (not acc and nf.startswith(nt) and len(nf) < len(nt) + 15)): b, acc = rest, nf
            else: break
        out.append([t, b])
    assert len(out) == 88, len(out)
    C['it-dec-versi-editi-ed-inediti'] = out
    B['it-dec-versi-editi-ed-inediti'] = ('Versi editi ed inediti', 'Giuseppe Giusti', [1850], 1852, ('ws', r['host'], url, f'{D}/ws/it-poems-856.txt', r['title']), 1852, 'poem', '13_plus',
        ['political_poetry', 'humorous_poetry'], ['politics', 'humour', 'power', 'freedom', 'national identity', '19th century'],
        "Le poesie satiriche di Giuseppe Giusti, il poeta toscano che rise dei granduchi, degli austriaci, dei voltagabbana e dei burocrati del suo tempo: Il Re Travicello, Sant'Ambrogio, Il Brindisi di Girella, Gingillino e le altre, con i versi giovanili e i sonetti, nell'ordine della prima raccolta completa del 1852. Alcuni versi usano le idee antisemite del suo tempo.", 'it', WS['it'])
for i, ch in C.items():
    print(i, len(ch), sum(len(b) for _, b in ch))
    for t, b in ch: print(f'  [{t[:60]}] {len(b)} | {b[:70]!r} ... {b[-70:]!r}')
json.dump(C, open(f'{D}/g6.json', 'w'), ensure_ascii=False); json.dump(B, open(f'{D}/b6.json', 'w'), ensure_ascii=False)
