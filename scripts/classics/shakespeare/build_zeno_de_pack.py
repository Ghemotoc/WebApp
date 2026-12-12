"""Build the German Shakespeare pack (the Schlegel-Tieck translation) from saved zeno.org pages.

What it is for: the German editions of Shakespeare's plays (Robert, 12 Dec 2026, 16:18 UTC card:
"Allow zeno.org, load all plays"). zeno.org resets connections from cloud machines, so the pages
were saved on Robert's Mac (one page a request, two seconds apart) and the converter reads the
saved copies. zeno.org has 38 plays: every play except Edward III, which the Schlegel-Tieck
edition never had. Each play names its own translator; all died long before 1955, so every
translation is free everywhere.
Who calls it: a person, once:
python3 -I scripts/classics/shakespeare/build_zeno_de_pack.py <pages dir> <English packs dir> content/classics/bulk-2026-11/works-shakespearede.jsonl.gz
What it calls: build_zeno_de.convert_play(); the English packs only for each play's age rating,
so the German edition is rated like the English one; genres and tags come from the English
play's line in content/classics/tags/classic-tags.jsonl.
"""
import glob
import gzip
import json
import os
import re
import sys
import unicodedata

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_zeno_de import PlayError, convert_play  # noqa: E402

SCHLEGEL = ("August Wilhelm Schlegel", 1845)
DOROTHEA = ("Dorothea Tieck", 1841)
BAUDISSIN = ("Wolf Graf Baudissin", 1878)
LUDWIG = ("Ludwig Tieck", 1853)
GELBCKE = ("Ferdinand Adolf Gelbcke", 1892)

# zeno.org folder -> (English id, German title, translator, first printed, zeno permalink id, German blurb).
# Translators and first printings are from each play's own page on zeno.org ("Die vorliegende
# Übersetzung stammt von …. Erstdruck in: …").
WORKS = {
    "Historien__K%C3%B6nig+Johann": ("king-john", "König Johann", SCHLEGEL, 1799, "20005688329", "König Johann verteidigt eine umstrittene Krone gegen Frankreich, den Papst und seinen jungen Neffen Arthur."),
    "Historien__K%C3%B6nig+Richard+II.": ("richard-ii", "König Richard II.", SCHLEGEL, 1799, "2000568854X", "König Richard verbannt seinen Vetter Bolingbroke, der zurückkehrt und ihm die Krone nimmt."),
    "Historien__K%C3%B6nig+Heinrich+IV.+Erster+Teil": ("henry-iv-part-i", "König Heinrich IV. Erster Teil", SCHLEGEL, 1800, "20005688795", "Prinz Heinrich zecht mit Falstaff in den Schenken, während Heißsporn Percy den Aufstand gegen seinen Vater plant."),
    "Historien__K%C3%B6nig+Heinrich+IV.+Zweiter+Teil": ("henry-iv-part-ii", "König Heinrich IV. Zweiter Teil", SCHLEGEL, 1800, "2000568904X", "Der alte König stirbt, der Aufstand schwelt weiter, und Prinz Heinrich muss zwischen Falstaff und der Krone wählen."),
    "Historien__K%C3%B6nig+Heinrich+V.": ("henry-v", "König Heinrich V.", SCHLEGEL, 1801, "20005689309", "Der einstige Zechbruder Falstaffs ist König geworden und führt sein Heer nach Frankreich bis zur Schlacht bei Agincourt."),
    "Historien__K%C3%B6nig+Heinrich+VI.+Erster+Teil": ("henry-vi-part-i", "König Heinrich VI. Erster Teil", SCHLEGEL, 1801, "20005689597", "Nach dem Tod Heinrichs V. verliert England Frankreich an Johanna von Orléans, während seine Lords einander bekriegen."),
    "Historien__K%C3%B6nig+Heinrich+VI.+Zweiter+Teil": ("henry-vi-part-ii", "König Heinrich VI. Zweiter Teil", SCHLEGEL, 1801, "20005689929", "Um einen allzu sanften König spinnen York, Suffolk und Königin Margareta ihre Ränke, und Jack Cade wiegelt das Volk auf."),
    "Historien__K%C3%B6nig+Heinrich+VI.+Dritter+Teil": ("henry-vi-part-iii", "König Heinrich VI. Dritter Teil", SCHLEGEL, 1801, "20005690226", "Der Krieg der Rosen bricht aus: York und Lancaster kämpfen um die Krone, und Richard von Gloster wartet auf seine Stunde."),
    "Historien__K%C3%B6nig+Richard+III.": ("richard-iii", "König Richard III.", SCHLEGEL, 1810, "20005690560", "Richard von Gloster lügt, verrät und mordet sich auf den englischen Thron."),
    "Historien__K%C3%B6nig+Heinrich+VIII.": ("henry-viii", "König Heinrich VIII.", BAUDISSIN, 1818, "20005690862", "Der Sturz Kardinal Wolseys, die Scheidung von Königin Katharina und die Heirat des Königs mit Anna Bullen."),
    "Kom%C3%B6dien__Die+Kom%C3%B6die+der+Irrungen": ("the-comedy-of-errors", "Die Komödie der Irrungen", BAUDISSIN, 1831, "20005683947", "Zwei Zwillingspaare, bei der Geburt getrennt, landen am selben Tag in derselben Stadt, ohne voneinander zu wissen."),
    "Kom%C3%B6dien__Der+Widerspenstigen+Z%C3%A4hmung": ("the-taming-of-the-shrew", "Der Widerspenstigen Zähmung", BAUDISSIN, 1831, "20005684102", "Petruchio heiratet Katharina, die widerspenstigste Tochter Paduas, und macht sich daran, sie zu zähmen."),
    "Kom%C3%B6dien__Die+beiden+Veroneser": ("the-two-gentlemen-of-verona", "Die beiden Veroneser", DOROTHEA, 1832, "20005684285", "Zwei Freunde reisen nach Mailand, und der eine verrät den anderen um der Frau willen, die dieser liebt."),
    "Kom%C3%B6dien__Liebes+Leid+und+Lust": ("loves-labours-lost", "Liebes Leid und Lust", BAUDISSIN, 1832, "20005684544", "Der König von Navarra und seine Freunde schwören drei Jahre lang allen Frauen ab, bis die Prinzessin von Frankreich mit ihren Damen eintrifft."),
    "Kom%C3%B6dien__Ein+Sommernachtstraum": ("a-midsummer-night-s-dream", "Ein Sommernachtstraum", SCHLEGEL, 1797, "20005684684", "In einem Wald bei Athen verwirren Elfen die Herzen zweier Liebespaare, und eine Handwerkertruppe probt ihr Stück."),
    "Kom%C3%B6dien__Der+Kaufmann+von+Venedig": ("the-merchant-of-venice", "Der Kaufmann von Venedig", SCHLEGEL, 1799, "2000568482X", "Antonio leiht sich Geld bei Shylock und verpfändet ein Pfund seines Fleisches; Porzia verkleidet sich als Rechtsgelehrter, um ihn zu retten."),
    "Kom%C3%B6dien__Die+lustigen+Weiber+von+Windsor": ("the-merry-wives-of-windsor", "Die lustigen Weiber von Windsor", BAUDISSIN, 1832, "20005685079", "Falstaff macht zwei Bürgersfrauen in Windsor zugleich den Hof, und die beiden beschließen, ihm eine Lehre zu erteilen."),
    "Kom%C3%B6dien__Viel+L%C3%A4rmen+um+nichts": ("much-ado-about-nothing", "Viel Lärmen um nichts", BAUDISSIN, 1830, "20005685362", "Beatrice und Benedikt spotten über die Liebe, während eine Verleumdung die Hochzeit von Claudio und Hero bedroht."),
    "Kom%C3%B6dien__Wie+es+euch+gef%C3%A4llt": ("as-you-like-it", "Wie es euch gefällt", SCHLEGEL, 1799, "20005685591", "Vom Hof verbannt, verkleidet sich Rosalinde als junger Mann und trifft Orlando im Ardennerwald wieder."),
    "Kom%C3%B6dien__Was+ihr+wollt": ("twelfth-night", "Was ihr wollt", SCHLEGEL, 1797, "20005685885", "Nach einem Schiffbruch in Illyrien verkleidet sich Viola als Page und dient dem Herzog, den sie liebt, bei der Gräfin, die er liebt."),
    "Kom%C3%B6dien__Troilus+und+Cressida": ("troilus-and-cressida", "Troilus und Cressida", BAUDISSIN, 1832, "20005686121", "Im belagerten Troja schwören Troilus und Cressida einander Treue, bis Cressida ins Lager der Griechen gegeben wird."),
    "Kom%C3%B6dien__Ende+gut,+alles+gut": ("alls-well-that-ends-well", "Ende gut, alles gut", BAUDISSIN, 1832, "2000568644X", "Helena, die Tochter eines Arztes, heilt den König von Frankreich und darf Bertram heiraten, der sogleich vor ihr flieht."),
    "Kom%C3%B6dien__Ma%C3%9F+f%C3%BCr+Ma%C3%9F": ("measure-for-measure", "Maß für Maß", BAUDISSIN, 1831, "20005686741", "In Wien verurteilt der strenge Angelo einen jungen Mann zum Tod und bietet dessen Schwester Gnade gegen ihre Ehre."),
    "Kom%C3%B6dien__Perikles": ("pericles", "Perikles, Fürst von Tyrus", LUDWIG, 1811, "20005686970", "Perikles irrt von Hafen zu Hafen, verliert Frau und Tochter in den Stürmen und findet sie wieder."),
    "Kom%C3%B6dien__Cymbeline": ("cymbeline", "Cymbeline", DOROTHEA, 1832, "20005687330", "Die Tochter des Königs von Britannien wird zu Unrecht der Untreue beschuldigt und flieht, als Junge verkleidet, in die Berge von Wales."),
    "Kom%C3%B6dien__Das+Winterm%C3%A4rchen": ("the-winters-tale", "Das Wintermärchen", DOROTHEA, 1832, "20005687675", "Von grundloser Eifersucht zerfressen, verliert der König von Sizilien Frau und Tochter und findet sie sechzehn Jahre später wieder."),
    "Kom%C3%B6dien__Der+Sturm": ("the-tempest", "Der Sturm", SCHLEGEL, 1798, "20005687853", "Auf seiner Insel lässt der Zauberer Prospero seine alten Feinde Schiffbruch erleiden, um sein Herzogtum zurückzugewinnen."),
    "Kom%C3%B6dien__Die+beiden+edlen+Vettern": ("the-two-noble-kinsmen", "Die beiden edlen Vettern", GELBCKE, 1890, "20005687993", "Zwei unzertrennliche Vettern, Gefangene in Athen, verlieben sich in dieselbe Frau."),
    "Trag%C3%B6dien__Titus+Andronicus": ("titus-andronicus", "Titus Andronicus", BAUDISSIN, 1831, "20005691117", "Der römische Feldherr Titus und die Gotenkönigin Tamora rächen sich blutig aneinander."),
    "Trag%C3%B6dien__Romeo+und+Julia": ("romeo-and-juliet", "Romeo und Julia", SCHLEGEL, 1797, "20005691338", "Romeo und Julia, Kinder zweier verfeindeter Familien in Verona, lieben sich heimlich, und ihre Liebe endet im Tod."),
    "Trag%C3%B6dien__Julius+C%C3%A4sar": ("julius-caesar", "Julius Cäsar", SCHLEGEL, 1797, "2000569163X", "Brutus und Cassius ermorden Cäsar, um die Republik zu retten, und bekommen den Zorn Roms zu spüren."),
    "Trag%C3%B6dien__Hamlet.+Prinz+von+D%C3%A4nemark": ("hamlet", "Hamlet, Prinz von Dänemark", SCHLEGEL, 1798, "20005691877", "Der Geist seines Vaters verrät dem Prinzen von Dänemark, dass er von seinem Onkel ermordet wurde, der nun König ist."),
    "Trag%C3%B6dien__Othello": ("othello", "Othello", BAUDISSIN, 1832, "2000569213X", "Der Feldherr Othello heiratet heimlich Desdemona, und sein Fähnrich Jago vergiftet ihn mit Eifersucht."),
    "Trag%C3%B6dien__K%C3%B6nig+Lear": ("king-lear", "König Lear", BAUDISSIN, 1832, "20005692342", "Der alte König Lear teilt sein Reich unter den Töchtern auf, die ihm am schönsten schmeicheln, und verstößt die eine, die ihn wirklich liebt."),
    "Trag%C3%B6dien__Macbeth": ("macbeth", "Macbeth", DOROTHEA, 1832, "20005692660", "Drei Hexen versprechen Macbeth die Krone Schottlands, und seine Frau treibt ihn zum Mord an König Duncan."),
    "Trag%C3%B6dien__Antonius+und+Cleopatra": ("antony-and-cleopatra", "Antonius und Cleopatra", BAUDISSIN, 1831, "20005692989", "Mark Anton, einer der Herren Roms, verliert das Weltreich aus Liebe zur Königin von Ägypten."),
    "Trag%C3%B6dien__Coriolanus": ("coriolanus", "Coriolanus", DOROTHEA, 1831, "2000569342X", "Der Kriegsheld Coriolanus ist zu stolz, um dem Volk zu schmeicheln, wird aus Rom verbannt und zieht gegen seine Stadt."),
    "Trag%C3%B6dien__Timon+von+Athen": ("timon-of-athens", "Timon von Athen", DOROTHEA, 1832, "20005693764", "Timon verschenkt alles an seine Freunde, steht ruiniert und allein da und beginnt, die Menschen zu hassen."),
}
EDITION = "William Shakespeare: Sämtliche Werke in vier Bänden, Berlin: Aufbau, 1975"


def slug(text):
    """A plain-ASCII id part from a German title ("Der Widerspenstigen Zähmung" -> "der-widerspenstigen-zaehmung")."""
    text = text.replace("ä", "ae").replace("ö", "oe").replace("ü", "ue").replace("Ä", "Ae").replace("Ö", "Oe").replace("Ü", "Ue").replace("ß", "ss")
    text = unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode()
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


def english_tags(tags_path):
    """English id -> its line in the classics tags file (genres and tags), which the packs don't carry."""
    found = {}
    with open(tags_path, encoding="utf-8") as tags_file:
        for line in tags_file:
            row = json.loads(line)
            found[row["id"]] = row
    return found


def build_one(folder, meta, pages_dir, english):
    """One pack entry; PlayError when a page is missing or zeno served another page in its place."""
    english_id, title, (translator, died), year, permalink, blurb = meta
    chapters, _ = convert_play(pages_dir, folder)
    return {
        "id": "tr-de-" + slug(title),
        "title": title,
        "author": "William Shakespeare",
        "author_died": 1616,
        "language": "de",
        "kind": "play",
        "category": "plays",
        "rating": english.get("rating", "13_plus"),
        "first_published": year,
        "blurb": blurb,
        "source_title": f"zeno.org ({EDITION}), public domain; formatting adapted; translated by {translator} ({year})",
        "source_url": "https://www.zeno.org/nid/" + permalink,
        "hidden_in_countries": [],
        "genres": english.get("genres", ["plays"]),
        "tags": english.get("tags", []),
        "translator_name": translator,
        "translator_died_year": died,
        "original_language": "en",
        "translation_rights": "public_domain",
        "chapters": chapters,
    }


def main(pages_dir, packs_dir, out_path):
    english = english_works(packs_dir)
    tags = english_tags(os.path.join(os.path.dirname(packs_dir.rstrip("/")), "tags", "classic-tags.jsonl"))
    entries, held = [], []
    for folder, meta in WORKS.items():
        english_entry = dict(english.get("en-" + meta[0], {}))
        english_entry.update({key: tags.get("en-" + meta[0], {}).get(key) for key in ("genres", "tags") if tags.get("en-" + meta[0])})
        if not english_entry:
            print("no English entry for", meta[0], file=sys.stderr)
        try:
            entries.append(build_one(folder, meta, pages_dir, english_entry))
        except PlayError as problem:
            held.append((folder, str(problem)))
    with gzip.open(out_path, "wt", encoding="utf-8") as out:
        for entry in entries:
            out.write(json.dumps(entry, ensure_ascii=False) + "\n")
    print(f"{len(entries)} works written to {out_path}; held: {held}")


if __name__ == "__main__":
    main(*sys.argv[1:4])
