"""decspeaktitles: in the decspeakers books the grouping step had named chapters after speakers ("DIOTIME. –
MARCEL."). One chapter-title row per book gives neutral titles instead (coordinator, 1 Jan 2027):
- in a collection, the play a chapter starts in, then the plays that begin inside it;
- in a play with acts or scenes, the act or scene a chapter starts in;
- in a book with no such division, "Part 1, Part 2" in the book's language.
A chapter that starts inside a play or act is "<name>, part 2" and so on. The text does not change.
The book's markers (where a play, act or scene starts) are lines of the text, given per book below.
Usage: python3 build_decspeaktitles.py <live rows .jsonl.gz>"""
import gzip, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT = os.path.join(ROOT, "content", "classics", "bulk-2026-11", "works-decspeaktitles.jsonl.gz")
PART = {"en": "part", "fr": "partie", "es": "parte", "it": "parte", "nl": "deel", "sv": "del", "eo": "parto"}
WHOLE = {"en": "Part", "fr": "Partie", "es": "Parte", "nl": "Deel", "sv": "Del"}
START = 700  # a marker this near the start of a chapter counts as the chapter's start


def P(rx, label, kind="play"):
    return (re.compile(rx, re.M), label, kind)


def seq(rx, labels, kind="play"):
    return ("seq", re.compile(rx, re.M), labels, kind)


BOOKS = {
    "es-dec-comedias-tomo-1-de-3": {"markers": [
        P(r"^### LOS ACARNIENSES\.: Noticia", "Los acarnienses"), P(r"^FIN DE LOS ACARNIENSES\.$", "Los caballeros"),
        P(r"^FIN DE LOS CABALLEROS\.$", "Las nubes"), P(r"^### LAS AVISPAS\.: Noticia", "Las avispas"),
        P(r"^### LA PAZ\.: Noticia", "La paz"), P(r"^### LAS AVES\.: Noticia", "Las aves"),
        P(r"^### LISÍSTRATA\.: Noticia", "Lisístrata"), P(r"^### LAS FIESTAS DE CERES", "Las fiestas de Ceres y Proserpina"),
        P(r"^### LAS RANAS\.: Noticia", "Las ranas"), P(r"^### LAS JUNTERAS\.: Noticia", "Las junteras"),
        P(r"^FIN DE LAS JUNTERAS\.$", "Pluto")]},
    "fr-dec-aristophane-traduction-nouvelle-tome-premier": {"markers": [
        P(r"^### LES AKHARNIENS: \(L'An", "Les Akharniens"), P(r"^### LES CHEVALIERS: \(L'An", "Les Chevaliers"),
        P(r"^### LES NUÉES: \(L'An", "Les Nuées"), P(r"^### LES GUÊPES: \(L'An", "Les Guêpes"),
        P(r"^### LA PAIX: \(L'An", "La Paix")]},
    "fr-dec-aristophane-traduction-nouvelle-tome-second": {"markers": [
        P(r"^### LES OISEAUX: \(L'An", "Les Oiseaux"), P(r"^### LYSISTRATA: \(L'An", "Lysistrata"),
        P(r"^### LES FEMMES AUX FÊTES DE DÈMÈTÈR", "Les Femmes aux fêtes de Dèmètèr"),
        P(r"^### LES GRENOUILLES: \(L'An", "Les Grenouilles"), P(r"^### L'ASSEMBLÉE DES FEMMES: \(L'An", "L'Assemblée des femmes"),
        P(r"^FIN DES EKKLÈSIAZOUSES$", "Ploutos")]},
    "es-dec-obras-dramaticas-de-euripides-1-de-3": {"front": "Hécuba", "markers": [
        seq(r"^PERSONAJES$", ["Hipólito", "Las fenicias", "Orestes", "Alcestis", "Medea"])]},
    "es-dec-obras-dramaticas-de-euripides-2-de-3": {"markers": [
        seq(r"^PERSONAJES$", ["Las troyanas", "Heracles furioso", "Electra", "Ifigenia en Áulide", "Ifigenia en Táuride", "Helena"])]},
    "es-dec-obras-dramaticas-de-euripides-3-de-3": {"markers": [
        seq(r"^PERSONAJES$", ["Ion", "Andrómaca", "Las suplicantes", "Las bacantes", "Los Heráclidas", "Reso", "El cíclope"])]},
    "en-dec-specimens-of-greek-tragedy-aeschylus-and-sophocles": {"front": "Prometheus Bound", "markers": [
        P(r"^THE PERSIANS$", "The Persians"), P(r"^THE SEVEN AGAINST THEBES\.$", "The Seven against Thebes"),
        P(r"^### LINES 1-39\.: The Watchman\.$", "Agamemnon"), P(r"^THE CHOEPHOROE$", "The Choephoroe"),
        P(r"^THE EUMENIDES$", "The Eumenides"), P(r"^OEDIPUS THE KING\.$", "Oedipus the King"),
        P(r"^OEDIPUS AT COLONUS\.$", "Oedipus at Colonus"), P(r"^### LINES 1-99\.: Antigone\.$", "Antigone"),
        P(r"^### LINES 284-330\.: Tecmessa\.$", "Ajax"), P(r"^### LINES 660-822\.: Paedagogos\.$", "Electra"),
        P(r"^THE TRACHINIAE\.$", "The Trachiniae"), P(r"^### LINES 1-134\.: Ulysses\.$", "Philoctetes")]},
    "en-dec-faust-part-1-translated-into-english-in-the-original-metres": {"front": "Dedication, prelude and prologue", "markers": [
        P(r"^### (?P<r>[IVXL]+): (?P<n>.+)$", None, "part"), P(r"^### V$", "V: Auerbach's Cellar", "part"),
        P(r"^### DONJON$", "XVIII: Donjon", "part"), P(r"^### CATHEDRAL$", "XX: Cathedral", "part"),
        P(r"^### DREARY DAY: A Field$", "XXIII: Dreary Day", "part"), P(r"^### DUNGEON: Faust$", "XXV: Dungeon", "part")]},
    "fr-dec-la-coupe-lupo-liverani-le-toast-garnier-le-contrebandier-la": {"only": [1, 5, 6, 7, 9, 10], "markers": [
        P(r"^### LA COUPE: Féerie$", "La Coupe"), P(r"^### DRAME EN TROIS ACTES: Préface$", "Lupo Liverani"),
        P(r"^### LE TOAST$", "Le Toast"), P(r"^### LE CONTREBANDIER: Histoire Lyrique$", "Le Contrebandier"),
        P(r"^### LA RÊVERIE A PARIS", "La Rêverie à Paris")]},
    "en-dec-anathema-a-tragedy-in-seven-scenes": {"markers": [
        P(r"^### CHARACTERS$", "Characters", "part"), P(r"^### ACT ONE$", "Act One", "part"), P(r"^### ACT TWO\.$", "Act Two", "part"),
        P(r"^### ACT THREE$", "Act Three", "part"), P(r"^### ACT FOUR$", "Act Four", "part"), P(r"^### ACT FIVE\.$", "Act Five", "part"),
        P(r"^### CURTAIN\.: Epilogue\.$", "Epilogue", "part")]},
    "fr-dec-entretien-dun-pere-avec-ses-enfants": {"markers": [
        P(r"^### DU DANGER DE SE METTRE AU-DESSUS DES LOIS\.$", "Du danger de se mettre au-dessus des lois", "part")]},
    "en-dec-dialogues-on-the-supersensual-life": {"front": "Dialogue I", "markers": [
        P(r"^### DIALOGUE II$", "Dialogue II", "part"), P(r"^### DIALOGUE III$", "Dialogue III", "part"),
        P(r"^### DIALOGUE IV", "Dialogue IV", "part")]},
    "eo-dec-ifigenio-en-taurido": {"front": "Akto unua", "markers": [
        P(r"^AKTO (?P<n>DUA|TRIA|KVARA|KVINA)\.$", None, "part")]},
    "fr-dec-de-lallemagne-t-1": {"front": "Préface", "only": [21, 22, 24, 26, 27], "markers": [
        P(r"^### CHAPITRE (?P<n>[A-Z]+)$", None, "part")]},
    "en-dec-limbo-and-other-essays-to-which-is-now-added-ariadne-in-mant": {"front": "Limbo", "only": [8, 9, 10], "markers": [
        P(r"^ARIADNE IN MANTUA$", "Ariadne in Mantua", "part"), P(r"^### DRAMATIS PERSONAE$", "Ariadne in Mantua", "part"),
        P(r"^### ACT (?P<n>I|II|III|IV|V)$", None, "part")]},
    "nl-dec-lucifer-treurspel": {"front": "Lucifer", "only": [3, 4, 5, 6, 7, 8], "markers": [
        P(r"^### INHOUD$", "Het eerste bedrijf", "part"),
        P(r"^HET (?P<n>EERSTE|TWEEDE|DERDE|VIERDE|VIJFDE) BEDRIJF$", None, "part")]},
    "fr-dec-francia-un-bienfait-nest-jamais-perdu": {"fixed": {4: "III, partie 2"}},
    "it-dec-lumie-di-sicilia-commedia-in-un-atto": {"fixed": {1: "Lumìe di Sicilia"}},
    "sv-dec-helena": {"whole": True}, "sv-dec-orestes": {"whole": True},
    "hu-dec-a-trachisi-nok": {"fixed": {1: "1. rész", 2: "2. rész", 3: "3. rész"}},
}
for i in ["fr-dec-jacques-le-fataliste-et-son-maitre", "fr-dec-francois-le-bossu", "fr-dec-dante-et-goethe-dialogues",
          "es-dec-fausto-primera-parte", "nl-dec-faust-dramatisch-dichtstuk-van-goethe-deel-1", "fr-dec-les-enfants-des-tuileries",
          "en-dec-faust", "fr-dec-jean-qui-grogne-et-jean-qui-rit", "en-dec-circe", "fr-dec-pauvre-blaise"]:
    BOOKS[i] = {"whole": True}
NAMED = {"ACT": "Act", "AKTO": "Akto", "CHAPITRE": "Chapitre", "HET": "Het"}


def label_of(m, label, rx):
    if label: return label
    g = m.groupdict()
    if "r" in g:
        words = g["n"].replace("’S ", "’s ").split(" ")
        words = [words[0]] + [w.lower() if w in ("The", "And", "At", "Of", "A", "In") else w for w in words[1:]]
        return f"{g['r']}: {' '.join(words)}"
    word = rx.pattern.split("(?P")[0].lstrip("^").replace("### ", "").strip()
    n = g["n"].lower() if word in ("AKTO", "HET") else g["n"]
    if word == "HET": return f"Het {n} bedrijf"
    return f"{NAMED[word]} {n}"


def markers(rule, bodies):
    found = []  # (chapter index, offset, label, kind)
    for spec in rule.get("markers", []):
        if spec[0] == "seq":
            _, rx, labels, kind = spec; hits = [(k, m.start()) for k, b in enumerate(bodies) for m in rx.finditer(b)]
            assert len(hits) == len(labels), (rx.pattern, len(hits), len(labels))
            found += [(k, o, lab, kind) for (k, o), lab in zip(hits, labels)]
        else:
            rx, label, kind = spec
            hits = [(k, m.start(), label_of(m, label, rx), kind) for k, b in enumerate(bodies) for m in rx.finditer(b)]
            assert hits, rx.pattern
            found += hits
    return sorted(found)


def titles(row, rule):
    lang = row["language"]; bodies = [c["body"] for c in row["chapters"]]; n = len(bodies)
    if rule.get("whole"): return [f"{WHOLE[lang]} {k + 1}" for k in range(n)]
    if "fixed" in rule: return [rule["fixed"].get(k + 1, c["title"]) for k, c in enumerate(row["chapters"])]
    found = markers(rule, bodies)
    out, current, cont = [], rule.get("front"), 1
    for k in range(n):
        here = [f for f in found if f[0] == k]
        starts = [f for f in here if f[1] < START]
        inner = [f for f in here if f[1] >= START]
        if starts:
            current, cont = starts[-1][2], 1; title = current
        elif k == 0 and current:
            title = current
        else:
            assert current, (row["id"], k + 1)
            cont += 1; title = f"{current}, {PART[lang]} {cont}"
        plays = [f[2] for f in inner if f[3] == "play" and f[2] != current]
        if plays: title = " – ".join([title] + plays)
        if inner: current, cont = inner[-1][2], 1
        out.append(title)
    return out


def main():
    live = {json.loads(l)["id"]: json.loads(l) for l in gzip.open(sys.argv[1], "rt", encoding="utf-8")}
    rows = []
    for i, rule in BOOKS.items():
        row = live[i]; new = titles(row, rule); only = rule.get("only")
        if only: new = [t if k + 1 in only else c["title"] for k, (c, t) in enumerate(zip(row["chapters"], new))]
        changed = [t for c, t in zip(row["chapters"], new) if c["title"] != t]
        assert len(set(changed)) == len(changed) and not set(changed) & {c["title"] for c in row["chapters"]}, (i, changed)
        changes = [{"number": k + 1, "from": c["title"], "to": t} for k, (c, t) in enumerate(zip(row["chapters"], new)) if c["title"] != t]
        order = {"author": row["author"], **({"translator_name": row["translator_name"]} if row.get("translator_name") else {})}
        order.update({"title": row["title"], "language": row["language"], "chapters": changes,
                      "reason": "neutral chapter titles by play, act or part (coordinator 1 Jan 2027)"})
        rows.append({"chapter_title_by_address": order})
        print(f"## {i}")
        for c in changes: print(f"   {c['number']}: {c['from'][:60]}  →  {c['to']}")
    with gzip.open(OUT, "wt", encoding="utf-8") as f:
        for r in rows: f.write(json.dumps(r, ensure_ascii=False) + "\n")
    print(len(rows), "books,", sum(len(r["chapter_title_by_address"]["chapters"]) for r in rows), "titles")


if __name__ == "__main__":
    main()
