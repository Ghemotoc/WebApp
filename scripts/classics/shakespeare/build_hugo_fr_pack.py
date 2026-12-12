"""Build the French Shakespeare pack (F.-V. Hugo's translation) from saved fr.wikisource pages.

What it is for: the French editions of Shakespeare's plays and poems (Robert, 12 Dec 2026: all of
Shakespeare, then the translations). François-Victor Hugo died in 1873, so the translation is in
the public domain everywhere. Only pages Wikisource has typed in to the end ("FIN DE …") go in:
seven plays (Othello, Le Roi Lear, La Tempête, Le Songe d'une nuit d'été, Peines d'amour perdues,
Roméo et Juliette, Troïlus et Cressida) stop part-way and stay out until they are finished.
Who calls it: a person, once:
python3 -I scripts/classics/shakespeare/build_hugo_fr_pack.py <pages dir> <English packs dir> content/classics/bulk-2026-11/works-shakespearefr.jsonl.gz
where <pages dir> holds en-<english id>.html, one saved page per work.
What it calls: build_hugo_fr.convert() and convert_poem(); the English packs only for each work's
age rating, genres and tags, so the French edition is rated like the English one.
"""
import glob
import gzip
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_hugo_fr import PlayError, convert, convert_poem  # noqa: E402

TRANSLATOR = "François-Victor Hugo"
SOURCE = "https://fr.wikisource.org/w/index.php?oldid="

# English id (without "en-") -> (French title, French blurb). Poems are marked with kind "poem".
WORKS = {
    "alls-well-that-ends-well": ("Tout est bien qui finit bien", "Hélène, fille de médecin, guérit le roi de France et obtient d’épouser Bertrand, qui la fuit aussitôt."),
    "antony-and-cleopatra": ("Antoine et Cléopâtre", "Marc Antoine, l’un des maîtres de Rome, perd l’empire pour l’amour de la reine d’Égypte."),
    "as-you-like-it": ("Comme il vous plaira", "Bannie de la cour, Rosalinde se déguise en garçon et retrouve Orlando dans la forêt des Ardennes."),
    "coriolanus": ("Coriolan", "Héros de guerre trop fier pour flatter le peuple, Coriolan est chassé de Rome et marche contre elle."),
    "cymbeline": ("Cymbeline", "La fille du roi de Bretagne, accusée à tort d’infidélité, fuit déguisée en garçon dans les montagnes du pays de Galles."),
    "edward-iii": ("Édouard III", "Le roi d’Angleterre résiste à sa passion pour une comtesse, puis mène la guerre en France avec le Prince Noir."),
    "hamlet": ("Hamlet", "Le spectre de son père apprend au prince de Danemark qu’il a été assassiné par son oncle, désormais roi."),
    "henry-iv-part-i": ("Henry IV, première partie", "Le prince Henry court les tavernes avec Falstaff pendant que Hotspur prépare la révolte contre son père."),
    "henry-iv-part-ii": ("Henry IV, deuxième partie", "Le vieux roi se meurt, la rébellion couve encore et le prince Henry doit choisir entre Falstaff et la couronne."),
    "henry-v": ("Henry V", "Devenu roi, l’ancien compagnon de Falstaff conduit son armée en France jusqu’à la bataille d’Azincourt."),
    "henry-vi-part-i": ("Henry VI, première partie", "Après la mort de Henry V, l’Angleterre perd la France face à Jeanne d’Arc tandis que ses lords se déchirent."),
    "henry-vi-part-ii": ("Henry VI, deuxième partie", "Autour d’un roi trop doux, York, Suffolk et la reine Marguerite complotent, et Jack Cade soulève le peuple."),
    "henry-vi-part-iii": ("Henry VI, troisième partie", "La guerre des Deux-Roses éclate : York et Lancastre se disputent la couronne, et Richard de Glocester attend son heure."),
    "henry-viii": ("Henry VIII", "La chute du cardinal Wolsey, le divorce de la reine Catherine et le mariage du roi avec Anne Boleyn."),
    "julius-caesar": ("Jules César", "Brutus et Cassius assassinent César pour sauver la République, puis affrontent la colère de Rome."),
    "king-john": ("Le Roi Jean", "Le roi Jean défend une couronne contestée contre la France, le pape et le jeune Arthur, son neveu."),
    "macbeth": ("Macbeth", "Trois sorcières promettent la couronne d’Écosse à Macbeth, et sa femme le pousse à tuer le roi Duncan."),
    "measure-for-measure": ("Mesure pour mesure", "À Vienne, le rigide Angelo condamne un jeune homme à mort, puis offre sa grâce à la sœur du condamné en échange de son honneur."),
    "much-ado-about-nothing": ("Beaucoup de bruit pour rien", "Béatrice et Bénédict se moquent de l’amour, tandis qu’une calomnie menace le mariage de Claudio et de Héro."),
    "pericles": ("Périclès, prince de Tyr", "Périclès erre de port en port, perd sa femme et sa fille dans les tempêtes, puis les retrouve."),
    "richard-ii": ("Richard II", "Le roi Richard bannit son cousin Bolingbroke, qui revient prendre sa couronne."),
    "richard-iii": ("Richard III", "Richard de Glocester ment, trahit et tue pour monter sur le trône d’Angleterre."),
    "the-comedy-of-errors": ("La Comédie des erreurs", "Deux paires de jumeaux séparés à la naissance se retrouvent sans le savoir dans la même ville, le même jour."),
    "the-merchant-of-venice": ("Le Marchand de Venise", "Antonio emprunte à Shylock en gageant une livre de sa chair, et Portia se déguise en juriste pour le sauver."),
    "the-merry-wives-of-windsor": ("Les Joyeuses Épouses de Windsor", "Falstaff courtise deux bourgeoises de Windsor à la fois, et elles décident de lui donner une leçon."),
    "the-taming-of-the-shrew": ("La Sauvage apprivoisée", "Petruchio épouse Catharina, la fille la plus rebelle de Padoue, et entreprend de la soumettre."),
    "the-two-gentlemen-of-verona": ("Les Deux Gentilshommes de Vérone", "Deux amis partent pour Milan, et l’un trahit l’autre pour la femme qu’il aime."),
    "the-two-noble-kinsmen": ("Les Deux Nobles Parents", "Deux cousins inséparables, prisonniers à Athènes, tombent amoureux de la même femme."),
    "the-winters-tale": ("Le Conte d’hiver", "Rongé par une jalousie sans cause, le roi de Sicile perd sa femme et sa fille, puis les retrouve seize ans plus tard."),
    "timon-of-athens": ("Timon d’Athènes", "Timon donne tout à ses amis, se retrouve ruiné et seul, et finit par haïr le genre humain."),
    "titus-andronicus": ("Titus Andronicus", "Le général romain Titus et la reine des Goths, Tamora, se vengent l’un de l’autre dans le sang."),
    "twelfth-night": ("Le Soir des rois ou Ce que vous voudrez", "Naufragée en Illyrie, Viola se déguise en page et sert le duc qu’elle aime, auprès de la comtesse qu’il aime."),
    "venus-and-adonis": ("Vénus et Adonis", "La déesse de l’amour supplie le jeune chasseur Adonis, qui ne pense qu’à la chasse au sanglier.", "poem"),
    "the-rape-of-lucrece": ("Le Viol de Lucrèce", "Violée par Tarquin, la Romaine Lucrèce choisit la mort, et sa vengeance renverse les rois de Rome.", "poem"),
    "sonnets": ("Sonnets", "Les cent cinquante-quatre sonnets de Shakespeare en prose, classés par François-Victor Hugo : l’ami, la dame brune, le temps et la mort.", "poem"),
    "the-passionate-pilgrim": ("Le Pèlerin passionné", "Un recueil de courts poèmes d’amour publié sous le nom de Shakespeare en 1599.", "poem"),
    "the-phoenix-and-the-turtle": ("Le Phénix et la Colombe", "Les oiseaux célèbrent les funérailles du phénix et de la colombe, unis par un amour parfait.", "poem"),
    "a-lover-s-complaint": ("Les Plaintes d’une amoureuse", "Au bord d’une rivière, une jeune femme raconte comment un séducteur l’a trompée.", "poem"),
}
# The English packs name the Sonnets differently.
ENGLISH_ID = {"sonnets": "en-shakespeare-s-sonnets"}


def slug(text):
    """A plain-ASCII id part from a French title ("Le Conte d’hiver" -> "le-conte-d-hiver")."""
    import unicodedata

    text = unicodedata.normalize("NFKD", text.replace("œ", "oe").replace("’", " ")).encode("ascii", "ignore").decode()
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")


def english_works(packs_dir):
    """English id -> pack entry, for the rating, genres and tags."""
    found = {}
    for path in glob.glob(os.path.join(packs_dir, "*.jsonl.gz")):
        with gzip.open(path, "rt", encoding="utf-8") as pack:
            for line in pack:
                work = json.loads(line)
                if work.get("author") == "William Shakespeare" and work.get("language") == "en":
                    found[work["id"]] = work
    return found


def page_details(page_html):
    """The page's revision id (for a permanent link) and the year of its printed volume."""
    revision = re.search(r'"wgRevisionId":(\d+)', page_html).group(1)
    years = re.findall(r"Pagnerre, (18\d\d), tome", page_html)
    year = max(set(years), key=years.count)
    return revision, int(year)


def build_one(key, meta, page_html, english):
    """One pack entry, or PlayError when the page is only partly typed in."""
    title, blurb = meta[0], meta[1]
    kind = meta[2] if len(meta) > 2 else "play"
    if kind == "play":
        chapters, unknown, _ = convert(page_html)
        if unknown:
            raise PlayError(f"blocks the converter doesn't know: {unknown[:3]}")
    else:
        chapters = convert_poem(page_html, 40 if key == "sonnets" else 0)
        for chapter in chapters:
            # The page's own heading in capitals becomes the French title; a poem with no
            # dedication has its one chapter named after the poem.
            if chapter["title"].lower() == title.lower() or len(chapters) == 1:
                chapter["title"] = title
    revision, year = page_details(page_html)
    return {
        "id": "tr-fr-" + slug(title),
        "title": title,
        "author": "William Shakespeare",
        "author_died": 1616,
        "language": "fr",
        "kind": kind,
        "category": "plays" if kind == "play" else "poetry",
        "rating": english.get("rating", "13_plus"),
        "first_published": year,
        "blurb": blurb,
        "source_title": f"Wikisource, CC BY-SA 4.0; formatting adapted; translated by {TRANSLATOR} ({year})",
        "source_url": SOURCE + revision,
        "hidden_in_countries": [],
        "genres": english.get("genres", ["plays" if kind == "play" else "poetry"]),
        "tags": english.get("tags", []),
        "translator_name": TRANSLATOR,
        "translator_died_year": 1873,
        "original_language": "en",
        "translation_rights": "public_domain",
        "chapters": chapters,
    }


def main(pages_dir, packs_dir, out_path):
    english = english_works(packs_dir)
    entries, held = [], []
    for key, meta in WORKS.items():
        page_html = open(os.path.join(pages_dir, f"en-{key}.html"), encoding="utf-8").read()
        english_entry = english.get(ENGLISH_ID.get(key, "en-" + key), {})
        if not english_entry:
            print("no English entry for", key, file=sys.stderr)
        try:
            entries.append(build_one(key, meta, page_html, english_entry))
        except PlayError as problem:
            held.append((key, str(problem)))
    with gzip.open(out_path, "wt", encoding="utf-8") as out:
        for entry in entries:
            out.write(json.dumps(entry, ensure_ascii=False) + "\n")
    print(f"{len(entries)} works written to {out_path}; held: {held}")


if __name__ == "__main__":
    main(*sys.argv[1:4])
