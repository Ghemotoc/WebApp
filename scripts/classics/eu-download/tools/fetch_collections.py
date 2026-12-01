"""Fetch the whole of a live classic whose Wikisource page is only a collection's contents page.

What it is for: the live check (1 Dec 2026) found live classics that hold only a collection's
preface, glossary or contents page (Heine's Romanzero held only its Nachwort, Hebel's
Allemannische Gedichte only its glossary), because on those Wikisources each poem or story is a
page of its own, linked from the collection's page, not a subpage of it. This saves the
collection's page and every work it links to, in the page's order, as one source record, so
rebuild_live.py can rebuild the whole book.
Who calls it: a person on a home connection (Wikisource throttles the cloud):
    python3 tools/fetch_collections.py collections.csv
What it reads: collections.csv (id, source_url, pages): `pages` is optional, a "|"-separated list
of page titles to fetch instead of the links found on the collection's page.
What it writes: out/live-sources/<id>.json.gz in the same shape fetch_live_sources.py writes
({"url", "host", "oldid", "main", "subpages": [{title, html}], "collection": true}). An existing
file for the id is replaced, since it held only the contents page.
"""
import csv, gzip, json, os, re, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bs4 import BeautifulSoup
import wsapi_eu
from wsview import link_target

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "out", "live-sources")
# Links that are never part of the book: other namespaces (author, file, help, scan index,
# category, project and template pages) on the Wikisources the live classics come from.
NOT_TEXT = re.compile(
    r"^(Autor|Author|Auteur|Autore|Datei|Archivo|Arquivo|Fil|File|Fichier|Hilfe|Ayuda|Ajuda|Hjälp|Help|"
    r"Index|Índice|Indice|Kategorie|Categoría|Categoria|Kategori|Category|Wikisource|Vorlage|Plantilla|"
    r"Predefinição|Mall|Template|Usuario|Usuário|Benutzer|Användare|User|Portal|Spezial|Especial|Special|"
    r"Diskussion|Discusión|Discussão|Seite|Página|Page|Sida)( discusión| diskussion)?:", re.I)
# The parts of a Wikisource page that are the site's, not the book's: the header with the
# previous and next links, notes, licence boxes and navigation templates.
FURNITURE = ".ws-noexport, .noprint, #textdaten, .ws-header, .navbox, .metadata, .licenseContainer, .mw-editsection"


def content_links(host, main_title, html, author_titles):
    """The titles a collection's page links to, in reading order, once each.

    Inputs: the wiki host, the collection page's title, its HTML and the author's own page
    titles to skip. Returns: a list of page titles (the collection's own subpages included).
    """
    soup = BeautifulSoup(html, "lxml")
    for node in soup.select(FURNITURE):
        node.decompose()
    titles = []
    for link in soup.select("a[href]"):
        target = link_target(host, link["href"])
        if not target or target == main_title or target in titles or target in author_titles:
            continue
        if NOT_TEXT.match(target):
            continue
        titles.append(target)
    return titles


def fetch_collection(work_id, url, pages):
    """Fetch one collection and write its record. Returns the number of pages saved."""
    host = re.match(r"https?://([^/]+)/", url).group(1)
    oldid = re.search(r"oldid=(\d+)", url).group(1)
    # Step 1: the collection's own page, at the revision the credit names.
    data = wsapi_eu.api(host, {"action": "parse", "oldid": oldid, "prop": "text|revid|links", "disablelimitreport": "1"})
    main = data["parse"]
    record = {"url": url, "host": host, "oldid": int(oldid), "collection": True,
              "main": {"title": main["title"], "revid": main["revid"], "html": main["text"]}, "subpages": []}
    # Step 2: the pages to fetch: the list given, or every text page the collection links to.
    if pages:
        titles = pages
    else:
        authors = {link["title"] for link in main.get("links", []) if NOT_TEXT.match(link.get("title", ""))}
        titles = content_links(host, main["title"], main["text"], authors)
    # Step 3: each page, ten per call, with its own subpages right after it (reading order).
    queue, seen, position = list(titles), set(titles), 0
    while position < len(queue) and position < wsapi_eu.MAX_PAGES:
        batch = queue[position:position + wsapi_eu.BATCH]
        rendered = wsapi_eu.parse_batch(host, batch)
        found = []
        for title in batch:
            if title not in rendered:
                print(f"  {work_id}: no page {title}", flush=True)
                continue
            record["subpages"].append({"title": title, "html": rendered[title]})
            found += [child for child in wsapi_eu.children(host, title, rendered[title]) if child not in seen]
        seen.update(found)
        queue[position + len(batch):position + len(batch)] = found
        position += len(batch)
    with gzip.open(os.path.join(OUT, work_id + ".json.gz"), "wt", encoding="utf-8") as out:
        json.dump(record, out, ensure_ascii=False)
    return len(record["subpages"])


def main():
    """Fetch every collection listed in the CSV named on the command line."""
    os.makedirs(OUT, exist_ok=True)
    rows = list(csv.DictReader(open(sys.argv[1], encoding="utf-8")))
    for row in rows:
        pages = [title for title in (row.get("pages") or "").split("|") if title]
        try:
            count = fetch_collection(row["id"], row["source_url"], pages)
            print(f"{row['id']}: {count} pages", flush=True)
        except Exception as error:  # reported, never hidden; the next collection still runs
            print(f"{row['id']}: ERROR {error}", flush=True)
    print("== done", flush=True)


if __name__ == "__main__":
    main()
