"""Turn the December list into one prepared row per work (CLASSICS-BULK-DEC, Robert, 16 Dec 2026).

What it is for: content/classics/plan-2026-12/to-load.csv names each work's source in free text
(a Wikisource or archive.org address, "Catalogue <ids>", "Wikisource ru", "archive.org (1912)").
This reads every row once and writes rows.jsonl beside the downloads: the work's id, its pack,
what kind of source it has and where to fetch it, and the countries it must be hidden in.
Who calls it: a person, before the fetchers (fetch.py) and the builder (build.py):
    python3 -I prepare.py <to-load.csv> <work dir>
What it writes: <work dir>/rows.jsonl, one JSON object per row, in list order.
"""
import csv
import hashlib
import json
import os
import re
import sys
import unicodedata
import urllib.parse

# The pack each group goes into: letters only, because the Load classics workflow takes
# only names made of letters (works-<name>.jsonl.gz).
PACK_OF_GROUP = {
    "Sub-Saharan Africa": "decafrica", "Caribbean": "deccaribbean", "Gaiman's sources": "decgaiman",
    "Also to find": "decalsofind", "Scripture": "decscripture", "Ancient": "decancient",
    "Myths and legends": "decmyths", "Fairy tales and folklore": "decfairy", "Science": "decscience",
    "Women writers and pen names": "decwomen", "African American women writers": "decaawomen",
    "Christmas carols": "deccarols", "Hymns": "dechymns", "Anthems": "decanthems",
    "Only on Gallica DBNL Cervantes": "decgallica", "Arabic and Persian": "decarabic",
    "Latin America": "declatam", "Spain": "decspain", "World non-fiction": "decnonfiction",
    "Religious other works": "decreligious", "Russian classics": "decrussian",
    "Science fiction": "decscifi", "Romanian": "decromanian", "Romanian anthologies": "decroanth",
    "Romanian interwar": "decromanian", "Asia": "decasia",
    # Robert, 16 Dec 2026 19:38 UTC: modern anthems load and show everywhere.
    "Anthems recheck": "decanthems", "Brazilian anthems": "decbrhinos",
    # The coordinator, 25 Dec 2026: the first-list books with no page on the site (first-list-lookup.csv).
    "First list": "decfirstlist",
}

# Every ISO 3166-1 alpha-2 code, so "everywhere outside the US" can be written out.
ALL_COUNTRIES = (
    "AD AE AF AG AI AL AM AO AQ AR AS AT AU AW AX AZ BA BB BD BE BF BG BH BI BJ BL BM BN BO BQ BR BS BT "
    "BV BW BY BZ CA CC CD CF CG CH CI CK CL CM CN CO CR CU CV CW CX CY CZ DE DJ DK DM DO DZ EC EE EG EH "
    "ER ES ET FI FJ FK FM FO FR GA GB GD GE GF GG GH GI GL GM GN GP GQ GR GS GT GU GW GY HK HM HN HR HT "
    "HU ID IE IL IM IN IO IQ IR IS IT JE JM JO JP KE KG KH KI KM KN KP KR KW KY KZ LA LB LC LI LK LR LS "
    "LT LU LV LY MA MC MD ME MF MG MH MK ML MM MN MO MP MQ MR MS MT MU MV MW MX MY MZ NA NC NE NF NG NI "
    "NL NO NP NR NU NZ OM PA PE PF PG PH PK PL PM PN PR PS PT PW PY QA RE RO RS RU RW SA SB SC SD SE SG "
    "SH SI SJ SK SL SM SN SO SR SS ST SV SX SY SZ TC TD TF TG TH TJ TK TL TM TN TO TR TT TV TW TZ UA UG "
    "UM US UY UZ VA VC VE VG VI VN VU WF WS YE YT ZA ZM ZW XK").split()
# The US and the territories where US copyright law applies.
US_AND_TERRITORIES = ["US", "PR", "GU", "VI", "AS", "MP", "UM"]
# The countries with longer terms than life + 70 for these authors (to-load.csv "Hidden in").
LONGER_TERMS = ["ES", "MX", "CO", "CI", "GT", "HN"]
# Countries whose copyright runs life + 70 or longer (EU and EEA, UK and Crown dependencies,
# the US for unpublished works, and the others with life + 70 or more), for the six rows
# "Life+70 and longer countries until <year>": a strict reading hides them in every one.
LIFE_PLUS_70 = (
    "AD AT BE BG CY CZ DE DK EE ES FI FR GR HR HU IE IT LT LU LV MT NL PL PT RO SE SI SK IS LI NO CH GB "
    "IM JE GG GI US PR GU VI AS MP UM AU AR BR CL CO CR DO EC GT HN MX NI PA PE PY SV UY VE IL TR RU UA "
    "BY MD GE AM AZ KZ RS BA ME MK AL XK SM VA MC KR JP SG BH OM ZA NG GH CI BF BJ ML SN GN CM TG NE GW "
    "MA DZ TN EG SA").split()
SADE_HIDDEN = ["CA", "AU"]

KIND_OF_ROW = {"hymn": "poem", "hymn book": "poem", "carol": "poem", "anthem": "poem", "poem": "poem",
               "novel": "novel", "play": "play", "essay": "essay", "non-fiction": "essay",
               "scripture": "essay", "fairy tale or legend": "fairy_tale", "prose": "short_story",
               "anthology": "anthology", "": ""}


def ascii_slug(text):
    """Latin letters and digits only, joined by hyphens; empty for a title in another script."""
    text = unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode()
    return re.sub(r"[^a-z0-9]+", "-", text.lower().replace("'", "")).strip("-")[:60].strip("-")


def work_id(language, title, author, taken):
    """A stable id: <lang>-dec-<title slug>, or a short hash of title and author for other scripts."""
    slug = ascii_slug(title)
    if len(slug) < 3:
        slug = hashlib.sha1(f"{title}|{author}".encode()).hexdigest()[:10]
    base = f"{(language or 'xx').lower()}-dec-{slug}"
    candidate, number = base, 2
    while candidate in taken:
        candidate, number = f"{base}-{number}", number + 1
    taken.add(candidate)
    return candidate


def hidden_countries(text):
    """The countries the work is hidden in, from the "Hidden in" column. Returns: a sorted list."""
    text = (text or "").strip()
    if not text:
        return []
    if text.startswith("Everywhere outside the US"):
        return sorted(set(ALL_COUNTRIES) - set(US_AND_TERRITORIES))
    if text.startswith("Spain, Mexico"):
        return sorted(LONGER_TERMS)
    if text.startswith("Life+70"):
        return sorted(set(LIFE_PLUS_70))
    if text.startswith("United States"):
        return sorted(US_AND_TERRITORIES)
    codes = re.findall(r"\b[A-Z]{2}\b", text)
    if codes:
        return sorted(set(codes))
    raise ValueError(f"Hidden in value not understood: {text}")


def source_of(row):
    """Where to fetch the work. Returns: a dict with "type" and the fields that type needs.

    Types: ws (a Wikisource page), pg (the plain-text catalogue, one or more numbers),
    ia (an archive.org item), bible (an eBible corpus file), search (only a site named: found
    by title in fetch.py), anthology (built from other rows), banned (a source we may not use).
    """
    text = row["Source"].strip()
    if row["Kind"] == "anthology" or text.startswith("Anthology edited"):
        return {"type": "anthology"}
    # Gallica, DBNL and Cervantes Virtual: allowed for the "Only on Gallica DBNL Cervantes" rows
    # (Robert, decision card 16 Dec 2026, 18:06 UTC; the exception under the README's "Do not use"
    # table). Each work's page is found by title and saved in resolved.jsonl; the text only is used.
    if row["Group"] == "Only on Gallica DBNL Cervantes" or text in ("Gallica", "DBNL", "Cervantes Virtual"):
        site = {"Gallica": "gallica", "DBNL": "dbnl", "Cervantes Virtual": "cervantes"}.get(text, "other")
        return {"type": "search", "site": site}
    url = re.search(r"https?://\S+", text)
    if url:
        address = url.group().rstrip(".,;")
        # A closing bracket belongs to the address only when it opens one ("Tate)" in "(Tate)").
        while address.endswith(")") and address.count("(") < address.count(")"):
            address = address[:-1]
        host = urllib.parse.urlparse(address).netloc
        if host.endswith("wikisource.org"):
            path = urllib.parse.urlparse(address).path
            page = urllib.parse.unquote(path.split("/wiki/", 1)[1]) if "/wiki/" in path else ""
            if not page:
                return {"type": "search", "site": "ws", "lang": host.split(".")[0]}
            return {"type": "ws", "host": host, "page": page.replace("_", " "), "url": address}
        if host == "archive.org":
            item = address.split("/details/", 1)[1].split("/")[0] if "/details/" in address else ""
            return {"type": "ia", "item": item, "url": address} if item else {"type": "search", "site": "ia"}
        if host == "raw.githubusercontent.com" and "ebible" in address:
            return {"type": "bible", "url": address}
        return {"type": "search", "site": "other", "hint": address}
    if re.match(r"(?i)catalogue\s+\d", text):
        # "Catalogue 47316 59951": the volumes of one work, in order. "catalogue 1251 + 1252": the
        # same. "catalogue 22120 (Skeat) / 2383": the first number is the chosen edition.
        head = re.sub(r"\(.*?\)", "", text.split("/")[0])
        numbers = re.findall(r"\d{1,6}", head)
        return {"type": "pg", "ids": numbers if (text.startswith("Catalogue") or "+" in head) else numbers[:1]}
    lowered = text.lower()
    if "ebible" in lowered or lowered.startswith("biblenlp"):
        return {"type": "search", "site": "bible", "hint": text}
    ws = re.search(r"(?i)wikisource\s+([a-z]{2,3})\b", text) or re.search(r"(?i)^([a-z]{2,3}) wikisource", text)
    if ws:
        return {"type": "search", "site": "ws", "lang": ws.group(1).lower(), "hint": text}
    if "wikisource" in lowered:
        return {"type": "search", "site": "ws", "lang": row["Language"] or "en", "hint": text}
    if lowered.startswith("catalogue") or "catalogue" in lowered:
        return {"type": "search", "site": "pg", "hint": text}
    if "archive.org" in lowered:
        item = re.search(r"archive\.org\s+([A-Za-z0-9_.-]{8,})", text)
        if item:
            return {"type": "ia", "item": item.group(1), "url": f"https://archive.org/details/{item.group(1)}"}
        return {"type": "search", "site": "ia", "hint": text}
    return {"type": "search", "site": "any", "hint": text}


def main(list_path, work_dir):
    taken, rows = set(), []
    for number, row in enumerate(csv.DictReader(open(list_path, encoding="utf-8")), 2):
        died = row["Author died"].strip()
        language = (row["Language"] or "").strip() or ("en" if row["Group"] == "Christmas carols" else "xx")
        hidden = hidden_countries(row["Hidden in"])
        adult = "Sade" in row["Author"] and "Sadegh" not in row["Author"]
        if adult:
            hidden = sorted(set(hidden) | set(SADE_HIDDEN))
        year = re.search(r"-?\d{3,4}", row["First published"] or "")
        if "La Medeleni" in row["Title"]:
            continue  # coordinator, 16 Dec 2026: no La Medeleni volume loads (withdrawn on Robert's word)
        rows.append(dict(
            line=number, id=work_id(language, row["Title"], row["Author"], taken), group=row["Group"],
            pack=PACK_OF_GROUP[row["Group"]], language=language, title=row["Title"].strip(),
            author=row["Author"].strip(), author_died=int(died) if re.fullmatch(r"-?\d{1,4}", died) else None,
            kind_raw=row["Kind"], kind=KIND_OF_ROW.get(row["Kind"], ""),
            first_published=int(year.group()) if year else None, first_published_text=row["First published"],
            source=source_of(row), source_text=row["Source"], hidden_in_countries=hidden,
            us_only=row["Status"] == "To add (US only)", adult=adult, note=row["Note"]))
    # Spain (16 Dec 2026, Robert: "Spanish works are still a bit low"): the Wikidata list plus
    # famous titles added by hand; same columns as to-load.csv, without Id.
    list_dir = os.path.dirname(os.path.abspath(list_path))
    for number, row in enumerate(csv.DictReader(open(os.path.join(list_dir, "spain.csv"), encoding="utf-8")), 2):
        died = row["Author died"].strip()
        year = re.search(r"-?\d{3,4}", row["First published"] or "")
        rows.append(dict(
            line=number, id=work_id("es", row["Title"], row["Author"], taken), group="Spain", pack="decspain",
            language="es", title=row["Title"].strip(), author=row["Author"].strip(),
            author_died=int(died) if re.fullmatch(r"-?\d{1,4}", died) else None,
            kind_raw=row["Kind"], kind=KIND_OF_ROW.get(row["Kind"], ""),
            first_published=int(year.group()) if year else None, first_published_text=row["First published"],
            source=source_of(row), source_text=row["Source"], hidden_in_countries=hidden_countries(row["Hidden in"]),
            us_only=False, adult=False, note=row["Note"]))
    # The anthems added on 16 Dec 2026: the recheck list (words found by resolve step, from
    # Wikipedia or Wikisource) and the Brazilian town and state anthems on pt Wikisource.
    list_dir = os.path.dirname(os.path.abspath(list_path))
    for number, row in enumerate(csv.DictReader(open(os.path.join(list_dir, "anthems-recheck.csv"), encoding="utf-8")), 2):
        year = re.search(r"-?\d{3,4}", row["first_year"] or "")
        died = re.findall(r"\((\d{4})\)", row["lyricists"] or "")
        rows.append(dict(
            line=number, id=work_id(row["language"], row["title"], row["author"], taken), group="Anthems recheck",
            pack="decanthems", language=row["language"] or "xx", title=row["title"].strip(),
            author=(row["author"] or "Traditional").strip(), author_died=max(map(int, died)) if died else None,
            kind_raw="anthem", kind="poem", first_published=int(year.group()) if year else None,
            first_published_text=row["first_year"], source={"type": "search", "site": "anthem", "pages": row["wikipedia_pages"]},
            source_text=row["wikipedia_pages"], hidden_in_countries=[], us_only=False, adult=False,
            note=f"{row['status']}; {row['country']}; {row['wikidata']}"))
    for number, row in enumerate(csv.DictReader(open(os.path.join(list_dir, "anthems-modern-pt.csv"), encoding="utf-8")), 2):
        source = source_of({"Source": row["source"], "Kind": "anthem", "Group": "", "Language": "pt"})
        rows.append(dict(
            line=number, id=work_id("pt", row["title"], row["author"], taken), group="Brazilian anthems",
            pack="decbrhinos", language="pt", title=row["title"].strip(), author=(row["author"] or "Traditional").strip(),
            author_died=None, kind_raw="anthem", kind="poem", first_published=None, first_published_text="",
            source=source, source_text=row["source"], hidden_in_countries=[], us_only=False, adult=False,
            note=row["why_removed_before"]))
    with open(os.path.join(work_dir, "rows.jsonl"), "w", encoding="utf-8") as out:
        for row in rows:
            out.write(json.dumps(row, ensure_ascii=False) + "\n")
    from collections import Counter
    print(len(rows), "rows;", Counter(r["source"]["type"] for r in rows))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
