"""Download the Arabic and Persian Wikisource works, with all their parts (Job 2, 1 Dec 2026).

What it does: for every work in work/plan.json that has a page title, renders the page through the
MediaWiki API and follows its parts, so a work that came down as one short page in the first download
(a contents page, a selection page, one poem of a divan) comes down whole this time:
  1. Subpages ("Title/Part"): the ones the page links to, in link order, then any other subpage the
     wiki holds under the title (Special:PrefixIndex, through list=allpages), up to three levels deep.
  2. A contents page whose parts have their own titles ("المعلقات" lists "معلقة عنترة بن شداد"):
     when the page has no subpages and is mostly links, the main-namespace pages it links to are
     fetched in link order (marked "listed"), with their own subpages.
  3. A row that names an author's page: the link on it whose title is the work's title, else missing.
Raw records go to raw/ws/<lang>/<id>.json (git-ignored); a restart skips works already saved.

Who calls it: a person, after tools/plan_ws.py and tools/search_ws.py --accept:
    python3 tools/fetch_ws.py ar fa
What comes next: tools/build_ws.py converts the records into the packs.
"""
import json
import re
import sys
import unicodedata
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from wsapi_arfa import parse_page, parse_batch, query_all  # noqa: E402
import wsapi_eu  # noqa: E402  (importable once wsapi_arfa has set the path)
import convert_ws  # noqa: E402
from bs4 import BeautifulSoup  # noqa: E402
from wsview import link_target  # noqa: E402

HERE = Path(__file__).resolve().parents[1]
MAX_PAGES = 2000          # a whole divan can hold several hundred poems
BATCH = 20                # pages rendered per API call (fewer, larger requests than wsapi_eu's 10)
# Namespaces whose pages are never part of a work's text (ar and fa names, and English aliases).
OTHER_NAMESPACES = re.compile(r"^(مؤلف|تصنيف|قالب|ملف|بوابة|ويكي مصدر|مساعدة|صفحة|فهرس|مستخدم|"
                              r"پدیدآورنده|رده|الگو|پرونده|درگاه|ویکی‌نبشته|ویکی نبشته|راهنما|برگه|فهرست|کاربر|"
                              r"Author|Category|Template|File|Portal|Wikisource|Help|Page|Index|User|Special|ویژه|خاص):")
AUTHOR_PAGE = re.compile(r"^(مؤلف|پدیدآورنده|Author):")


def plain(text):
    """Compare titles without vowel marks, tatweel, ZWNJ or alef/yeh/kaf spelling variants."""
    text = unicodedata.normalize("NFKC", text)
    text = re.sub(r"[ً-ْٰـ‌‏‎]", "", text)
    text = re.sub("[أإآٱ]", "ا", text).replace("ي", "ی").replace("ى", "ی").replace("ك", "ک").replace("ة", "ه")
    return re.sub(r"\s+", " ", text).strip()


# The site's header, notices and category links: never part of a contents list.
HEADER_SELECTORS = [".wst-header", ".ws-header", ".ws-noexport", ".noprint", "#headertemplate", ".headertemplate",
                    ".catlinks", ".mw-editsection", ".metadata", ".metadata1", ".ambox", "style", "script"]


def light_soup(html):
    """The page without its header and notices, but with its tables (a contents list is often a table)."""
    soup = BeautifulSoup(html, "lxml")
    for selector in HEADER_SELECTORS:
        for node in soup.select(selector):
            if not node.decomposed:
                node.decompose()
    return soup


def content_links(host, title, html):
    """Main-namespace pages linked from the page's text, in order (header and notices removed)."""
    targets = []
    for link in light_soup(html).select("a[href]"):
        target = link_target(host, link["href"])
        if not target or target == title or OTHER_NAMESPACES.match(target) or target in targets:
            continue
        targets.append(target)
    return targets


def own_text_length(html):
    """Letters on the page that are not inside a link: little own text means a contents page."""
    soup = light_soup(html)
    for link in soup.select("a"):
        link.decompose()
    return len(re.sub(r"\W", "", soup.get_text()))


def contents_share(html):
    """Share of the page's letters that sit inside links (tables included): a contents list is mostly links."""
    soup = light_soup(html)
    total = len(re.sub(r"\W", "", soup.get_text())) or 1
    linked = sum(len(re.sub(r"\W", "", a.get_text())) for a in soup.select("a"))
    return linked / total


def subpages_of(host, title, html, ask_wiki):
    """A page's own subpages: those it links to, in order, then (top level only) the rest the wiki holds."""
    linked = wsapi_eu.children(host, title, html)
    if not ask_wiki:
        return linked, 0
    held = [p["title"] for p in query_all(host, {"list": "allpages", "apprefix": title + "/",
                                                 "apnamespace": "0", "aplimit": "max"}, "allpages")]
    extra = [t for t in held if t not in linked]
    return linked + extra, len(extra)


def expand(host, titles, depth, pages, seen):
    """Render pages in batches, then each page's subpages right after it (reading order).

    Inputs: sibling titles, their depth (1 = a part of the work), the output list and the set of
    titles already taken. Appends {title, html, depth} dicts to `pages`.
    """
    for start in range(0, len(titles), BATCH):
        if len(pages) >= MAX_PAGES:
            return
        batch = [t for t in titles[start:start + BATCH] if t not in seen]
        seen.update(batch)
        rendered = parse_batch(host, batch) if batch else {}
        for title in batch:
            if title not in rendered or len(pages) >= MAX_PAGES:
                continue
            pages.append({"title": title, "html": rendered[title], "depth": depth})
            if depth < 3:
                children = [c for c in wsapi_eu.children(host, title, rendered[title]) if c not in seen]
                expand(host, children, depth + 1, pages, seen)


def author_page_target(host, title, html, work_title):
    """On an author's page, the linked page that carries the work's own title, or None."""
    wanted = plain(work_title)
    for target in content_links(host, title, html):
        if plain(target) == wanted or plain(target).startswith(wanted + " ("):
            return target
    return None


# An editions page ("الطبعات" on ar, "ویرایش‌ها" or "چاپ‌ها" on fa) lists one page per printing,
# named "Title (1881)". The work is on the edition's page.
EDITIONS_MARK = re.compile(r"الطبعات|ویرایش‌ها|ویرایشها|چاپ‌ها|نسخه‌ها")
EDITION_TITLE = re.compile(r"\((1[0-9]{3}|20[0-9]{2}|[۰-۹]{4}|[٠-٩]{4})\)$")


def edition_target(host, title, html):
    """On an editions page, the first edition's page; None on any other page."""
    soup = light_soup(html)
    if not EDITIONS_MARK.search(soup.get_text(" ")):
        return None
    editions = [t for t in content_links(host, title, html) if EDITION_TITLE.search(t)]
    return editions[0] if editions else None


def fetch(work, out_dir):
    """Download one work and save its raw record; returns a one-line summary."""
    path = out_dir / (work["id"] + ".json")
    if path.exists():
        return None
    host, title = work["host"], work["title"]
    main = parse_page(host, title)
    # Step 1: a row naming an author's page: go to the work's own page if the author page links it.
    if main and AUTHOR_PAGE.match(main[0]):
        target = author_page_target(host, main[0], main[2], work["row"]["title_original"])
        main = parse_page(host, target) if target else None
        if main is None:
            json.dump({"title": title, "missing": True, "reason": "an author's page, no page for the work"},
                      open(path, "w"), ensure_ascii=False)
            return f"{work['id']}: MISSING (author page)"
    if main is None:
        json.dump({"title": title, "missing": True, "reason": "page not found"}, open(path, "w"), ensure_ascii=False)
        return f"{work['id']}: MISSING {title}"
    # Step 1b: an editions page: take the (first) edition's own page.
    edition = edition_target(host, main[0], main[2])
    if edition:
        main = parse_page(host, edition) or main
    final_title, revid, html = main
    record = {"host": host, "title": final_title, "revid": revid, "html": html, "subpages": []}
    # Step 2: the work's own subpages, linked ones first, then any other the wiki holds.
    children, unlinked = subpages_of(host, final_title, html, ask_wiki=True)
    record["unlinked_subpages"] = unlinked
    pages, seen = [], {final_title}
    if children:
        expand(host, children, 1, pages, seen)
    else:
        # Step 3: a contents page with parts under their own titles: follow its links.
        links = content_links(host, final_title, html)
        # A short poem can hold under 3,000 letters too, so the page must also be mostly links
        # (Zuhayr's mu'allaqa links only back to its collection, 1 Dec 2026).
        if links and own_text_length(html) < 3000 and contents_share(html) > 0.5:
            record["listed"] = True
            expand(host, links, 1, pages, seen)
    for page in pages:
        page["revid"] = revid
    record["subpages"] = pages
    record["capped"] = len(pages) >= MAX_PAGES
    json.dump(record, open(path, "w"), ensure_ascii=False)
    kind = "listed" if record.get("listed") else "subpages"
    return f"{work['id']}: {final_title} rev {revid} + {len(pages)} {kind}" + (f" ({unlinked} unlinked)" if unlinked else "")


def main(languages):
    plan = json.load(open(HERE / "work" / "plan.json"))
    for language in languages:
        out_dir = HERE / "raw" / "ws" / language
        out_dir.mkdir(parents=True, exist_ok=True)
        for work in plan[language]:
            if not work.get("title"):
                continue  # an unlinked row with no accepted page
            try:
                summary = fetch(work, out_dir)
                if summary:
                    print(summary, flush=True)
            except Exception as error:  # one bad page must not stop the run; it is listed in the log
                print(f"{work['id']}: ERROR {error}", flush=True)


if __name__ == "__main__":
    main(sys.argv[1:])
