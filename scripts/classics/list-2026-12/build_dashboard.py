"""Build the "Dashboard" tab of the classics Sheet.

What it is for: Robert asked (16 Dec 2026, 18:44 UTC) for pivot-style tables that
show the whole classics list at a glance: by status, shelf, language, country,
period, kind and author. Every number is counted from library/all_classics.xlsx,
the same file every list tab is built from, so the dashboard never disagrees
with the tabs.

Run:  python3 -I uniform/build_dashboard.py library/all_classics.xlsx library/all_tabs.xlsx
It adds (or replaces) a sheet called "Dashboard" as the FIRST sheet of all_tabs.xlsx.
"""
import collections
import re
import sys

import openpyxl
from openpyxl.styles import Alignment, Border, Font, PatternFill, Side

# ---------------------------------------------------------------- look
PLUM = "2A0E33"
BOX = "F4F0EC"
LINE = "E4DCD3"
RASPBERRY = "CA064B"
HEAD_FILL = PatternFill("solid", fgColor=PLUM)
TOTAL_FILL = PatternFill("solid", fgColor=BOX)
HEAD_FONT = Font(bold=True, color="FFFFFF")
TITLE_FONT = Font(bold=True, size=14, color=PLUM)
NOTE_FONT = Font(italic=True, size=10, color="5F5266")
KPI_FONT = Font(bold=True, size=18, color=RASPBERRY)
THIN = Side(style="thin", color=LINE)
GRID = Border(top=THIN, bottom=THIN, left=THIN, right=THIN)

# ---------------------------------------------------------------- status buckets
# Each raw status in the list is folded into one of six columns so every
# table reads the same way from left to right.
BUCKETS = ["Live", "To add (worldwide)", "To add (US only)", "To find (check first)", "Not loaded", "Other"]


def bucket(status):
    """Fold a raw Status value into one of the five dashboard columns."""
    if status == "Live":
        return "Live"
    if status == "To add (awaiting approval)":
        return "To add (worldwide)"
    if status == "To add (US only)":
        return "To add (US only)"
    if status == "To find":
        return "To find (check first)"
    if status and status.startswith("Not loaded"):
        return "Not loaded"
    return "Other"


# ---------------------------------------------------------------- languages
# Three-letter codes from older packs are folded into their two-letter twin,
# so "eng" and "en" count as one language.
THREE_TO_TWO = {"eng": "en", "deu": "de", "fra": "fr", "ron": "ro", "ita": "it",
                "nld": "nl", "spa": "es", "mya": "my", "nob": "nb", "lat": "la", "rus": "ru",
                "ukr": "uk", "ces": "cs", "heb": "he", "hrv": "hr", "por": "pt", "srp": "sr",
                "epo": "eo", "jpn": "ja", "vie": "vi", "pes": "fa", "cmn": "zh", "arb": "ar",
                "swh": "sw"}
LANGUAGE_NAMES = {
    "en": "English", "ru": "Russian", "ro": "Romanian", "fr": "French", "es": "Spanish",
    "de": "German", "fi": "Finnish", "pl": "Polish", "it": "Italian", "uk": "Ukrainian",
    "pt": "Portuguese", "hu": "Hungarian", "cs": "Czech", "fa": "Persian", "be": "Belarusian",
    "sl": "Slovenian", "el": "Greek", "nl": "Dutch", "hr": "Croatian", "sr": "Serbian",
    "ar": "Arabic", "sv": "Swedish", "ca": "Catalan", "la": "Latin", "et": "Estonian",
    "da": "Danish", "lt": "Lithuanian", "hy": "Armenian", "no": "Norwegian", "nb": "Norwegian Bokmål",
    "bg": "Bulgarian", "grc": "Ancient Greek", "gl": "Galician", "ka": "Georgian", "tr": "Turkish",
    "az": "Azerbaijani", "eo": "Esperanto", "lv": "Latvian", "sq": "Albanian", "he": "Hebrew",
    "is": "Icelandic", "sk": "Slovak", "zh": "Chinese", "br": "Breton", "bn": "Bengali",
    "ga": "Irish", "mk": "Macedonian", "tt": "Tatar", "lzh": "Classical Chinese", "cy": "Welsh",
    "fo": "Faroese", "gd": "Scottish Gaelic", "bs": "Bosnian", "ja": "Japanese",
    "lb": "Luxembourgish", "sa": "Sanskrit", "pa": "Punjabi", "eu": "Basque", "gv": "Manx",
    "oc": "Occitan", "tl": "Tagalog", "arp": "Arapaho", "cop": "Coptic", "hbo": "Biblical Hebrew",
    "hlt": "Matu Chin", "my": "Burmese", "ang": "Old English", "ur": "Urdu", "cv": "Chuvash",
    "fy": "West Frisian", "rm": "Romansh", "sc": "Sardinian", "yi": "Yiddish", "fur": "Friulian",
    "bo": "Tibetan", "als": "Alemannic", "vi": "Vietnamese", "sw": "Swahili", "ko": "Korean",
    "ms": "Malay", "hi": "Hindi", "sco": "Scots", "non": "Old Norse", "gmh": "Middle High German",
    "mi": "Māori", "enm": "Middle English", "arc": "Aramaic", "syc": "Syriac", "gez": "Ge'ez",
    "cu": "Church Slavonic", "got": "Gothic", "haw": "Hawaiian", "hat": "Haitian Creole",
    "ton": "Tongan", "cha": "Chamorro", "pon": "Pohnpeian", "kos": "Kosraean",
}


def languages_of(raw):
    """Split a Language cell such as "en; la" into clean two-letter codes."""
    codes = []
    for part in re.split(r"[;,/]", raw or ""):
        code = part.strip().lower()
        if not code:
            continue
        codes.append(THREE_TO_TWO.get(code, code))
    return codes or ["unknown"]


def language_label(code):
    """Human name plus code, e.g. "Romanian (ro)"."""
    return f"{LANGUAGE_NAMES.get(code, code)} ({code})"


# ---------------------------------------------------------------- countries
COUNTRY_NAMES = {
    "RO": "Romania", "MD": "Moldova", "GB": "United Kingdom", "IE": "Ireland", "US": "United States",
    "CA": "Canada", "AU": "Australia", "NZ": "New Zealand", "SE": "Sweden", "DK": "Denmark",
    "NO": "Norway", "FR": "France", "ES": "Spain", "DE": "Germany", "IT": "Italy", "RU": "Russia",
    "UA": "Ukraine", "BY": "Belarus", "MX": "Mexico", "CO": "Colombia", "CI": "Côte d'Ivoire",
    "GT": "Guatemala", "HN": "Honduras", "ER": "Eritrea", "SO": "Somalia", "SS": "South Sudan",
    "AQ": "Antarctica", "GN": "Guinea", "GQ": "Equatorial Guinea", "VC": "Saint Vincent",
    "WS": "Samoa", "BR": "Brazil", "AS": "American Samoa", "BL": "Saint Barthélemy",
    "GF": "French Guiana", "GG": "Guernsey", "GP": "Guadeloupe", "GU": "Guam", "IM": "Isle of Man",
    "JE": "Jersey", "MF": "Saint Martin", "MP": "Northern Mariana Islands", "MQ": "Martinique",
    "NC": "New Caledonia", "PF": "French Polynesia", "PM": "Saint Pierre and Miquelon",
    "PR": "Puerto Rico", "RE": "Réunion", "TF": "French Southern Territories",
    "UM": "US Minor Outlying Islands", "VI": "US Virgin Islands", "WF": "Wallis and Futuna",
    "YT": "Mayotte", "PL": "Poland", "IN": "India", "JP": "Japan", "CN": "China",
}
# The 11 launch countries first, then large markets, then every other country a
# hiding rule names. A country no rule names can read every free work.
SHOWN_COUNTRIES = ["RO", "MD", "GB", "IE", "US", "CA", "AU", "NZ", "SE", "DK", "NO",
                   "DE", "FR", "ES", "IT", "PL", "BR", "IN", "JP", "MX", "CO", "RU", "UA", "BY"]
LONG_TERM_NAMES = {"Spain": "ES", "Mexico": "MX", "Colombia": "CO", "Cote d'Ivoire": "CI",
                   "Côte d'Ivoire": "CI", "Guatemala": "GT", "Honduras": "HN"}


def hidden_countries(raw):
    """Turn a Hidden in cell into a set of country codes, or "ALL_BUT_US".

    Three shapes exist in the list: a list of ISO codes ("AQ, CI, ER"), the
    long-term sentence ("Spain, Mexico, ... (longer terms)") and the US-only
    sentence ("Everywhere outside the US until 2058").
    """
    if not raw:
        return set()
    text = str(raw)
    if text.startswith("Everywhere outside the US"):
        return "ALL_BUT_US"
    found = set()
    for name, code in LONG_TERM_NAMES.items():
        if name in text:
            found.add(code)
    for token in re.findall(r"\b[A-Z]{2}\b", text):
        if token == "US" and "until" in text and "US until" in text:
            found.add("US")
        else:
            found.add(token)
    return found


def readable_in(country, hidden):
    """True when a work with this hiding rule can be read in the country."""
    if hidden == "ALL_BUT_US":
        return country == "US"
    return country not in hidden


# ---------------------------------------------------------------- periods and kinds
def period_of(died):
    """Bucket the author's death year (or the tradition, for anonymous works)."""
    try:
        year = int(float(died))
    except (TypeError, ValueError):
        return "Anonymous or unknown"
    if year < 500:
        return "Ancient (before 500)"
    if year < 1500:
        return "Medieval (500 to 1499)"
    if year < 1800:
        return "1500 to 1799"
    if year < 1900:
        return "1800 to 1899"
    if year <= 1930:
        return "1900 to 1930"
    if year <= 1955:
        return "1931 to 1955"
    return "After 1955 (US only or open licence)"


PERIOD_ORDER = ["Ancient (before 500)", "Medieval (500 to 1499)", "1500 to 1799", "1800 to 1899",
                "1900 to 1930", "1931 to 1955", "After 1955 (US only or open licence)",
                "Anonymous or unknown"]
KIND_NAMES = {"poem": "Poem", "novel": "Novel", "short_story": "Short story", "play": "Play",
              "prose": "Prose", "essay": "Essay", "anthology": "Anthology", "scripture": "Scripture",
              "fairy_tale": "Fairy tale or legend", "fairy tale or legend": "Fairy tale or legend",
              "non-fiction": "Non-fiction"}


# ---------------------------------------------------------------- sheet writing helpers
class Writer:
    """Writes tables one under another and remembers the next free row."""

    def __init__(self, sheet):
        self.sheet = sheet
        self.row = 1

    def title(self, text, note=None):
        """A section heading with an optional one-line explanation below it."""
        self.row += 1
        self.sheet.cell(self.row, 1, text).font = TITLE_FONT
        self.row += 1
        if note:
            self.sheet.cell(self.row, 1, note).font = NOTE_FONT
            self.row += 1

    def table(self, header, body, total=None, percent_of=None):
        """Write a header row, body rows and an optional total row.

        percent_of: index of the column whose share of the grand total is shown
        in an extra last column ("Share").
        """
        if percent_of is not None:
            header = list(header) + ["Share"]
            grand = sum(r[percent_of] for r in body) or 1
            body = [list(r) + [r[percent_of] / grand] for r in body]
            if total:
                total = list(total) + [1.0]
        for col, value in enumerate(header, start=1):
            cell = self.sheet.cell(self.row, col, value)
            cell.font, cell.fill, cell.border = HEAD_FONT, HEAD_FILL, GRID
            cell.alignment = Alignment(horizontal="left" if col == 1 else "right", wrap_text=True)
        self.row += 1
        for values in body + ([total] if total else []):
            is_total = total is not None and values is total
            for col, value in enumerate(values, start=1):
                cell = self.sheet.cell(self.row, col, value)
                cell.border = GRID
                if is_total:
                    cell.font, cell.fill = Font(bold=True), TOTAL_FILL
                if isinstance(value, float):
                    cell.number_format = "0.0%"
                elif isinstance(value, int):
                    cell.number_format = "#,##0"
            self.row += 1


def status_row(label, counter):
    """One table row: label, the five status columns and the row total."""
    values = [counter.get(b, 0) for b in BUCKETS]
    return [label] + values + [sum(values)]


def total_row(rows):
    """Column sums of status rows, labelled Total."""
    return ["Total"] + [sum(r[i] for r in rows) for i in range(1, len(rows[0]))]


# ---------------------------------------------------------------- main
def main(list_path, tabs_path):
    source = openpyxl.load_workbook(list_path, read_only=True)
    rows = list(source.active.iter_rows(min_row=2, values_only=True))
    rows = [r for r in rows if r and r[0]]

    tabs = openpyxl.load_workbook(tabs_path)
    if "Dashboard" in tabs.sheetnames:
        del tabs["Dashboard"]
    sheet = tabs.create_sheet("Dashboard", 0)
    sheet.sheet_view.showGridLines = False
    out = Writer(sheet)

    statuses = collections.Counter(bucket(r[0]) for r in rows)
    authors = {r[4] for r in rows if r[4]}
    languages = {c for r in rows for c in languages_of(r[2])}

    # 1. Headline numbers
    sheet.cell(1, 1, "Classics dashboard").font = Font(bold=True, size=20, color=PLUM)
    out.row = 2
    sheet.cell(out.row, 1, "Every number is counted from the All classics tab. One row there = one work.").font = NOTE_FONT
    out.row = 4
    kpis = [("Works in the list", len(rows)), ("Live on the site", statuses["Live"]),
            ("To add, free worldwide", statuses["To add (worldwide)"]),
            ("To add, US only", statuses["To add (US only)"]),
            ("To find (check first)", statuses["To find (check first)"]),
            ("Not loaded (protected or held)", statuses["Not loaded"]),
            ("Languages", len(languages - {"unknown"})), ("Authors", len(authors))]
    for col, (label, value) in enumerate(kpis, start=1):
        sheet.cell(out.row, col, label).font = NOTE_FONT
        cell = sheet.cell(out.row + 1, col, value)
        cell.font, cell.number_format = KPI_FONT, "#,##0"
    out.row += 2

    status_header = ["", *BUCKETS, "Total"]

    # 2. Shelf by status
    out.title("1. Shelves by status",
              "Each work sits on one shelf. Library = works already in the repository packs.")
    by_group = collections.defaultdict(collections.Counter)
    for r in rows:
        by_group[r[1] or "No shelf"][bucket(r[0])] += 1
    body = sorted((status_row(g, c) for g, c in by_group.items()), key=lambda x: -x[-1])
    out.table(["Shelf", *BUCKETS, "Total"], body, total_row(body), percent_of=len(BUCKETS) + 1)

    # 3. Language by status
    out.title("2. Languages by status",
              "A work in two languages (e.g. English with Latin) counts once under each. "
              "Old three-letter codes are merged into their two-letter twin.")
    by_language = collections.defaultdict(collections.Counter)
    for r in rows:
        for code in languages_of(r[2]):
            by_language[code][bucket(r[0])] += 1
    body = sorted((status_row(language_label(c), n) for c, n in by_language.items()
                   if sum(n.values()) > 1), key=lambda x: -x[-1])
    # Languages with a single work are folded into one row so the table stays readable.
    singles = sorted(language_label(c) for c, n in by_language.items() if sum(n.values()) == 1)
    if singles:
        folded = collections.Counter()
        for c, n in by_language.items():
            if sum(n.values()) == 1:
                folded.update(n)
        body.append(status_row(f"{len(singles)} languages with one work each (listed below)", folded))
    out.table(["Language", *BUCKETS, "Total"], body, total_row(body), percent_of=len(BUCKETS) + 1)

    if singles:
        sheet.cell(out.row, 1, "One work each: " + ", ".join(singles)).font = NOTE_FONT
        sheet.cell(out.row, 1).alignment = Alignment(wrap_text=True)
        out.row += 1

    # 4. Country availability
    out.title("3. What readers can open in each country",
              "Live now = live works not hidden there. After loading = live plus every work "
              "to add that is not hidden there. Countries not listed can open every free work.")
    loadable = [r for r in rows if bucket(r[0]) in ("Live", "To add (worldwide)", "To add (US only)")]
    rules = [(bucket(r[0]), hidden_countries(r[9])) for r in loadable]
    mentioned = {c for _, h in rules if isinstance(h, set) for c in h}
    countries = SHOWN_COUNTRIES + sorted(mentioned - set(SHOWN_COUNTRIES))
    body = []
    for code in countries:
        live_now = sum(1 for b, h in rules if b == "Live" and readable_in(code, h))
        after = sum(1 for _, h in rules if readable_in(code, h))
        hidden = len(rules) - after
        body.append([f"{COUNTRY_NAMES.get(code, code)} ({code})", live_now, after, hidden,
                     after / len(rules)])
    header = ["Country", "Live now", "After loading", "Hidden there", "Share readable"]
    for col, value in enumerate(header, start=1):
        cell = sheet.cell(out.row, col, value)
        cell.font, cell.fill, cell.border = HEAD_FONT, HEAD_FILL, GRID
    out.row += 1
    for values in body:
        for col, value in enumerate(values, start=1):
            cell = sheet.cell(out.row, col, value)
            cell.border = GRID
            cell.number_format = "0.0%" if isinstance(value, float) else "#,##0"
        out.row += 1

    # 5. Why works are hidden
    out.title("4. Why works are hidden somewhere",
              "The reason behind each Hidden in rule, counted over works that are live or to add.")
    reasons = collections.Counter()
    for r in loadable:
        text = str(r[9] or "")
        if not text:
            reasons["Free everywhere"] += 1
        elif text.startswith("Everywhere outside the US"):
            reasons["US only (author died after 1955, US copyright not renewed)"] += 1
        elif "longer terms" in text:
            reasons["Author died 1946 to 1955 (Spain, Mexico and other long terms)"] += 1
        elif "RU" in re.findall(r"\b[A-Z]{2}\b", text):
            reasons["Russian or Soviet rule (rehabilitated authors, wartime extension)"] += 1
        else:
            reasons["Other long-term countries (life + 99 or 100)"] += 1
    body = [[k, v] for k, v in reasons.most_common()]
    out.table(["Reason", "Works"], body, ["Total", sum(v for _, v in body)], percent_of=1)

    # 6. Period by status
    out.title("5. When the authors died",
              "Shows how far back the list reaches. Anonymous covers scripture, myths and folk tales.")
    by_period = collections.defaultdict(collections.Counter)
    for r in rows:
        by_period[period_of(r[5])][bucket(r[0])] += 1
    body = [status_row(p, by_period[p]) for p in PERIOD_ORDER if p in by_period]
    out.table(["Period", *BUCKETS, "Total"], body, total_row(body), percent_of=len(BUCKETS) + 1)

    # 7. Kind by status
    out.title("6. Kinds of work",
              "Kind is filled in when the work is tagged; most works to add get theirs at loading.")
    by_kind = collections.defaultdict(collections.Counter)
    for r in rows:
        by_kind[KIND_NAMES.get(r[6], "Not set yet") if r[6] else "Not set yet"][bucket(r[0])] += 1
    body = sorted((status_row(k, c) for k, c in by_kind.items()), key=lambda x: -x[-1])
    out.table(["Kind", *BUCKETS, "Total"], body, total_row(body), percent_of=len(BUCKETS) + 1)

    # 8. Top authors
    out.title("7. The 40 authors with the most works", None)
    by_author = collections.defaultdict(collections.Counter)
    for r in rows:
        by_author[r[4] or "Unknown"][bucket(r[0])] += 1
    body = sorted((status_row(a, c) for a, c in by_author.items()), key=lambda x: -x[-1])[:40]
    out.table(["Author", *BUCKETS, "Total"], body)

    # 9. Romanian by kind (individual pieces, before grouping into anthologies)
    if "Romanian" in tabs.sheetnames:
        out.title("8. Romanian works by kind",
                  "Single pieces from the Romanian tab. Poems and short prose are grouped "
                  "into the 151 anthologies when they load.")
        kinds = collections.Counter(
            KIND_NAMES.get(r[6], r[6] or "Not set yet")
            for r in tabs["Romanian"].iter_rows(min_row=2, values_only=True) if r and r[0])
        body = [[k, v] for k, v in kinds.most_common()]
        out.table(["Kind", "Works"], body, ["Total", sum(v for _, v in body)], percent_of=1)

    # 10. National anthem registry: one row per country (Robert, 16 Dec 2026)
    out.title("9. National anthems, country by country",
              "From the Anthems tab. A country can have several (old and current anthems). "
              "Free = lyricist died by 1955 or traditional; Check = lyricist or text still to confirm.")
    per_country = collections.defaultdict(lambda: collections.Counter())
    titles = collections.defaultdict(list)
    for r in rows:
        note = str(r[11] or "")
        if r[1] != "Anthems" or not note.startswith("National anthem of"):
            continue
        holders = note[len("National anthem of "):].split(". ")[0]
        for name in re.findall(r"([^,]+?) \(([A-Z]{2})\)", holders):
            label = f"{name[0].strip()} ({name[1]})"
            per_country[label][bucket(r[0])] += 1
            titles[label].append(r[3])
    body = []
    for label in sorted(per_country):
        c = per_country[label]
        ready = c["To add (worldwide)"] + c["Live"]
        body.append([label, ready, c["To find (check first)"], c["Not loaded"], sum(c.values()),
                     "; ".join(sorted(set(titles[label])))[:200]])
    out.table(["Country", "Free", "Check", "Protected", "Anthems", "Titles"], body)

    # Column widths: wide first column, even number columns.
    sheet.column_dimensions["A"].width = 58
    for letter in "BCDEFGHI":
        sheet.column_dimensions[letter].width = 17
    tabs.save(tabs_path)
    print(f"Dashboard written: {out.row} rows, {len(rows)} works, {len(countries)} countries")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit("usage: build_dashboard.py all_classics.xlsx all_tabs.xlsx")
    main(sys.argv[1], sys.argv[2])
