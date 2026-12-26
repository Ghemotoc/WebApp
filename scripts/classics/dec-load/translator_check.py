"""translator_check: refuses a new pack row whose source names a translator the row doesn't credit
(the coordinator, 26 Dec 2026, after 423 live books were found with an uncredited translator and 17
with the translator standing as author; a translator has rights too).

A row is refused when its source names a translator and either
- the row's translator_name is empty, or
- the row's author is that translator (a translator is never the author: Robert, 26 Dec 2026).
The source's translator comes from the header of a Wikisource page (the translator field of the
header template, in the wiki's own language) or, for a Gutenberg book, from the catalogue's
"[Translator]" credit. Other sources are not checked here.

Only new rows are checked: full rows (with chapters, not details_only, labels_only or flags_only)
whose id is not in a pack already loaded. A repair of a live book is left to the credit pack.

Usage: python3 translator_check.py <loaded packs...> -- <packs to check...>
Prints one line per refused row and a total per pack; exits 1 if any pack has one.
Wikisource headers are read from ~/Ghemotoc/dec-raw/wshead-cache/<host>.jsonl and fetched when
missing: 50 revisions a request, one request at a time, 8 s apart, maxlag 5, waiting out 429/503.
Who calls it: load-one.sh before every run (with the twin check).
"""
import csv
import gzip
import json
import os
import re
import sys
import time
import unicodedata
import urllib.parse
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
PACKS = os.path.join(HERE, "..", "..", "..", "content", "classics", "bulk-2026-11")
CACHE = os.path.expanduser(os.environ.get("CLASSICS_WSHEAD_CACHE", "~/Ghemotoc/dec-raw/wshead-cache"))
PG_CATALOG = os.path.expanduser(os.environ.get("CLASSICS_PG_CATALOG", "~/Ghemotoc/dec-raw/pg_catalog.csv"))
USER_AGENT = "classics-text-checker/1.0"

TRANSLATOR_FIELD = re.compile(
    r"^(translator\d?|override_translator|section_translator|nome e cognome del traduttore|übersetzer|tłumacz|"
    r"fordító|μεταφραστής|అనువాదం|переводчик|prevoditelj|översättare|перекладач|перевизначити_перекладача|"
    r"مترجم|traducător|अनुवादक|vertaler|tradutor|tõlkija|tradukinto|prevodilac|çevirmen|מתרגם|traductor|"
    r"traducteur|traduttore|oversætter|oversetter|kääntäjä|překladatel|prekladateľ|vertėjas|譯者|译者|翻譯|翻译)$")
NO_ONE = re.compile(r"(?i)^(no|none|unknown|anonymous|anonyme|anonimo|anon\.?|nieznany|okänd|onbekend|unbekannt|"
                    r"অজ্ঞাত|闕名|\?|-|—)$")


def clean(value):
    """A header value as plain text: comments, templates and markup out, a link as its label."""
    value = re.sub(r"<!--.*?-->", "", value, flags=re.S)
    value = re.sub(r"\[\[(?:[^|\]]*\|)?([^\]]*)\]\]", r"\1", value)
    value = re.sub(r"\{\{[^{}]*\}\}", "", value)
    value = re.sub(r"'''?|<[^>]+>", "", value)
    return value.strip(" \n\t.,;:")


def header_translators(text):
    """The translators a Wikisource page's header names (positional {{Titel|…|översättare=…}} too)."""
    names = []
    for key, value in re.findall(r"\|\s*([^=|{}\n]{2,40}?)\s*=((?:\[\[[^\]]*\]\]|[^|}])*)", text[:4000]):
        if TRANSLATOR_FIELD.match(key.strip().lower()):
            value = clean(value)
            if value and not value.startswith("{{") and not NO_ONE.match(value):
                names.append(value)
    return names


def catalogue_translators(authors):
    """The "[Translator]" names in a Gutenberg catalogue credit ("Cox, Frances Elizabeth, 1812-1897 [Translator]")."""
    names = []
    for part in authors.split(";"):
        if "[Translator]" in part:
            name = re.sub(r"\[.*?\]|,?\s*\d{3,4}\??-(\d{3,4})?\??", "", part).strip(" ,")
            if "," in name:
                last, first = name.split(",", 1)
                name = f"{first.strip()} {last.strip()}"
            names.append(name)
    return names


def name_words(name):
    name = unicodedata.normalize("NFKD", (name or "").lower())
    name = "".join(c for c in name if not unicodedata.combining(c))
    return {w for w in re.findall(r"\w+", name) if len(w) > 1}


def same_person(a, b):
    """Two names for one person: every word of the shorter name is in the longer one (two or more words),
    or the names are equal (a one-word name, such as 魯迅)."""
    wa, wb = name_words(a), name_words(b)
    if not wa or not wb:
        return False
    if wa == wb:
        return True
    short, long_ = (wa, wb) if len(wa) <= len(wb) else (wb, wa)
    return len(short) >= 2 and short <= long_


def refuse_reason(row, translators):
    """Why a row is refused, or None. translators: the names its source gives."""
    if not translators:
        return None
    named = ", ".join(translators)
    if any(same_person(row.get("author"), t) for t in translators):
        return f"the author shown, {row.get('author')}, is the source's translator ({named})"
    if not (row.get("translator_name") or "").strip():
        return f"the source names a translator ({named}) and the translator field is empty"
    return None


def rows_of(pack):
    with gzip.open(os.path.join(PACKS, f"works-{pack}.jsonl.gz"), "rt", encoding="utf-8") as f:
        return [json.loads(line) for line in f if line.strip()]


def full(row):
    return bool(row.get("id") and row.get("title") and row.get("chapters")) and not (
        row.get("details_only") or row.get("labels_only") or row.get("flags_only") or row.get("delete")
        or row.get("withdraw"))


def wikisource_address(url):
    match = re.match(r"https?://([a-z-]+\.wikisource\.org)/w/index\.php\?oldid=(\d+)", url or "")
    return (match.group(1), match.group(2)) if match else None


def headers_for(addresses):
    """{(host, oldid): header text} from the cache, fetching what is missing."""
    os.makedirs(CACHE, exist_ok=True)
    found = {}
    by_host = {}
    for host, oldid in addresses:
        by_host.setdefault(host, set()).add(oldid)
    for host, oldids in sorted(by_host.items()):
        path = os.path.join(CACHE, f"{host}.jsonl")
        if os.path.exists(path):
            for line in open(path, encoding="utf-8"):
                item = json.loads(line)
                if item["oldid"] in oldids:
                    found[(host, item["oldid"])] = item["text"]
        missing = sorted(oldids - {oldid for (h, oldid) in found if h == host})
        for start in range(0, len(missing), 50):
            batch = missing[start:start + 50]
            url = f"https://{host}/w/api.php?" + urllib.parse.urlencode({
                "action": "query", "revids": "|".join(batch), "prop": "revisions", "rvprop": "content|ids",
                "rvslots": "main", "rvsection": "0", "format": "json", "maxlag": "5"})
            data = fetch(url)
            with open(path, "a", encoding="utf-8") as cache:
                for page in data.get("query", {}).get("pages", {}).values():
                    for rev in page.get("revisions", []):
                        text = rev["slots"]["main"].get("*", "")[:4000]
                        found[(host, str(rev["revid"]))] = text
                        cache.write(json.dumps({"oldid": str(rev["revid"]), "text": text}, ensure_ascii=False) + "\n")
            time.sleep(8)
    return found


def fetch(url):
    while True:
        try:
            answer = urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": USER_AGENT}), timeout=60)
            data = json.load(answer)
            if data.get("error", {}).get("code") == "maxlag":
                time.sleep(60)
                continue
            return data
        except urllib.error.HTTPError as error:
            if error.code in (429, 503):
                time.sleep(max(60, int(error.headers.get("Retry-After") or 60)))
                continue
            raise


def catalogue():
    """{Gutenberg number: [translators]} from the local catalogue file."""
    out = {}
    if os.path.exists(PG_CATALOG):
        for item in csv.DictReader(open(PG_CATALOG, encoding="utf-8")):
            names = catalogue_translators(item.get("Authors") or "")
            if names:
                out[item["Text#"]] = names
    return out


def main(argv):
    split = argv.index("--") if "--" in argv else 0
    loaded, new_packs = argv[:split], argv[split + 1:]
    loaded_ids = {row.get("id") for pack in loaded for row in rows_of(pack)}
    work = {pack: [row for row in rows_of(pack) if full(row) and row["id"] not in loaded_ids] for pack in new_packs}
    headers = headers_for({a for rows in work.values() for row in rows
                           for a in [wikisource_address(row.get("source_url"))] if a})
    pg = catalogue()
    refused_any = False
    for pack, rows in work.items():
        refused = 0
        for row in rows:
            address = wikisource_address(row.get("source_url"))
            if address:
                translators = header_translators(headers.get(address, ""))
            else:
                number = re.search(r"gutenberg\.org/ebooks/(\d+)", row.get("source_url") or "")
                translators = pg.get(number.group(1), []) if number else []
            reason = refuse_reason(row, translators)
            if reason:
                refused += 1
                print(f"{pack}: {row['id']} ({row.get('title')}): {reason}")
        print(f"{pack}: {refused} row(s) refused for an uncredited translator, of {len(rows)} new")
        refused_any = refused_any or refused > 0
    return 1 if refused_any else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
