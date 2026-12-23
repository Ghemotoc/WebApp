"""Resolve every "To find" row (Robert, 16 Dec 2026, 19:01 UTC: "find what you have to find; if you
don't find it, remove it and say so").

Called by library/build_library.py just before the workbook is written:
    rows, removed = resolve(rows, nf_dir)
- Pages on the Portuguese, Gujarati and Swedish Wikisources: the author named in the page header is
  looked up on Wikidata (deaths.json, manual_deaths.json via decide.py -> decided.json). Every author
  died by 1955 -> To add; any author died later or alive -> Not loaded (protected); unknown -> removed.
- Every other row: kept only when it is on the hand-checked KEEP list below (a text was found and the
  author or translator died by 1955, or the text is medieval or older); otherwise removed.
Removed rows are written to tofind/removed.csv with the reason, so Robert can see them."""
import csv, json, urllib.parse

ADD = 'To add (awaiting approval)'
# title -> (author, died, new source or None, note). Hand-checked 16 Dec 2026.
KEEP = {
    # Hymns and liturgical texts: medieval or older, or 18th-19th century authors and translators.
    'Veni, veni Emmanuel': ('Traditional (12th century)', '', None, 'Medieval Latin text.'),
    'Lauda Sion': ('Thomas Aquinas', '1274', None, ''),
    'O filii et filiæ': ('Jean Tisserand', '1494', None, ''),
    'Magnificat': ('Traditional (Gospel of Luke)', '', None, 'Scripture text.'),
    'Vishnu Sahasranama': ('Traditional (Mahabharata)', '', None, 'Sanskrit original.'),
    'Ein Keloheinu': ('Traditional (Jewish liturgy)', '', None, 'Hebrew liturgy.'),
    'Акафист Воскресению Христову': ('Traditional (Orthodox liturgy)', '', None, 'Church Slavonic text.'),
    'Gdy się Chrystus rodzi': ('Traditional (Polish carol, 18th century)', '', None, ''),
    'One Sweetly Solemn Thought': ('Phoebe Cary', '1871', None, ''),
    'Peace, Perfect Peace': ('Edward Henry Bickersteth', '1906', None, ''),
    'Come, We Who Love the Lord': ('Isaac Watts', '1748', None, ''),
    'The Morning Light is Breaking': ('Samuel Francis Smith', '1895', None, ''),
    'Come, Thou Almighty King': ('Anonymous (1757)', '', None, ''),
    'Take the Name of Jesus with You': ('Lydia Baxter', '1874', None, ''),
    'Draw nigh, draw nigh Emmanuel': ('John Mason Neale (translator)', '1866', None, ''),
    'Adeste Fideles': ('John Francis Wade', '1786', None, ''),
    'Ye Faithful, Approach Ye': ('Frederick Oakeley (translator)', '1880', None, ''),
    'When Morning Gilds the Skies': ('Edward Caswall (translator)', '1878', None, ''),
    'Surrexit Christus hodie': ('Traditional (14th century)', '', None, ''),
    'From All That Dwell Below the Skies': ('Isaac Watts', '1748', None, ''),
    'Ave Maris Stella': ('Traditional (9th century)', '', None, ''),
    'Agnus Dei': ('Traditional (Latin liturgy)', '', None, ''),
    'Paschal troparion': ('Traditional (Orthodox liturgy)', '', None, 'Japanese Orthodox text of the Meiji era.'),
    'Gloria in excelsis Deo': ('Traditional (Greek liturgy)', '', None, 'Greek original.'),
    "The Church's One Foundation": ('Samuel John Stone', '1900', None, ''),
    'Rigveda': ('Ralph T. H. Griffith (translator)', '1906', None, ''),
    'Nunc dimittis': ('Traditional (Gospel of Luke)', '', None, ''),
    'Regina Coeli': ('Traditional (12th century)', '', None, ''),
    'Gloria Patri': ('Traditional (Latin liturgy)', '', None, ''),
    'Media vita in morte sumus': ('Traditional (11th century)', '', None, ''),
    'Śrī Sūkta': ('Traditional (Rigveda appendix)', '', None, 'Sanskrit original.'),
    'The Alleluiatic Sequence': ('John Mason Neale (translator)', '1866', None, ''),
    'Royal Day that chasest gloom': ('John Chandler (translator)', '1876', None, ''),
    'In caelélesti hierarchía': ('Traditional (13th century)', '', None, ''),
    'ימים על ימי מלך': ('Traditional (Psalm 61)', '', None, 'Hebrew scripture.'),
    'Gathas': ('Lawrence Heyworth Mills (translator)', '1918', None, ''),
    'Litwinka, czyli hymn Legionów Litewskich': ('Stanisław Cywiński', '1941', None, ''),
    'Hesiod, the Homeric Hymns, and Homerica': ('Hugh G. Evelyn-White (translator)', '1924', None, ''),
    "Cousin Hatty's Hymns and Twilight Stories": ('William Crosby', '1907', None, ''),
    'Indian Methodist Hymn-book': ('Thomas Crosby', '1914', None, ''),
    'Evangelical Lutheran hymn-book': ('Lutheran Church, Missouri Synod (1912)', '', None, 'Corporate work published 1912.'),
    # Anthems with a free text.
    'Wilhelmus': ('Traditional (16th century)', '', None, ''),
    'Yankee Doodle': ('Traditional (18th century)', '', None, ''),
    'Heart of Oak': ('David Garrick', '1779', None, ''),
    'Over the Hills and Far Away': ('Traditional', '', None, ''),
    'A Mighty Fortress Is Our God': ('Martin Luther; Frederic Henry Hedge (translator)', '1890', None, ''),
    'Come Ye Blessed': ('Traditional (Gospel of Matthew)', '', None, 'Scripture text.'),
    'Korean Empire Aegukga': ('Anonymous (1902)', '', None, ''),
    'Tune of Li Zhongtang': ('Anonymous (1896)', '', None, ''),
    'Praise the Dragon Flag': ('Anonymous (1906)', '', None, ''),
    'Song of Five Races Under One Union': ('Shen Enfu', '1949', None, ''),
    'Dio vi salvi Regina': ('Francesco de Geronimo', '1716', None, ''),
    'Vostani Serbije': ('Dositej Obradović', '1811', None, ''),
    'Le Chant des Wallons': ('Théophile Bovy', '1937', None, ''),
    # Christmas carols with a text page: traditional or 18th-19th century.
    'Nesem vám noviny': ('Traditional', '', None, ''), 'Gelobet seist du, Jesu Christ': ('Martin Luther', '1546', None, ''),
    'Approach, All Ye Faithful, Joyful and Triumphant': ('Frederick Oakeley (translator)', '1880', None, ''),
    'Come Hither, Ye Faithful': ('Edward Caswall (translator)', '1878', None, ''),
    'God Rest You Merry Gentlemen': ('Traditional', '', None, ''), 'The Cherry-Tree Carol': ('Traditional', '', None, ''),
    'The First Nowell': ('Traditional', '', None, ''), 'The Lamb': ('William Blake', '1827', None, ''),
    'The Twelve Days of Christmas': ('Traditional', '', None, ''), 'Los Peces en l Río': ('Traditional', '', None, ''),
    'Angels We Have Heard on High': ('Traditional', '', None, ''), 'Il est né, le divin Enfant': ('Traditional', '', None, ''),
    'Mędrcy świata, Monarchowie': ('Traditional', '', None, ''), 'Przybieżeli do Betlejem': ('Traditional', '', None, ''),
    'Pójdźmy wszyscy do stajenki': ('Traditional', '', None, ''), 'Juletid, härliga tid': ('Traditional', '', None, ''),
    'Vår frälsare vart barn som vi': ('Traditional (1695 psalm book)', '', None, ''),
    # Swedish hymns without an author line, identified by hand.
    'Den blida vår är inne': ('Israel Kolmodin', '1709', None, ''),
    'Esaias såg den Allraheligste': ('Martin Luther', '1546', None, ''),
    'O Gud vi love dig, o Herre': ('Olaus Petri (Te Deum)', '1552', None, ''),
    'Ett bröllop uthi Cahna stod': ('Traditional (1695 psalm book)', '', None, ''),
    # Sub-Saharan Africa: scans found on archive.org (16 Dec 2026).
    'Ethiopia Unbound: Studies in Race Emancipation': (None, None, 'https://archive.org/details/ethiopiaunbounds00hayf', '1911 edition.'),
    'Christianity, Islam and the Negro Race': (None, None, 'https://archive.org/details/india.history.resource.89219', '1887 edition.'),
    'The History of the Yorubas': (None, None, 'https://archive.org/details/historyofyorubas00john', '1921 edition.'),
    'A History of the Gold Coast and Asante': (None, None, 'https://archive.org/details/historyofgoldcoa00rein', '1895 edition.'),
    'Hatata': (None, None, 'https://archive.org/details/philosophiabessi00pari', "1904 edition; Ge'ez text only (the Latin translation stays out)."),
    # Romanian interwar: scans found on archive.org.
    'Concert din muzică de Bach': (None, None, 'https://archive.org/details/concert-din-muzica-de-bach-hortensia-papadat-bengescu', ''),
    'Drumul ascuns': (None, None, 'https://archive.org/details/350-h.-papadat-bengescu-drumul-ascuns-1966', 'Text only; the 1966 editor\'s notes stay out.'),
}
KEEP_PREFIX = 'Thoughts and Sentiments on the Evil'   # Cugoano, long title
CUGOANO = (None, None, 'https://archive.org/details/thoughtssentimen00cugo', '1787 edition.')
WIKIS = ('pt', 'gu', 'sv')

def _page(source):
    lang = source.split('//')[1].split('.')[0]
    return lang, urllib.parse.unquote(source.split('/wiki/', 1)[1]).replace('_', ' ')

def resolve(rows, nf_dir):
    decided = json.load(open(f'{nf_dir}/tofind/decided.json', encoding='utf-8'))
    kept, removed = [], []
    for row in rows:
        if row[0] != 'To find':
            kept.append(row); continue
        source = row[8] or ''
        lang = None
        if '.wikisource.org/wiki/' in source:
            lang, page = _page(source)
        title = row[3] or ''
        hit = KEEP.get(title) or (CUGOANO if title.startswith(KEEP_PREFIX) else None)
        if hit:
            author, died, new_source, note = hit
            if author: row[4] = author
            if died is not None: row[5] = died
            if new_source: row[8] = new_source
            row[0] = ADD
            row[11] = ('Found 16 Dec 2026. ' + note).strip()
            kept.append(row)
        elif lang in WIKIS and page in decided.get(lang, {}):
            verdict, authors, year = decided[lang][page]
            if verdict == 'free':
                row[0], row[4], row[5] = ADD, authors, year or ''
                row[11] = 'Found 16 Dec 2026: author from the Wikisource page, death year from Wikidata.'
                kept.append(row)
            elif verdict == 'protected':
                row[0], row[4], row[5] = 'Not loaded (protected)', authors, year or ''
                row[11] = 'Lyricist died after 1955 or is alive (Wikisource page and Wikidata, 16 Dec 2026).'
                kept.append(row)
            else:
                removed.append(row + ['Author not named, or no death year found' + (f' ({authors})' if authors else '')])
        else:
            removed.append(row + ['No free text or no proof the author died by 1955'])
    with open(f'{nf_dir}/tofind/removed.csv', 'w', encoding='utf-8', newline='') as f:
        w = csv.writer(f)
        w.writerow(['Group', 'Language', 'Title', 'Author', 'Source', 'Why removed'])
        for r in removed:
            w.writerow([r[1], r[2], r[3], r[4], r[8], r[12]])
    return kept, removed

# "Also to find" (key works missing from the main sources): text sources found 16 Dec 2026.
# A row of that group with no source after this step is removed and listed in removed.csv.
AR = 'https://archive.org/details/'
ALSO_SOURCES = {
    'Das Kapital. Kritik der politischen Ökonomie': AR + 'daskapitalkritik67marx',
    'Capital, Volume I': 'https://en.wikisource.org/wiki/Das_Kapital',
    'Der achtzehnte Brumaire des Louis Bonaparte': AR + 'bub_gb_OdlBAAAAcAAJ',
    'Lohnarbeit und Kapital': AR + 'lohnarbeitundka00marxgoog',
    'Zur Kritik der politischen Ökonomie': 'https://fr.wikisource.org/wiki/Contribution_à_la_critique_de_l’économie_politique',
    'Der Ursprung der Familie': AR + 'derursprungderfa00enge',
    'Die Lage der arbeitenden Klasse in England': AR + '10860515bsb',
    'Die protestantische Ethik': AR + 'gesammelteaufstz00webe_0',
    'Politik als Beruf': 'https://de.wikisource.org/wiki/Politik_als_Beruf',
    'Wissenschaft als Beruf': AR + 'max-weber-1919-wissenschaft-als-beruf',
    'Wirtschaft und Gesellschaft': AR + 'wirtschaftundges00webeuoft',
    'Essai sur le don': 'https://fr.wikisource.org/wiki/Essai_sur_le_don',
    'De la division du travail social': AR + 'deladivisiondutr00durkuoft',
    'Les Règles de la méthode sociologique': AR + 'lesrglesdelam00durkuoft',
    'Les Formes élémentaires de la vie religieuse': AR + 'Les_Formes_elementaires_de_la_vie_religieuse',
    'Le Suicide': 'Catalogue 40489',
    "A Room of One's Own": "https://en.wikisource.org/wiki/A_Room_of_One's_Own_(Hogarth_1929)",
    'The Common Reader': 'https://en.wikisource.org/wiki/The_Common_Reader',
    'Psychology of the Unconscious': 'https://en.wikisource.org/wiki/Psychology_of_the_Unconscious',
    'Wandlungen und Symbole der Libido': AR + 'Jung_1912_Wandlungen',
    'Psychologische Typen': 'Catalogue 61543',
    'Über den nervösen Charakter': AR + 'bub_gb_rGc4AAAAYAAJ',
    'Menschenkenntnis': AR + 'Menschenkenntnis',
    'Über das Gedächtnis': AR + 'berdasgedcht00ebbi',
    'Conditioned Reflexes': AR + 'conditionedrefle0000ippa',
    'Frygt og Bæven': AR + 'srenkierkegaard00kiergoog',
    'Sygdommen til Døden': AR + 'srenkierkegaard11kiergoog',
    'Begrebet Angest': AR + 'srenkierkegaard00kiergoog',
    'Sozialreform oder Revolution?': AR + 'bub_gb_u1YNAQAAMAAJ',
    'Государство и революция': 'https://ru.wikisource.org/wiki/Государство_и_революция_(Ленин)',
    'Mutual Aid': 'Catalogue 4341',
    'A Vindication of the Rights of Men': 'https://en.wikisource.org/wiki/A_Vindication_of_the_Rights_of_Men',
    'Poetics': 'Catalogue 1974',
    'The Golden Bough (abridged edition)': AR + 'goldenboughstudy0000sirj_g9k6',
    'Primitive Culture': 'Catalogue 70458 70484',
    'The Writing of Fiction': 'Catalogue 72446',
    'Aline et Valcour': 'Catalogue 16885 17707 60827 61408',
    "Les Crimes de l'amour": 'Catalogue 28718',
    'Eugénie de Franval': 'Catalogue 28718 (part of Les Crimes de l\'amour)',
    'Dialogue entre un prêtre et un moribond': 'https://fr.wikisource.org/wiki/Dialogue_entre_un_prêtre_et_un_moribond',
    'Justine ou les Malheurs de la vertu': AR + 'JustineOuLesMalheursDeLaVertu',
    'Les Infortunes de la vertu': AR + 'sade-les-infortunes-de-la-vertu-www.e-dition-etoile.-com',
    'Histoire de Juliette': 'https://fr.wikisource.org/wiki/Histoire_de_Juliette',
    'Les 120 Journées de Sodome': 'https://fr.wikisource.org/wiki/Les_120_Journées_de_Sodome',
    'La Philosophie dans le boudoir': AR + 'bim_eighteenth-century_la-philosophie-dans-le-b_sade-doatien-alphonse-f_1795_1',
}

def fill_also(rows):
    """Give each "Also to find" row its source; rows still without one are returned as removed."""
    kept, removed = [], []
    for row in rows:
        if row[1] != 'Also to find' or row[8]:
            kept.append(row); continue
        source = next((s for k, s in ALSO_SOURCES.items() if (row[3] or '').startswith(k)), None)
        if source:
            row[8] = source
            row[11] = (row[11] or '') + ' | Source found 16 Dec 2026.'
            kept.append(row)
        else:
            removed.append(row + ['No free text found (16 Dec 2026)'])
    return kept, removed

_resolve_core = resolve
def resolve(rows, nf_dir):
    rows, also_removed = fill_also(rows)
    kept, removed = _resolve_core(rows, nf_dir)
    removed = also_removed + removed
    with open(f'{nf_dir}/tofind/removed.csv', 'w', encoding='utf-8', newline='') as f:
        w = csv.writer(f)
        w.writerow(['Group', 'Language', 'Title', 'Author', 'Source', 'Why removed'])
        for r in removed:
            w.writerow([r[1], r[2], r[3], r[4], r[8], r[12]])
    return kept, removed

# Free works with no text source yet (anthems, a few ancient translations, one Quran): try the page of the
# same title on that language's Wikisource (anthem_pages.json, checked 16 Dec 2026); otherwise remove.
# Horst-Wessel-Lied is left out like Mein Kampf: its use is a crime in Germany and Austria (StGB 86a).
EXCLUDED = {'Horst-Wessel-Lied': 'Left out like Mein Kampf: banned symbol in Germany and Austria (StGB s. 86a)'}
_resolve_two = resolve
def resolve(rows, nf_dir):
    pages = json.load(open(f'{nf_dir}/tofind/anthem_pages.json', encoding='utf-8'))
    kept, extra = [], []
    for row in rows:
        if row[3] in EXCLUDED:
            extra.append(row + [EXCLUDED[row[3]]]); continue
        if row[0].startswith('To add') and not row[8] and row[1] in ('Anthems', 'Ancient', 'Scripture'):
            if row[3] in pages:
                row[8] = pages[row[3]]
                row[11] = (row[11] or '') + ' | Text found on Wikisource 16 Dec 2026.'
            else:
                extra.append(row + ['Free, but no text found (16 Dec 2026)']); continue
        kept.append(row)
    kept, removed = _resolve_two(kept, nf_dir)
    removed = removed + extra
    with open(f'{nf_dir}/tofind/removed.csv', 'w', encoding='utf-8', newline='') as f:
        w = csv.writer(f)
        w.writerow(['Group', 'Language', 'Title', 'Author', 'Source', 'Why removed'])
        for r in removed:
            w.writerow([r[1], r[2], r[3], r[4], r[8], r[12]])
    return kept, removed
