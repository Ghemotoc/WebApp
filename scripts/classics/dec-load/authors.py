"""Authors' names and death years for the December classics (CLASSICS-BULK-DEC, 16 Dec 2026).

The database needs every classic author's year of death (classic_authors.died_year, not null),
and one name is one author with one year (classic_save_author refuses a second year). The list
gives the year for most rows; the rest come from, in order: the same name elsewhere in the list
or in the earlier packs, the anthology member lists, the plain-text catalogue's author field
("Tolstoy, Leo, graf, 1828-1910"), and a cache of Wikidata answers (wikidata_years.py).
Works with no author carry the tradition's name with a fixed year, so every work under that
name agrees: scripture by tradition, carols as "Traditional (<language>)".
"""
import csv
import glob
import gzip
import json
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..", "..")


class Dropped(Exception):
    """A work that can't be loaded; the message is the plain reason for dropped-on-load.csv."""


# Placeholder years for names that stand for a tradition, not a person (the year the tradition's
# text was closed, or the year the collection was made). One name, one year, every time.
# Works with no named author (or an author with no recorded death): the year stands for the
# approximate date of the oldest surviving text, so the period tag and the one-name-one-year rule
# both hold. Approximate by nature; the site shows it as the work's era, not a death.
APPROXIMATE_YEARS = {
    "Anonymous (Egyptian)": -1550, "Anonymous (Mesopotamian)": -1200, "Anonymous (Old English)": 1000,
    "Anonymous (Old Norse)": 1270, "Anonymous (Middle High German)": 1200, "Anonymous (Welsh)": 1350,
    "Anonymous (Irish)": 1100, "Anonymous (Arabic)": 1400, "Anonymous (Sanskrit)": 400,
    "Anonymous (Quechua)": 1770, "Anonymous (Spanish)": 1554, "Anonymous (Finnish)": 1840, "Kalidasa": 450, "Hesiod": -650,
    "Pseudo-Apollodorus": 150,
}
RENAME = {"Apollodorus": "Pseudo-Apollodorus"}  # the Bibliotheca's author is not Apollodorus of Athens

TRADITIONS = {"Christian scripture": 100, "Jewish scripture": -400, "Islamic scripture": 632,
              "Hindu scripture": -500, "Buddhist scripture": -100, "Sikh scripture": 1708,
              "Zoroastrian scripture": 600, "Taoist scripture": -300, "Confucian scripture": -200,
              # Sacred texts list (Robert, 18 Dec 2026): the author of a sacred text is its tradition.
              "Jain scripture": -300, "Shinto scripture": 720, "Bahá'í scripture": 1892,
              "Latter Day Saint scripture": 1844, "Ayyavazhi scripture": 1851, "Ancient Egyptian religion": -1500,
              "Hermetic writings": 300, "Norse tradition": 1270, "Maya tradition": 1550, "Orphic tradition": 200,
              "Mandaean scripture": 700, "Mesopotamian tradition": -1200,
              "Urantia Foundation": 1955}  # an anonymous 1955 book: free in the EU from 2026
LANGUAGE_NAMES = {"pl": "Polish", "ro": "Romanian", "uk": "Ukrainian", "en": "English", "ca": "Catalan",
                  "hr": "Croatian", "sv": "Swedish", "da": "Danish", "be": "Belarusian", "de": "German",
                  "no": "Norwegian", "nb": "Norwegian", "cs": "Czech", "it": "Italian", "pt": "Portuguese",
                  "fi": "Finnish", "fr": "French", "nl": "Dutch", "ru": "Russian", "eu": "Basque",
                  "es": "Spanish", "la": "Latin", "sk": "Slovak", "sl": "Slovenian", "hu": "Hungarian"}
TITLE_WORDS = {"graf", "sir", "saint", "st.", "baron", "baronne", "kniaz", "rev.", "count", "comte", "lord",
               "lady", "dame", "mrs.", "mr.", "dr.", "freiherr", "von", "graf von", "earl", "viscount"}


def catalogue_people(field):
    """The people in a catalogue author field: [(name as "First Last", death year, role)]."""
    people = []
    for part in field.split(";"):
        part = part.strip()
        role = re.search(r"\[(\w+)\]", part)
        role = role.group(1) if role else "Author"
        part = re.sub(r"\s*\[\w+\]", "", part)
        dates = re.search(r"(?:(-?\d{1,4})\??\s*BCE?\s*)?-?\s*(\d{1,4})\??\s*(BCE?)?\s*$", part)
        died = None
        years = re.findall(r"(\d{1,4})\??(\s*BCE?)?", part)
        if re.search(r"\d{1,4}\??-\d{1,4}", part) or re.search(r"-\d{1,4}\s*$", part):
            last_year, bc = years[-1]
            died = -int(last_year) if bc.strip() else int(last_year)
        name = re.sub(r",?\s*(active|approximately|ca\.)?\s*-?\d.*$", "", part).strip(" ,")
        name = re.sub(r"\s*\(.*?\)", "", name)
        bits = [bit.strip() for bit in name.split(",")]
        if len(bits) >= 2:
            first = " ".join(word for word in bits[1].split() if word.lower() not in TITLE_WORDS)
            name = f"{first} {bits[0]}".strip()
        people.append((name, died, role))
    return people


class AuthorYears:
    def __init__(self, work_dir, list_dir):
        self.known = {}
        self.catalogue = {}
        for line in open(os.path.join(work_dir, "rows.jsonl"), encoding="utf-8"):
            row = json.loads(line)
            if row["author_died"] is not None and row["author"]:
                self.known.setdefault(row["author"], row["author_died"])
        for pack in glob.glob(os.path.join(ROOT, "content", "classics", "bulk-2026-11", "works-*.jsonl.gz")):
            for line in gzip.open(pack, "rt", encoding="utf-8"):
                work = json.loads(line)
                if work.get("author_died") is not None:
                    self.known[work["author"]] = work["author_died"]   # live names win
        regions = os.path.join(list_dir, "anthology-members-regions.csv")
        for member in csv.DictReader(open(regions, encoding="utf-8")):
            if re.fullmatch(r"-?\d+", member["author_died"] or ""):
                self.known.setdefault(member["author"], int(member["author_died"]))
        for member in csv.DictReader(open(os.path.join(list_dir, "anthology-members-spain.csv"), encoding="utf-8")):
            if re.fullmatch(r"-?\d+", member["author_died"] or ""):
                self.known.setdefault(member["author"], int(member["author_died"]))
        for row in csv.DictReader(open(os.path.join(work_dir, "pg_catalog.csv"), encoding="utf-8")):
            self.catalogue[row["Text#"]] = row
        cache = os.path.join(work_dir, "wikidata_years.json")
        self.wikidata = json.load(open(cache, encoding="utf-8")) if os.path.exists(cache) else {}
        self.unknown = set()

    def live_name(self, name):
        """The name an author already has on the shelf ("Leo Tolstoy" for "Leo Tolstoy, graf")."""
        if name in self.known:
            return name
        words = name.split()
        if len(words) >= 2:
            for known in self.known:
                parts = known.split()
                if len(parts) >= 2 and parts[-1] == words[-1] and parts[0][:3] == words[0][:3]:
                    return known
        return name

    def year_of(self, name):
        if name in self.known:
            return self.known[name]
        if name in self.wikidata and self.wikidata[name] is not None:
            return self.wikidata[name]
        self.unknown.add(name)
        return None

    def author_of(self, row):
        """(author name, death year, translator fields or None) for one row; raises Dropped."""
        if row.get("kind_raw") != "anthem":
            return self._author_of(row)
        # Anthems (Robert, 16 Dec 2026: anthem words are free knowledge, modern anthems show
        # everywhere, the real lyricist is the author): a lyricist with no year of death keeps
        # the name with no year, and no lyricist is the shared "Unknown lyricist" (ANTHEM-NOTES 1).
        try:
            return self._author_of(row)
        except Dropped as reason:
            name = row["author"].strip()
            if str(reason).startswith(("no author", "anonymous work")) or name in ("", "Unknown", "Anonymous", "Traditional"):
                return "Unknown lyricist", None, None
            match = re.match(r"(.+) died in (\d{4}):", str(reason))
            if match:
                return match.group(1), int(match.group(2)), None
            if str(reason).startswith("no year of death found for "):
                return str(reason)[len("no year of death found for "):], None, None
            raise

    def _author_of(self, row):
        author, died, translator = row["author"].strip(), row["author_died"], None
        source = row["source"]
        if source.get("type") == "pg" and source["ids"][0] in self.catalogue:
            people = catalogue_people(self.catalogue[source["ids"][0]]["Authors"])
            authors = [p for p in people if p[2] in ("Author", "Creator")]
            translators = [p for p in people if p[2] == "Translator"]
            if (not author or re.search(r"\d{4}", author) or "," in author) and authors:
                author = authors[0][0]
            if died is None and authors and authors[0][1] is not None:
                died = authors[0][1]
            if translators and translators[0][1] is not None and row["language"] in ("en", "eng"):
                translator = dict(translator_name=translators[0][0], translator_died_year=translators[0][1],
                                  translation_rights="public_domain")
        if re.search(r",\s*\d{3,4}", author) or re.search(r"^\w+, \w", author):
            people = catalogue_people(author)
            author = people[0][0]
            died = died if died is not None else people[0][1]
        if author in TRADITIONS:
            return author, TRADITIONS[author], translator
        author = RENAME.get(author, author)
        if died is None and author in APPROXIMATE_YEARS:
            return author, APPROXIMATE_YEARS[author], translator
        if not author or author in ("Anonymous", "Unknown", "Various"):
            # No author: the work's own tradition stands in, so one name keeps one year.
            if re.search(r"(?i)bible|testament|gospel|evangel|biblia|vanzeli|psalm", row["title"]):
                return "Christian scripture", TRADITIONS["Christian scripture"], translator
            if re.search(r"(?i)upanishad|veda|purana|gita", row["title"]):
                return "Hindu scripture", TRADITIONS["Hindu scripture"], translator
            if re.search(r"(?i)buddha|dhamma|jataka|gâtaka", row["title"]):
                return "Buddhist scripture", TRADITIONS["Buddhist scripture"], translator
            if re.search(r"(?i)enoch|torah|talmud", row["title"]):
                return "Jewish scripture", TRADITIONS["Jewish scripture"], translator
            raise Dropped("no author and no year of death in the list or the source")
        if author == "Traditional" or author.startswith("Various (edited by"):
            return f"Traditional ({LANGUAGE_NAMES.get(row['language'], row['language'])})", 1900, translator
        if author == "Autori diverși":
            return "Autori diverși", 1955, translator
        if author.startswith("Anonymous (") or author.startswith("Anonim"):
            year = died if died is not None else row["first_published"]
            if year is None:
                raise Dropped("anonymous work with no year in the list")
            # The qualifier keeps each anonymous tradition its own author with its own year.
            return author if author in self.known else author, self.known.get(author, year), translator
        author = self.live_name(author)
        if author in self.known:
            died = self.known[author]
        if died is None:
            died = self.year_of(author)
        if died is None:
            raise Dropped(f"no year of death found for {author}")
        if died > 1955 and not row["hidden_in_countries"]:
            raise Dropped(f"{author} died in {died}: not free in the launch markets and no countries to hide it in")
        return author, died, translator
