"""decplaysd: whole rows for free books that hold several plays, cut again so that each play starts a chapter.
- The text is the live text with decspeakers applied (speaker lines plain, as the source prints them).
- Lines and paragraphs the source copy prints that our text lost go back where the source prints them: headings,
  cast lines, passage labels, and the translator's argument of each play. Left out on purpose and counted for the
  report: title pages, transcriber's notes, tables of contents, pictures, and pieces the book's rule names below.
- Each play starts a chapter titled with the play's name; a play over 100,000 signs is cut before a chorus line,
  in parts of about the same size ("<play>, parte 2"). Front matter and end notes are chapters of their own.
The before-copy of each row goes to the laptop folder given, not to the repository.
Usage: python3 build_decplaysd.py <live rows with decspeakers .jsonl.gz> <before rows .jsonl.gz> <source copies dir>
       <before-copy dir> [ids]"""
import gzip, json, math, os, re, sys
from collections import Counter
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
B = os.path.join(ROOT, "content", "classics", "bulk-2026-11")
sys.path.insert(0, HERE)
from patch_rows import as_stored, md5  # noqa: E402
import build_decplaysb  # noqa: E402
from build_decplaysb import restore_plan, source_text, alnum, W  # noqa: E402

_md_line = build_decplaysb.md_line


def md_keep(s):
    """A source paragraph in the text's own markup. A list or verse (every line but the last short) keeps its
    line breaks as the text writes them ("  " at the end of a line); prose is one line."""
    lines = [re.sub(r"\s+", " ", l).strip() for l in s.strip().split("\n")]
    if len(lines) > 1 and all(len(l) < 56 for l in lines[:-1]):
        return "  \n".join(re.sub(r"_([^_]+)_", r"*\1*", l) for l in lines)
    return _md_line(s)


build_decplaysb.md_line = md_keep
# notes are the translator's and go back too when lost (decided below, note by note), so they are not left out
# as pictures or footnotes here
build_decplaysb.PICTURE = re.compile(r"^\[?\s*(?:Illustration|Ilustración)|^\[ILLUSTRATION\]", re.I)
build_decplaysb.in_notes = lambda paras, src, p: False

LIMIT = 100_000
NOTES = {"es": "Notas", "fr": "Notes", "en": "Notes"}
PART = {"es": "parte", "fr": "partie", "en": "part"}
TOC = r"^(?:ÍNDICE\.?|Págs\.|Páginas\.?|TABLE(?: DES MATIÈRES)?\.?|CONTENTS\.?)$|\.? \d+$|\. [IVXL]+$"
TRANSCRIBER = r"^(?:NOTA DE TRANSCRIPCIÓN|\* |Produced by|This eBook was produced|End of (?:the )?Project Gutenberg)"
CHORUS = {"es": r"(?:EL |PRIMER |SEGUNDO )?(?:CORO|SEMICORO)[^\n]{0,40}", "fr": r"(?:LE )?(?:CHOEUR|CHŒUR|DEMI-CHOEUR)[^\n]{0,40}",
          "en": r"CHORUS[^\n]{0,30}"}


NAMES_EN = {"THE SEVEN AGAINST THEBES": "The Seven against Thebes", "OEDIPUS THE KING": "Oedipus the King",
            "OEDIPUS AT COLONUS": "Oedipus at Colonus"}


def euripides(plays, front_from):
    return {"front_from": front_from, "plays": [(rf"^(?:### )?{re.escape(p.upper())}(?:\n\nARGUMENTO|: Argumento)$", p) for p in plays],
            "notes": r"^NOTAS$"}


BOOKS = {
    "es-dec-obras-dramaticas-de-euripides-1-de-3": dict(src=[73500], skip=[r"^Esquilo murió, pues"], **euripides(
        ["Hécuba", "Hipólito", "Las fenicias", "Orestes", "Alcestis", "Medea"], r"^HÉCUBA$")),
    "es-dec-obras-dramaticas-de-euripides-2-de-3": dict(src=[74704], after={"Eurípides intenta representar": r"^### LAS TROYANAS: Argumento\n\n"}, **euripides(
        ["Las troyanas", "Heracles furioso", "Electra", "Ifigenia en Áulide", "Ifigenia en Táuride", "Helena"], r"^LAS TROYANAS$")),
    "es-dec-obras-dramaticas-de-euripides-3-de-3": dict(src=[75775], after={"Enamorado Apolo de Creúsa": r"^### ION: Argumento\n\n"}, **euripides(
        ["Ion", "Andrómaca", "Las suplicantes", "Las bacantes", "Los Heráclidas", "Reso", "El cíclope"], r"^ION$")),
    "es-dec-comedias-tomo-1-de-3": dict(
        src=[(68443, r"^LOS ACARNIENSES\.\n\n+NOTICIA"), (69799, r"^LAS AVISPAS\.\n\n+NOTICIA"),
             (70542, r"^LAS FIESTAS DE CERES Y PROSERPINA\.\n\n+NOTICIA")],
        plays=[(rf"^(?:### )?{re.escape(p.upper())}\.?(?::? Noticia Preliminar\.|\n\nNOTICIA PRELIMINAR\.)$", p) for p in
               ["Los acarnienses", "Los caballeros", "Las nubes", "Las avispas", "La paz", "Las aves", "Lisístrata",
                "Las fiestas de Ceres y Proserpina", "Las ranas", "Las junteras", "Pluto"]],
        skip=[r"^\[(?:[1-9]|1[0-3])\] ", r"^\*Scholia in septem"],  # the notes of the introduction, not in the book
        notes=[(r"^NOTAS$", ["Notas del tomo I", "Notas del tomo II", "Notas del tomo III"])]),
    "fr-dec-aristophane-traduction-nouvelle-tome-premier": dict(
        src=[(19075, r"^LES AKHARNIENS$")], after={"Cette pièce, composée": r"^### LES AKHARNIENS: \(L'An 426 Avant J\.-C\.\)\n\n"},
        plays=[(rf"^### {re.escape(a)}: \(L'An", p) for a, p in [("LES AKHARNIENS", "Les Akharniens"),
               ("LES CHEVALIERS", "Les Chevaliers"), ("LES NUÉES", "Les Nuées"), ("LES GUÊPES", "Les Guêpes"), ("LA PAIX", "La Paix")]]),
    "fr-dec-aristophane-traduction-nouvelle-tome-second": dict(
        src=[(20664, r"^LES OISEAUX$")],
        skip=[r"^Les Oiseaux Lysistrata", r"^\*Achevé d'imprimer", r"^PAR$", r"^ALPHONSE LEMERRE"],  # contents and colophon
        plays=[(r"^### LES OISEAUX: \(L'An", "Les Oiseaux"), (r"^### LYSISTRATA: \(L'An", "Lysistrata"),
               (r"^LES  \nTHESMOPHORIAZOUSES\n\nOU\n\n### LES FEMMES", "Les Femmes aux fêtes de Dèmètèr"),
               (r"^### LES GRENOUILLES: \(L'An", "Les Grenouilles"),
               (r"^LES EKKLÈSIAZOUSES\n\nOU\n\n### L'ASSEMBLÉE", "L'Assemblée des femmes"), (r"^PLOUTOS\n\n\(L'AN", "Ploutos")]),
    "en-dec-specimens-of-greek-tragedy-aeschylus-and-sophocles": dict(
        src=[(7073, r"^AESCHYLUS\n+PROMETHEUS BOUND")], first_hit=True,
        plays=[(rf"^(?:### )?{re.escape(a)}\.?\n\n(?=[^\n]{{60}})", NAMES_EN.get(a, a.title()))
               for a in ["PROMETHEUS BOUND", "THE PERSIANS", "THE SEVEN AGAINST THEBES", "AGAMEMNON", "THE CHOEPHOROE",
                         "THE EUMENIDES", "OEDIPUS THE KING", "OEDIPUS AT COLONUS", "ANTIGONE", "AJAX", "ELECTRA",
                         "THE TRACHINIAE", "PHILOCTETES"]]),
    "fr-dec-la-coupe-lupo-liverani-le-toast-garnier-le-contrebandier-la": dict(
        src=[(43889, r"^LA COUPE\n+FÉERIE")], first_hit=True, skip=[r"^IMPRIMERIE CENTRALE", r"^RUE BERGÈRE"],  # colophon
        plays=[(r"^### LA COUPE$", "La Coupe"), (r"^LUPO LIVERANI\n\n### DRAME EN TROIS ACTES", "Lupo Liverani"),
               (r"^### LE TOAST$", "Le Toast"), (r"^GARNIER$", "Garnier"), (r"^### LE CONTREBANDIER$", "Le Contrebandier"),
               (r"^### LA RÊVERIE A PARIS", "La Rêverie à Paris")]),
    "es-dec-fausto-primera-parte": dict(
        src=[(68566, r"^DEDICATORIA$")], ordered=True,
        skip=[r"^INTERMEDIO\[26\]$"],
        # the summary of part two after the play names no author: it stays out until it is known to be the translator's
        src_end=r"^BREVE RESEÑA$",  # the heading is in the text already, its note number in the note  # scenes and titles from the book's own table of contents
        plays=[(rf"^(?:### )?{re.escape(h)}\.?(?:\[\d+\])?(?::[^\n]*)?$", t) for h, t in [('DEDICATORIA', 'Dedicatoria'), ('PRÓLOGO EN EL TEATRO', 'Prólogo en el teatro'), ('PRÓLOGO EN EL CIELO', 'Prólogo en el cielo'), ('DE NOCHE', 'De noche'), ('A LAS PUERTAS DE LA CIUDAD', 'A las puertas de la ciudad'), ('GABINETE DE ESTUDIO', 'Gabinete de estudio'), ('GABINETE DE ESTUDIO', 'Gabinete de estudio: Fausto y Mefistófeles'), ('TABERNA DE AUERBACH EN LEIPZIG', 'Taberna de Auerbach en Leipzig'), ('COCINA DE LA BRUJA', 'Cocina de la bruja'), ('CALLE', 'Calle: Fausto y Margarita'), ('AL CAER LA TARDE', 'Al caer la tarde'), ('PASEO', 'Paseo'), ('CASA DE LA VECINA', 'Casa de la vecina'), ('CALLE', 'Calle: Fausto y Mefistófeles'), ('JARDÍN', 'Jardín'), ('UN PABELLONCITO EN EL JARDÍN', 'Un pabelloncito en el jardín'), ('BOSQUES Y CAVERNAS', 'Bosques y cavernas'), ('APOSENTO DE MARGARITA', 'Aposento de Margarita'), ('JARDÍN DE MARTA', 'Jardín de Marta'), ('EN LA FUENTE', 'En la fuente'), ('EN LOS MUROS DE LA CIUDAD', 'En los muros de la ciudad'), ('DE NOCHE', 'De noche: Valentín, hermano de Margarita'), ('CATEDRAL', 'Catedral'), ('NOCHE DE SANTA VALPURGIS', 'Noche de Santa Valpurgis'), ('INTERMEDIO', 'Sueño de la noche de Santa Valpurgis o bodas de oro de Oberón y Titania. Intermedio'), ('DÍA NEBULOSO', 'Día nebuloso'), ('NOCHE', 'Noche: campo raso'), ('CÁRCEL', 'Cárcel')]],
        cut_at=r"(?m)^(?:MEFISTÓFELES|FAUSTO|MARGARITA|CORO[^\n]*)\n\n"),
    "fr-dec-dante-et-goethe-dialogues": dict(
        src=[(28217, r"^PREMIER DIALOGUE\.$")], ordered=True,
        plays=[(rf"^(?:### )?{h} DIALOGUE\.$", f"{h.capitalize()} dialogue") for h in
               ["PREMIER", "DEUXIÈME", "TROISIÈME", "QUATRIÈME", "CINQUIÈME"]],
        cut_at=r"(?m)^(?:DIOTIME|ÉLIE|VIVIANE|MARCEL)\.\n\n"),
    "en-dec-faust-part-1-translated-into-english-in-the-original-metres": dict(
        src=[(14591, r"^\[Illustration: =Dedication=\]")], ordered=True,  # Dedication and Prelude: headings are pictures there  # scenes and titles from the book's contents
        plays=[('^Again ye come', 'Dedication'), ('^MANAGER$', 'Prelude at the theatre'), ('^(?:### )?(?i:PROLOGUE IN HEAVEN)$', 'Prologue in heaven'), ('^(?:### )?(?:I(?::[^\\n]*)?|(?i:NIGHT)(?:[:.][^\\n]*| [A-Z][^\\n]*)?)$', 'I. Night (Faust’s monologue)'), ('^(?:### )?(?:II(?::[^\\n]*)?|(?i:BEFORE THE CITY-GATE)(?:[:.][^\\n]*| [A-Z][^\\n]*)?)$', 'II. Before the city-gate'), ('^(?:### )?(?:III(?::[^\\n]*)?|(?i:THE STUDY)(?:[:.][^\\n]*| [A-Z][^\\n]*)?)$', 'III. The study (The exorcism)'), ('^(?:### )?(?:IV(?::[^\\n]*)?|(?i:THE STUDY)(?:[:.][^\\n]*| [A-Z][^\\n]*)?)$', 'IV. The study (The compact)'), ('^(?:### )?(?:V(?::[^\\n]*)?|(?i:AUERBACH’S CELLAR IN LEIPZIG)(?:[:.][^\\n]*| [A-Z][^\\n]*)?)$', 'V. Auerbach’s cellar'), ('^(?:### )?(?:VI(?::[^\\n]*)?|(?i:WITCHES’ KITCHEN)(?:[:.][^\\n]*| [A-Z][^\\n]*)?)$', 'VI. Witches’ kitchen'), ('^(?:### )?(?:VII(?::[^\\n]*)?|(?i:STREET)(?:[:.][^\\n]*| [A-Z][^\\n]*)?)$', 'VII. A street'), ('^(?:### )?(?:VIII(?::[^\\n]*)?|(?i:EVENING)(?:[:.][^\\n]*| [A-Z][^\\n]*)?)$', 'VIII. Evening'), ('^(?:### )?(?:IX(?::[^\\n]*)?|(?i:PROMENADE)(?:[:.][^\\n]*| [A-Z][^\\n]*)?)$', 'IX. Promenade'), ('^(?:### )?(?:X(?::[^\\n]*)?|(?i:THE NEIGHBOR’S HOUSE)(?:[:.][^\\n]*| [A-Z][^\\n]*)?)$', 'X. The neighbor’s house'), ('^(?:### )?(?:XI(?::[^\\n]*)?|(?i:A STREET)(?:[:.][^\\n]*| [A-Z][^\\n]*)?)$', 'XI. Street'), ('^(?:### )?(?:XII(?::[^\\n]*)?|(?i:GARDEN)(?:[:.][^\\n]*| [A-Z][^\\n]*)?)$', 'XII. Garden'), ('^(?:### )?(?:XIII(?::[^\\n]*)?|(?i:A GARDEN-ARBOR)(?:[:.][^\\n]*| [A-Z][^\\n]*)?)$', 'XIII. A garden-arbor'), ('^(?:### )?(?:XIV(?::[^\\n]*)?|(?i:FOREST AND CAVERN)(?:[:.][^\\n]*| [A-Z][^\\n]*)?)$', 'XIV. Forest and cavern'), ('^(?:### )?(?:XV(?::[^\\n]*)?|(?i:MARGARET’S ROOM)(?:[:.][^\\n]*| [A-Z][^\\n]*)?)$', 'XV. Margaret’s room'), ('^(?:### )?(?:XVI(?::[^\\n]*)?|(?i:MARTHA’S GARDEN)(?:[:.][^\\n]*| [A-Z][^\\n]*)?)$', 'XVI. Martha’s garden'), ('^(?:### )?(?:XVII(?::[^\\n]*)?|(?i:AT THE FOUNTAIN)(?:[:.][^\\n]*| [A-Z][^\\n]*)?)$', 'XVII. At the fountain'), ('^(?:### )?(?:XVIII(?::[^\\n]*)?|(?i:DONJON)(?:[:.][^\\n]*| [A-Z][^\\n]*)?)$', 'XVIII. Donjon (Margaret’s prayer)'), ('^(?:### )?(?:XIX(?::[^\\n]*)?|(?i:NIGHT)(?:[:.][^\\n]*| [A-Z][^\\n]*)?)$', 'XIX. Night (Valentine’s death)'), ('^(?:### )?(?:XX(?::[^\\n]*)?|(?i:CATHEDRAL)(?:[:.][^\\n]*| [A-Z][^\\n]*)?)$', 'XX. Cathedral'), ('^(?:### )?(?:XXI(?::[^\\n]*)?|(?i:WALPURGIS-NIGHT)(?:[:.][^\\n]*| [A-Z][^\\n]*)?)$', 'XXI. Walpurgis-night'), ('^(?:### )?(?:XXII(?::[^\\n]*)?|(?i:WALPURGIS-NIGHT’S DREAM)(?:[:.][^\\n]*| [A-Z][^\\n]*)?)$', 'XXII. Oberon and Titania’s golden wedding'), ('^(?:### )?(?:XXIII(?::[^\\n]*)?|(?i:DREARY DAY)(?:[:.][^\\n]*| [A-Z][^\\n]*)?)$', 'XXIII. Dreary day'), ('^(?:### )?(?:XXIV(?::[^\\n]*)?|(?i:NIGHT)(?:[:.][^\\n]*| [A-Z][^\\n]*)?)$', 'XXIV. Night'), ('^(?:### )?(?:XXV(?::[^\\n]*)?|(?i:DUNGEON)(?:[:.][^\\n]*| [A-Z][^\\n]*)?)$', 'XXV. Dungeon')],
        cut_at=r"(?m)^(?:FAUST|MEPHISTOPHELES|MARGARET|CHORUS[^\n]*)\n\n"),
}


# a front or back piece by the translator that stays out (the rule on introductions): one plain sentence at the end
# of the blurb says so, in the blurb's language
BLURB_NOTE = {
    "es-dec-comedias-tomo-1-de-3": "La introducción del traductor, que abre la edición original, no se incluye aquí.",
    "es-dec-obras-dramaticas-de-euripides-1-de-3":
        "El prólogo y la introducción del traductor, que abren la edición original, no se incluyen aquí.",
    "fr-dec-aristophane-traduction-nouvelle-tome-premier":
        "La préface de Sully Prudhomme, qui ouvre l'édition d'origine, n'est pas reprise ici.",
    "fr-dec-aristophane-traduction-nouvelle-tome-second":
        "La préface de Sully Prudhomme, qui ouvre l'édition d'origine, n'est pas reprise ici.",
    "en-dec-specimens-of-greek-tragedy-aeschylus-and-sophocles":
        "The translator's preface to the original edition is not included here.",
    "en-dec-faust-part-1-translated-into-english-in-the-original-metres":
        "The translator's preface and his poem to Goethe, which open the original edition, are not included here.",
    "es-dec-fausto-primera-parte": "La carta-prólogo del traductor y la reseña de la segunda parte, que acompañan "
                                   "la edición original, no se incluyen aquí.",
}


# the translator's credit (the foreword's author is not a translator)
CREDIT = {"fr-dec-aristophane-traduction-nouvelle-tome-premier": ("Eugène Talbot", 1894),
          "fr-dec-aristophane-traduction-nouvelle-tome-second": ("Eugène Talbot", 1894)}


def no_footnotes(line):
    """A source line without its inline notes ("[Footnote: ... [Greek: ...] ...]"), brackets counted."""
    out, depth, k = [], 0, 0
    while k < len(line):
        if depth == 0 and line.startswith("[Footnote:", k): depth = 1; k += 10; continue
        if depth:
            depth += {"[": 1, "]": -1}.get(line[k], 0)
        else:
            out.append(line[k])
        k += 1
    return "".join(out)


def split_joined(ours, src, plays):
    """The grouping step joined two source lines into one heading ("### LAS AVISPAS.: Sosias."). When the source
    prints the two as lines of their own and the second is a name, they become two lines again: the play's title
    stays a heading, anything else (a speaker, a line of the cast list) is plain. No letter changes."""
    keys = {alnum(m.group(0)) for m in re.finditer(r"(?m)^[^\n]{1,80}$", src)}
    names = [alnum(p) for _, p in plays]
    count = 0

    def fix(m):
        nonlocal count
        a, b = m.group(1), m.group(2)
        if len(b) > 40 or alnum(b) in ("noticiapreliminar", "argumento") or b.startswith("(") or \
                re.fullmatch(r"(?:CHAPITRE )?[IVXLC]+\.?", a) or \
                alnum(a) not in keys or alnum(b) not in keys:
            return m.group(0)
        count += 1
        # the first line stays a heading unless it is a name ending in a full stop (a speaker or a line of the cast
        # list), and a play's title or a passage label is always a heading
        head = any(alnum(a).startswith(n) for n in names) or re.match(r"(?:LINES|ACT|ACTE|SCENE|SCÈNE)\b", a) is not None \
            or not a.endswith(".")
        return f"{'### ' if head else ''}{a}\n\n{b}\n\n"
    out = re.sub(r"(?m)^### ([^\n:]+): ([^\n]+)\n\n", fix, ours)
    return out, count


def piece(src, rx):
    """A source copy from its first play on, when the book names where that is (a volume's title page stays out)."""
    return src[re.search(rx, src, re.M).start():] if rx else src


def restored(ours, src, rule):
    """Our text with the lost source paragraphs put back (restore_plan), minus the pieces the rules leave out.
    A put-back paragraph that our text already holds somewhere else is refused: that would be a second copy."""
    if rule.get("front_from"):
        # the source from the first play on: what stands before it (title page, a preface) is not looked at
        src = src[re.search(rule["front_from"], src, re.M).start():]
        rule = dict(rule, front_lines=10 ** 6)
    # the source pieces start at the first play, so everything in them counts, up to the end
    rule = dict(rule, front_lines=10 ** 6, back_lines=10 ** 6)
    inserts, skipped, unsure = restore_plan(ours, src, rule)
    flat = alnum(ours); back, out = [], {}
    bare = re.sub(r"\d", "", flat)  # our text without note numbers, for a source paragraph that prints its note inline
    drop = [TOC, TRANSCRIBER] + rule.get("skip", [])
    note_kept = True
    # the text a note may be pointed to from: ours and every paragraph that goes back, notes left aside
    pointers = ours + "\n".join(l for at in inserts for l in inserts[at] if not re.match(r"^\[\d+\]", l))
    for at in sorted(inserts):
        keep = []
        for line in inserts[at]:
            m = re.match(r"^\[(\d+)\]", line)
            if m:  # a note goes back only if our text points to it
                note_kept = f"\\[{m.group(1)}\\]" in pointers or re.search(rf"\w\[{m.group(1)}\]", pointers) is not None
                if not note_kept: skipped.append("(note of a piece not in the book) " + line[:60]); continue
            elif not note_kept and rule.get("notes_from") and at > ours.find(rule["notes_from"]) >= 0:
                skipped.append("(rest of that note) " + line[:60]); continue
            if any(re.search(x, line) for x in drop): skipped.append(line); continue
            # a picture the source prints inside a paragraph stays out, as pictures do
            bare_line = re.sub(r"(?:  \n)?\[(?:Illustration|Ilustración)[^\]]*\](?:  \n)?", lambda m: "  \n" if m.group(0).startswith("  \n") and m.group(0).endswith("  \n") else "", line).strip()
            if bare_line != line:
                skipped.append("(picture in the paragraph) " + line[:60]); line = bare_line
                if not line: continue
            key = re.sub(r"\d", "", alnum(no_footnotes(line)))
            if len(alnum(line)) > 40 and (alnum(line) in flat or key in bare):
                skipped.append("(already in our text) " + line[:60]); continue
            if len(line) < 60 and line in keep[-2:]:  # a half-title page repeats the heading that follows it
                skipped.append("(repeated heading) " + line); continue
            head = re.match(r"### ([^\n]+)", ours[at:])
            if head and len(line) <= 80 and alnum(head.group(1)).startswith(alnum(line)):
                skipped.append("(in the heading there) " + line); continue
            keep.append(line)
        if not keep: continue
        for first, rx in rule.get("after", {}).items():
            if keep[0].startswith(first): at = re.search(rx, ours, re.M).end()
        out[at] = out.get(at, []) + keep
    pieces, prev = [], 0
    for at in sorted(out):
        pieces.append(ours[prev:at]); pieces.append("\n\n".join(out[at]) + "\n\n" if at < len(ours) else "\n\n" + "\n\n".join(out[at])); prev = at
        back += out[at]
    pieces.append(ours[prev:])
    return "".join(pieces), back, skipped, unsure


def in_order(ours, new):
    """Every paragraph of our text stands in the new text, in the same order."""
    at = 0
    for p in re.split(r"\n\n+", ours):
        p = p.strip("\n")
        if not p: continue
        k = new.find(p, at)
        if k < 0: return False
        at = k + len(p)
    return True


def split_even(title, body, lang, notes=False, at=None):
    """A play over the limit is cut into parts of about the same size, each cut before a chorus line; the notes
    are cut before a note."""
    if len(body) <= LIMIT: return [[title, body]]
    n = math.ceil(len(body) / LIMIT)
    # a cut before a chorus line, a scene, or a numbered chapter of a prose piece
    at = r"(?m)^\\\[\d+\\\]" if notes else at or rf"(?m)^(?:{CHORUS[lang]}|SCÈNE [^\n]+|### [IVXLC]+)\n\n"
    cuts = [m.start() for m in re.finditer(at, body)]
    while True:
        chosen, s = [], 0
        for k in range(1, n):
            target = len(body) * k // n
            c = min((x for x in cuts if x > s), key=lambda x: abs(x - target)); chosen.append(c); s = c
        parts = [body[a:b].strip("\n") for a, b in zip([0] + chosen, chosen + [len(body)])]
        if max(len(p) for p in parts) <= LIMIT: break
        n += 1
    return [[title if k == 0 else f"{title}, {PART[lang]} {k + 1}", p] for k, p in enumerate(parts)]


def cut(text, rule, lang):
    marks = []
    after = 0
    for rx, name in rule["plays"]:
        if rule.get("ordered"):  # scenes of the same name: each is the first one after the scene before it
            m = re.compile(rx, re.M).search(text, after); assert m, (rx, after); hits = [m.start()]; after = m.end()
        else:
            hits = [m.start() for m in re.finditer(rx, text, re.M)]
        if rule.get("first_hit"): hits = hits[:1]  # the play's title comes before a speaker of the same name
        assert len(hits) == 1, (rx, len(hits))
        marks.append((hits[0], name))
    notes = rule.get("notes")
    for rx, names in ([(notes, NOTES[lang])] if isinstance(notes, str) else notes or []):
        names = [names] if isinstance(names, str) else names
        hits = [m.start() for m in re.finditer(rx, text, re.M)]
        assert len(hits) == len(names), (rx, len(hits))
        marks += list(zip(hits, names))
    marks.sort()
    chapters = []
    front = text[:marks[0][0]].strip("\n")
    if len(front) > 2000: chapters.append([rule["front"], front])
    elif front: marks[0] = (0, marks[0][1])  # a title page alone stays with the first play
    for k, (at, name) in enumerate(marks):
        end = marks[k + 1][0] if k + 1 < len(marks) else len(text)
        chapters += split_even(name, text[at:end].strip("\n"), lang, notes=name.startswith(NOTES[lang]), at=rule.get("cut_at"))
    return chapters


def main():
    after = {json.loads(l)["id"]: json.loads(l) for l in gzip.open(sys.argv[1], "rt", encoding="utf-8")}
    live = {json.loads(l)["id"]: json.loads(l) for l in gzip.open(sys.argv[2], "rt", encoding="utf-8")}
    srcdir, beforedir = sys.argv[3], sys.argv[4]; only = sys.argv[5:] or list(BOOKS)
    os.makedirs(beforedir, exist_ok=True)
    rows, before, report = [], [], {}
    for i, rule in BOOKS.items():
        if i not in only: continue
        row, old_row = after[i], live[i]; lang = row["language"]
        ours = "\n\n".join(c["body"] for c in row["chapters"])
        src = "\n\n".join(piece(source_text(srcdir, n), rx) for n, rx in
                           [(x, None) if isinstance(x, int) else x for x in rule["src"]])
        if rule.get("src_end"):  # a piece after the last play that does not go back (see the rule's note)
            src = src[:re.search(rule["src_end"], src, re.M).start()]
        for a, b in rule.get("replace", []):  # a heading the grouping step made of two lines becomes two lines again
            assert ours.count(a) == 1, (i, a); ours = ours.replace(a, b)
        ours, joined = split_joined(ours, src, rule["plays"])
        text, back, skipped, unsure = restored(ours, src, rule)
        chapters = cut(text, rule, lang)
        new = "\n\n".join(b for _, b in chapters)
        # proof: against the live text, the only words added are those of the put-back paragraphs, and the only
        # words taken away are those decspeakers takes away ("parte 1" after a speaker's name)
        old = "\n\n".join(c["body"] for c in old_row["chapters"])
        # (counted as a bag of words, so that a word put back next to the same word cannot confuse a diff)
        cold, cnew = Counter(w.lower() for w in W.findall(old)), Counter(w.lower() for w in W.findall(new))
        want = [w.lower() for line in back for w in W.findall(line)]
        assert cnew - cold == Counter(want), (i, list((cnew - cold - Counter(want)).items())[:20], list((Counter(want) - (cnew - cold)).items())[:20])
        gone = cold - cnew
        assert set(gone) <= {"parte", "1"}, (i, list(gone.items())[:20])
        # and in order: our text, read paragraph by paragraph, is still there whole and in the same order
        assert in_order(ours, new), i
        assert max(len(b) for _, b in chapters) <= LIMIT, i
        out = dict(old_row); out.pop("hidden_in_countries", None)  # countries stay as they are: a whole row that repairs the text carries no country list (Quinn, 1 Jan 2027)
        out["chapters"] = [dict(title=t, body=b) for t, b in chapters]
        out["moves_from"] = 1; out["moves_md5"] = md5(as_stored(chapters[0][1], lang))
        if i in BLURB_NOTE:
            assert BLURB_NOTE[i] not in out["blurb"]; out["blurb"] = out["blurb"].rstrip() + " " + BLURB_NOTE[i]
        rows.append(out); before.append(old_row)
        report[i] = {"old": [c["title"] for c in old_row["chapters"]], "new": [(t, len(b)) for t, b in chapters],
                     "back": back, "skipped": skipped, "unsure": unsure, "joined": joined}
        print(i, len(old_row["chapters"]), "->", len(chapters), "chapters;", len(back), "paragraphs back,",
              len(want), "words;", joined, "joined headings split; left out:", len(skipped), "; unsure:", len(unsure))
    with gzip.open(os.path.join(B, "works-decplaysd.jsonl.gz"), "wt", encoding="utf-8") as f:
        # the translator's credit first, as a credit-only line (it fills an empty credit and never makes a book),
        # so the whole row after it finds the book the same way whether the credit was empty or not
        for i, (name, died) in CREDIT.items():
            r = next((x for x in rows if x["id"] == i), None)
            if r: f.write(json.dumps({k: r[k] for k in ("id", "author", "author_died", "language", "source_url", "title")}
                                     | {"details_only": True, "labels_only": True, "chapters": [], "translator_name": name,
                                        "translator_died_year": died, "translation_rights": "public_domain"},
                                     ensure_ascii=False) + "\n")
        for r in rows: f.write(json.dumps(r, ensure_ascii=False) + "\n")
    with gzip.open(os.path.join(beforedir, "decplaysd-before.jsonl.gz"), "wt", encoding="utf-8") as f:
        for r in before: f.write(json.dumps(r, ensure_ascii=False) + "\n")
    json.dump(report, open(os.path.join(beforedir, "decplaysd-report.json"), "w"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
