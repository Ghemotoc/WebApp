"""Build the Shakespeare pack: the plays and poems missing from the shelf (Robert, 12 Dec 2026).

What it is for: Robert asked for "all of Shakespeare" in English, loaded the usual way (download,
word-for-word check, load) with tags. Standard Ebooks (CC0) has 26 of the 27 missing plays, Edward III
and one poetry book that holds the five missing poems. The Two Noble Kinsmen is not on Standard
Ebooks and comes in a separate step.
Who calls it: a person, once: python3 -I scripts/classics/shakespeare/build_shakespeare_pack.py <raw dir> <out>
where <raw dir> holds the Standard Ebooks single-page XHTML files (<slug>.xhtml).
What it calls: convert_se.convert (the same converter as the live plays, one chapter per scene) and
writes a pack that scripts/classics/build-load-sql.py reads (content/classics/bulk-2026-11/works-*.jsonl.gz).

Rules it follows:
- Text is never changed: chapters are convert_se's output. Only chapter titles Standard Ebooks left
  empty are named (Pericles' Gower choruses become "Act I, Prologue" and so on).
- The poetry book is split into the five poems. The Sonnets are already live, so they are left out.
- Genres and tags use the tagging thread's format (content/classics/tags/README.md): 1-3 genre slugs
  and 1-6 tags from vocabulary.txt, the last one the century of first publication.
"""
import gzip
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "eu-download", "tools"))
from convert_se import convert  # noqa: E402

SOURCE_TITLE = "Standard Ebooks (CC0)"
SE_URL = "https://standardebooks.org/ebooks/william-shakespeare/"

# One row per play: Standard Ebooks slug, title on the shelf, first printed (year), rating,
# genres, theme tags (the century tag is added from the year) and blurb.
PLAYS = [
    ("the-two-gentlemen-of-verona", "The Two Gentlemen of Verona", 1623, "all_ages", ["plays", "romantic_comedy"],
     ["friendship", "love", "betrayal", "humour"],
     "Two friends leave Verona for Milan and fall for the same woman, and one of them forgets his promises."),
    ("the-taming-of-the-shrew", "The Taming of the Shrew", 1623, "all_ages", ["plays", "romantic_comedy"],
     ["marriage", "women's lives", "humour", "wealth"],
     "Petruchio marries the sharp-tongued Katherina for her money and sets out to bend her to his will."),
    ("henry-vi-part-i", "Henry VI, Part 1", 1623, "13_plus", ["plays", "historical_fiction"],
     ["war", "power", "history", "national identity"],
     "England loses its French lands to Joan of Arc while rival lords at home pick red and white roses."),
    ("henry-vi-part-ii", "Henry VI, Part 2", 1594, "13_plus", ["plays", "historical_fiction"],
     ["power", "ambition", "politics", "revolution"],
     "A gentle king cannot hold his quarrelling nobles together, and Jack Cade's rebels march on London."),
    ("henry-vi-part-iii", "Henry VI, Part 3", 1595, "13_plus", ["plays", "historical_fiction"],
     ["war", "power", "family", "revenge"],
     "The Wars of the Roses tear England apart as York and Lancaster trade the crown and their sons."),
    ("titus-andronicus", "Titus Andronicus", 1594, "16_plus", ["plays"],
     ["revenge", "family", "war", "ancient world"],
     "A Roman general comes home from war and is drawn into a cycle of revenge with the Queen of the Goths."),
    ("richard-iii", "Richard III", 1597, "13_plus", ["plays", "historical_fiction"],
     ["ambition", "power", "guilt", "betrayal"],
     "Richard of Gloucester lies, charms and murders his way to the throne of England."),
    ("the-comedy-of-errors", "The Comedy of Errors", 1623, "all_ages", ["plays"],
     ["family", "humour", "journey"],
     "Two pairs of twins, parted at birth, land in the same town on the same day."),
    ("loves-labours-lost", "Love's Labour's Lost", 1598, "all_ages", ["plays", "romantic_comedy"],
     ["love", "education", "humour", "youth"],
     "A king and three friends swear off women for three years of study, just before a princess arrives."),
    ("richard-ii", "Richard II", 1597, "13_plus", ["plays", "historical_fiction"],
     ["power", "exile", "politics", "history"],
     "Richard banishes his cousin Bolingbroke and seizes his lands, and Bolingbroke comes back for the crown."),
    ("king-john", "King John", 1623, "13_plus", ["plays", "historical_fiction"],
     ["power", "war", "politics", "history"],
     "King John fights France and the Church to keep a crown his young nephew has a better claim to."),
    ("henry-iv-part-i", "Henry IV, Part 1", 1598, "13_plus", ["plays", "historical_fiction"],
     ["family", "honour", "war", "friendship"],
     "Prince Hal drinks with Falstaff in the taverns while the rebel Hotspur rises against his father."),
    ("henry-iv-part-ii", "Henry IV, Part 2", 1600, "13_plus", ["plays", "historical_fiction"],
     ["old age", "power", "friendship", "honour"],
     "The old king is dying, the rebels gather again, and Hal must choose between Falstaff and the crown."),
    ("the-merry-wives-of-windsor", "The Merry Wives of Windsor", 1602, "all_ages", ["plays"],
     ["marriage", "jealousy", "humour", "women's lives"],
     "Falstaff woos two married women at once, and the wives decide to teach him a lesson."),
    ("henry-v", "Henry V", 1600, "13_plus", ["plays", "historical_fiction"],
     ["war", "national identity", "heroes", "history"],
     "The young King Henry leads a small, sick English army against France at Agincourt."),
    ("as-you-like-it", "As You Like It", 1623, "all_ages", ["plays", "romantic_comedy"],
     ["love", "exile", "nature", "humour"],
     "Banished to the Forest of Arden, Rosalind dresses as a young man and teaches Orlando how to love."),
    ("troilus-and-cressida", "Troilus and Cressida", 1609, "13_plus", ["plays"],
     ["war", "love", "betrayal", "ancient world"],
     "In the seventh year of the Trojan War, a Trojan prince loves Cressida, who is handed over to the Greeks."),
    ("alls-well-that-ends-well", "All's Well That Ends Well", 1623, "13_plus", ["plays"],
     ["love", "marriage", "social class", "women's lives"],
     "Helena cures a king and wins the right to marry the count she loves, who runs away rather than have her."),
    ("measure-for-measure", "Measure for Measure", 1623, "13_plus", ["plays"],
     ["justice", "morality", "power", "faith"],
     "A strict deputy sentences a young man to death, then offers his sister, a novice nun, a terrible bargain."),
    ("timon-of-athens", "Timon of Athens", 1623, "13_plus", ["plays"],
     ["wealth", "friendship", "betrayal", "ancient world"],
     "A rich Athenian gives everything away to his friends, and finds out what they are worth when he is poor."),
    ("antony-and-cleopatra", "Antony and Cleopatra", 1623, "13_plus", ["plays"],
     ["love", "power", "politics", "ancient world"],
     "Mark Antony, one of the three rulers of Rome, gives up his duty for Cleopatra, Queen of Egypt."),
    ("pericles", "Pericles, Prince of Tyre", 1609, "13_plus", ["plays"],
     ["family", "journey", "the sea", "adventure"],
     "Pericles flees a deadly secret and is tossed from shore to shore, losing his wife and daughter on the way."),
    ("coriolanus", "Coriolanus", 1623, "13_plus", ["plays"],
     ["honour", "politics", "war", "ancient world"],
     "A proud Roman war hero despises the people whose votes he needs, and turns against Rome itself."),
    ("the-winters-tale", "The Winter's Tale", 1623, "all_ages", ["plays"],
     ["jealousy", "family", "time", "seasons"],
     "A king's sudden jealousy destroys his family, and sixteen years later a lost daughter brings spring back."),
    ("cymbeline", "Cymbeline", 1623, "13_plus", ["plays"],
     ["love", "jealousy", "family", "journey"],
     "A British princess marries for love against her father's will, and a wager in Rome puts her in danger."),
    ("henry-viii", "Henry VIII", 1623, "13_plus", ["plays", "historical_fiction"],
     ["power", "marriage", "faith", "history"],
     "King Henry turns from Queen Katherine to Anne Bullen, and Cardinal Wolsey's power rises and falls."),
    ("edward-iii", "Edward III", 1596, "13_plus", ["plays", "historical_fiction"],
     ["war", "honour", "desire", "history"],
     "King Edward lays claim to France and falls for the Countess of Salisbury. Shakespeare probably wrote part of it."),
]

# The five poems of the poetry book: title, first printed, rating, genres, tags and blurb.
POEMS = {
    "Venus and Adonis": (1593, "13_plus", ["narrative_poetry", "love_poetry"], ["desire", "love", "myth", "death"],
                         "The goddess of love begs a young huntsman to stay with her, and he would rather hunt the boar."),
    "The Rape of Lucrece": (1594, "16_plus", ["narrative_poetry"], ["honour", "crime", "ancient world", "women's lives"],
                            "Tarquin, a Roman prince, rapes the wife of his friend, and her answer brings down the kings of Rome."),
    "The Passionate Pilgrim": (1599, "all_ages", ["poetry", "love_poetry"], ["love", "desire", "beauty"],
                               "Twenty short love poems printed under Shakespeare's name. Only a few are known to be his."),
    "The Phoenix and the Turtle": (1601, "all_ages", ["poetry", "elegies"], ["love", "death", "myth"],
                                   "The birds gather for the funeral of the phoenix and the turtle-dove, two lovers who were one."),
    "A Lover's Complaint": (1609, "all_ages", ["narrative_poetry"], ["love", "betrayal", "youth"],
                            "By a river, a young woman weeps and tells an old man how a charming youth seduced and left her."),
}


def century_tag(year):
    """The period tag for a year: 1593 -> "16th century", 1623 -> "17th century"."""
    return "16th century" if year <= 1600 else "17th century"


def base_work(identifier, title, year, rating, genres, tags, blurb, kind, category, url):
    """The pack fields every work shares (the same layout as the live plays in works-en)."""
    return {"id": identifier, "title": title, "author": "William Shakespeare", "author_died": 1616,
            "language": "en", "kind": kind, "category": category, "rating": rating,
            "first_published": year, "blurb": blurb, "source_title": SOURCE_TITLE, "source_url": url,
            "genres": genres, "tags": tags + [century_tag(year)]}


def name_untitled(title):
    """Name a chapter Standard Ebooks left untitled: Pericles' "Act I 1" chorus is "Act I, Prologue"."""
    match = re.fullmatch(r"(Act [IVX]+) 1", title)
    return f"{match.group(1)}, Prologue" if match else title


def play_work(raw_dir, row):
    """One play: every chapter convert_se finds, in order, with Standard Ebooks' chapter kinds."""
    slug, title, year, rating, genres, tags, blurb = row
    chapters = convert(open(os.path.join(raw_dir, slug + ".xhtml"), encoding="utf-8").read())
    work = base_work("en-" + slug, title, year, rating, genres, tags, blurb, "play", "plays", SE_URL + slug)
    work["chapters"] = [{"title": name_untitled(c["title"]), "body": c["body"], "kind": c["kind"]} for c in chapters]
    return work


def one_line(text):
    """A heading Standard Ebooks broke over lines, as one line of text with its breaks kept."""
    return "  \n".join(part.strip() for part in text.split("\n") if part.strip())


def poem_works(raw_dir):
    """Split the poetry book into the five missing poems (the Sonnets are already live).

    The book's sections, as convert_se returns them: Venus and Adonis (its Ovid motto), the
    dedication (its heading is the address), the poem; The Rape of Lucrece's dedication, The Argument,
    the poem; The Passionate Pilgrim; The Phoenix and the Turtle; the Sonnets; A Lover's Complaint.
    """
    sections = convert(open(os.path.join(raw_dir, "poetry.xhtml"), encoding="utf-8").read())
    venus_motto, venus_dedication, venus_poem = sections[0], sections[1], sections[2]
    lucrece_dedication, lucrece_argument, lucrece_poem = sections[3], sections[4], sections[5]
    assert venus_poem["title"] == "Venus and Adonis 2" and lucrece_poem["title"] == "The Rape of Lucrece 3"
    chapters_of = {
        "Venus and Adonis": [
            # The dedication's heading is its address line: kept as the first lines of the dedication.
            {"title": "Dedication", "kind": "chapter",
             "body": venus_motto["body"] + "\n\n" + one_line(venus_dedication["title"]) + "\n\n" + venus_dedication["body"]},
            {"title": "Venus and Adonis", "kind": "chapter", "body": venus_poem["body"]},
        ],
        "The Rape of Lucrece": [
            {"title": "Dedication", "kind": "chapter", "body": lucrece_dedication["body"]},
            {"title": "The Argument", "kind": "chapter", "body": lucrece_argument["body"]},
            {"title": "The Rape of Lucrece", "kind": "chapter", "body": lucrece_poem["body"]},
        ],
    }
    for section in sections[6:]:
        if section["title"] in ("The Passionate Pilgrim", "The Phoenix and the Turtle", "A Lover’s Complaint"):
            title = section["title"].replace("’", "'")
            chapters_of[title] = [{"title": section["title"], "kind": "chapter", "body": section["body"]}]
    works = []
    for title, (year, rating, genres, tags, blurb) in POEMS.items():
        identifier = "en-" + re.sub(r"[^a-z]+", "-", title.lower()).strip("-")
        work = base_work(identifier, title, year, rating, genres, tags, blurb, "poem", "poetry", SE_URL + "poetry")
        work["chapters"] = chapters_of[title]
        works.append(work)
    return works


def check(work):
    """Refuse a work the loader would refuse or that breaks the classics rules."""
    assert work["chapters"], work["id"]
    assert 1 <= len(work["genres"]) <= 3 and 1 <= len(work["tags"]) <= 6, work["id"]
    for chapter in work["chapters"]:
        assert chapter["body"].strip() and len(chapter["body"]) <= 95_000, (work["id"], chapter["title"])
        assert "<" not in chapter["body"] or not re.search(r"<[a-zA-Z/]", chapter["body"]), (work["id"], chapter["title"])
        assert "\n" not in chapter["title"] and len(chapter["title"]) <= 120, (work["id"], chapter["title"])


def main(raw_dir, out_path):
    """Build every work, check it and write the gzip-compressed JSON lines pack."""
    works = [play_work(raw_dir, row) for row in PLAYS] + poem_works(raw_dir)
    vocabulary_path = os.environ.get("TAG_VOCABULARY") or os.path.join(HERE, "..", "..", "..", "content", "classics", "tags", "vocabulary.txt")
    vocabulary = set(open(vocabulary_path, encoding="utf-8").read().split("\n")) if os.path.exists(vocabulary_path) else None
    for work in works:
        check(work)
        if vocabulary:
            assert set(work["tags"]) <= vocabulary, (work["id"], set(work["tags"]) - vocabulary)
    with gzip.open(out_path, "wt", encoding="utf-8") as out:
        for work in works:
            out.write(json.dumps(work, ensure_ascii=False) + "\n")
    print(f"{len(works)} works, {sum(len(w['chapters']) for w in works)} chapters, written to {out_path}")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
