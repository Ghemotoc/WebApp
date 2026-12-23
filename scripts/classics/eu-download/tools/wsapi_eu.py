"""Faster Wikisource downloader through the API (CONTENT thread, 27 Nov 2026).

Page views were rate-limited to about one page a second, which would take a day for the
European list. The API answers again, so this asks action=parse to render up to BATCH subpages
in one call: the wikitext is a list of transclusions ({{:Title/Chapter}}), each after a marker,
and the HTML is cut back into pages at the markers. Relative links inside a page ([[/Глава I]])
resolve against the parse title, a placeholder, so they are mapped back onto the page's own title.
Same rules as wsfetch_eu.py otherwise (three levels, MAX_PAGES, /ДО skipped when /ВТ exists).
Usage: wsapi_eu.py rows.json <lang>. Output: raw/eu/<lang>/<id>.json.
"""
import json, os, re, sys, time, urllib.parse, urllib.request, ssl
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bs4 import BeautifulSoup
from wsfetch_eu import choose, MAX_PAGES
from wsview import link_target

USER_AGENT = "classics-text-checker/1.0"  # generic on purpose: no project name or address goes out
CONTEXT = ssl.create_default_context(cafile=os.environ.get("SSL_CERT_FILE") or None)
PLACEHOLDER = "Text batch"
OLD_PLACEHOLDER = "Ghemotoc batch"  # in pages stored before 19 Dec 2026; never sent any more
BATCH = 10

def api(host, params):
    """POST one API call; back off on 429, 5xx and maxlag. Returns the decoded JSON."""
    body = urllib.parse.urlencode(dict(params, format="json", formatversion="2", maxlag="5")).encode()
    for attempt in range(60):
        time.sleep(1.2)
        try:
            request = urllib.request.Request(f"https://{host}/w/api.php", data=body, headers={"User-Agent": USER_AGENT})
            with urllib.request.urlopen(request, timeout=180, context=CONTEXT) as response:
                data = json.loads(response.read().decode("utf-8"))
            if data.get("error", {}).get("code") == "maxlag": time.sleep(5 + 5 * attempt); continue
            return data
        except urllib.error.HTTPError as error:
            if error.code in (429, 500, 502, 503, 504):
                wait = min(300, int(error.headers.get("retry-after") or 5) + 10 * attempt)
                print(f"  {error.code}, waiting {wait}s", file=sys.stderr, flush=True); time.sleep(wait); continue
            raise
        except json.JSONDecodeError as error:
            # Not JSON: usually a server error page for a render too large or too slow. Retrying the
            # same call for hours never helps (16 Dec 2026), so give up after three tries.
            print(f"  error {error}", file=sys.stderr, flush=True)
            bad_json = locals().get("bad_json", 0) + 1
            if bad_json >= 3: raise RuntimeError("the API did not answer with JSON three times")
            time.sleep(10 * bad_json)
        except Exception as error:
            print(f"  error {error}", file=sys.stderr, flush=True); time.sleep(10 * (attempt + 1))
    raise RuntimeError("gave up")

def parse_page(host, title):
    """One page: (final title, revid, html) or None when it does not exist."""
    data = api(host, {"action": "parse", "page": title, "redirects": "1", "prop": "text|revid", "disablelimitreport": "1"})
    if "error" in data: return None
    parsed = data["parse"]
    return parsed["title"], parsed["revid"], parsed["text"]

def remap(html, page_title, placeholder):
    """Point links made relative to the placeholder back at the page that holds them."""
    target = "/wiki/" + urllib.parse.quote(page_title.replace(" ", "_")) + "/"
    for form in (urllib.parse.quote(placeholder.replace(" ", "_")), placeholder.replace(" ", "_")):
        html = html.replace(f"/wiki/{form}/", target)
        # A relative link to a subpage that "does not exist" under the placeholder is a red link:
        # point it at the real subpage (16 Dec 2026: these subpages were being missed).
        html = re.sub(r'/w/index\.php\?title=' + re.escape(form) + r'/([^"&]+)&amp;action=edit&amp;redlink=1',
                      lambda m: target + m.group(1), html)
    return html

def parse_batch(host, titles, placeholder=None):
    """Render several pages in one call; returns {title: html} for the pages that exist.
    placeholder: the title the batch is rendered as; by default one beside the pages."""
    # The placeholder sits beside the pages, so "../Sibling" links resolve as they do on each page.
    if placeholder is None:
        placeholder = titles[0].rsplit("/", 1)[0] + "/" + PLACEHOLDER if "/" in titles[0] else PLACEHOLDER
    text = "\n".join(f'<div class="ghbatch">{index}</div>\n{{{{:{title}}}}}\n' for index, title in enumerate(titles))
    data = api(host, {"action": "parse", "title": placeholder, "text": text, "contentmodel": "wikitext",
                      "prop": "text", "disablelimitreport": "1"})
    html = data.get("parse", {}).get("text", "")
    pieces = re.split(r'<div class="ghbatch">(\d+)</div>', html)
    out = {}
    for position in range(1, len(pieces) - 1, 2):
        title = titles[int(pieces[position])]
        segment = pieces[position + 1]
        # A missing page transcludes as a red link to itself.
        if "redlink=1" in segment and len(BeautifulSoup(segment, "lxml").get_text().strip()) < 200: continue
        out[title] = '<div class="mw-parser-output">' + remap(segment, title, placeholder) + "</div>"
    return out

# Besides "Title/Part", some Wikisources name a work's parts "Title - Part" (fi: "Kalevala - Ensimmäinen
# runo", 30 Nov 2026). These separators after the work's own title mark one of its parts.
PART_SEPARATORS = ("/", " - ", " – ", " — ")

def children(host, title, html):
    """This page's own subpages in link order; old-spelling copies skipped when a modern twin exists."""
    soup = BeautifulSoup(html, "lxml")
    subs = []
    for link in soup.select("a[href]"):
        target = link_target(host, link["href"])
        if target and target != title and target.startswith(tuple(title + mark for mark in PART_SEPARATORS)) \
                and target not in subs:
            subs.append(target)
    modern = {s[:-3] for s in subs if s.endswith("/ВТ")}
    return [s for s in subs if not (s.endswith("/ДО") and s[:-3] in modern)]

def fetch(work_id, host, title, out_dir, author):
    path = os.path.join(out_dir, work_id + ".json")
    if os.path.exists(path): return
    main = parse_page(host, title)
    if main and len(BeautifulSoup(main[2], "lxml").get_text()) < 20000 and not children(host, main[0], main[2]):
        chosen = choose(host, main[0], main[2], author)
        if chosen:
            main = parse_page(host, chosen) or main
    if main is None:
        json.dump({"title": title, "missing": True}, open(path, "w")); print(f"{work_id}: MISSING {title}", flush=True); return
    record = {"host": host, "title": main[0], "revid": main[1], "html": main[2], "subpages": []}
    # Breadth by level, but each page's children are placed right after it, so reading order holds.
    order = [(s, 1) for s in children(host, main[0], main[2])]
    seen, pages, index = set(s for s, _ in order), {}, 0
    while index < len(order) and len(pages) < MAX_PAGES:
        batch = [t for t, _ in order[index:index + BATCH]]
        got = parse_batch(host, batch)
        inserted = 0
        for offset, (sub, depth) in enumerate(order[index:index + BATCH]):
            if sub not in got: continue
            pages[sub] = (got[sub], depth)
            if depth < 3:
                deeper = [(s, depth + 1) for s in children(host, sub, got[sub]) if s not in seen]
                seen.update(s for s, _ in deeper)
                place = index + BATCH + inserted
                order[place:place] = deeper; inserted += len(deeper)
        index += len(batch)
    # Reading order: a parent, then its children, depth first, following the order list.
    def emit(parent, depth):
        for sub, level in order:
            if level == depth and sub.rsplit("/", 1)[0] == parent and sub in pages:
                record["subpages"].append({"title": sub, "revid": main[1], "html": pages[sub][0], "depth": level})
                emit(sub, depth + 1)
    emit(main[0], 1)
    # Pages whose parent was renamed by a redirect still count, in list order.
    listed = {s["title"] for s in record["subpages"]}
    for sub, level in order:
        if sub in pages and sub not in listed:
            record["subpages"].append({"title": sub, "revid": main[1], "html": pages[sub][0], "depth": level})
    # Pages left in the list when the limit stopped the download: the work is incomplete.
    # Always written, so the builder can tell a new download from one saved under the old limit.
    record["capped"] = index < len(order)
    if record["capped"]:
        print(f"{work_id}: STOPPED at {MAX_PAGES} pages, {len(order) - index} not fetched", flush=True)
    json.dump(record, open(path, "w"), ensure_ascii=False)
    print(f"{work_id}: {main[0]} rev {main[1]} + {len(record['subpages'])} subpages", flush=True)

# A row naming an author's page instead of a work: nothing to download (30 Nov 2026).
AUTHOR_PAGE = re.compile(r"^(Szerző|Autor|Author|Auteur|Autore|Автор|Аўтар|Հեղինակ|Tekijä|Spisovatel|Avtor|Pisac|Писац|Συγγραφέας):")
# A ProofreadPage scan index (uk "Індекс:", be "Індэкс:", es and pt "Índice:", fr "Livre:", ca "Llibre:").
SCAN_INDEX = re.compile(r"^(Індекс|Індэкс|Índice|Livre|Llibre|Index|Dizin):")

def book_from_scans(host, index_title):
    """The main-namespace page that shows this scanned book, if one exists.

    Looks at which ordinary pages transclude the index's first pages and returns the shortest such
    title (the book's top page rather than one chapter), or None."""
    data = api(host, {"action": "query", "list": "proofreadpagesinindex", "prppiititle": index_title,
                      "prppiiprop": "title", "prppiilimit": "40"})
    pages = [p["title"] for p in data.get("query", {}).get("proofreadpagesinindex", [])]
    if not pages: return None, []
    found = api(host, {"action": "query", "prop": "transcludedin", "titles": "|".join(pages[:40]),
                       "tinamespace": "0", "tilimit": "max"})
    users = {t["title"] for page in found.get("query", {}).get("pages", []) for t in page.get("transcludedin", [])}
    if not users: return None, pages
    # The book's top page: the shortest title among the pages that show its scans.
    return min(users, key=lambda name: (name.count("/"), len(name))), pages

def fetch_index(work_id, host, index_title, out_dir, author):
    """A scanned book: prefer the ordinary page that already shows it; otherwise read the index's
    pages in order, ten per call. Transcluding a scan page leaves out its header and footer
    (they sit in <noinclude>), so only the page body is kept."""
    path = os.path.join(out_dir, work_id + ".json")
    if os.path.exists(path): return
    top, _ = book_from_scans(host, index_title)
    if top:
        print(f"{work_id}: {index_title} is shown on {top}", flush=True)
        return fetch(work_id, host, top, out_dir, author)
    # Every page of the index, in order (the API pages through long books); pageid 0 means the
    # scan page was never transcribed.
    listed, params = [], {"action": "query", "list": "proofreadpagesinindex", "prppiititle": index_title,
                          "prppiiprop": "ids|title", "prppiilimit": "max"}
    while True:
        data = api(host, params)
        listed += data.get("query", {}).get("proofreadpagesinindex", [])
        if "continue" not in data: break
        params = dict(params, **data["continue"])
    all_pages = [p["title"] for p in listed if p.get("pageid")]
    # Most Ukrainian indexes are scans with only a few pages typed in (30 Nov 2026): a book with
    # less than 90% of its pages transcribed would come out with holes, so it is recorded as missing.
    if not listed or len(all_pages) < 0.9 * len(listed):
        reason = f"scans mostly not transcribed ({len(all_pages)} of {len(listed)} pages)"
        json.dump({"title": index_title, "missing": True, "reason": reason}, open(path, "w"))
        print(f"{work_id}: MISSING {index_title} ({reason})", flush=True); return
    revid = api(host, {"action": "query", "prop": "revisions", "titles": index_title, "rvprop": "ids"})
    revid = (revid.get("query", {}).get("pages") or [{}])[0].get("revisions", [{}])[0].get("revid", 0)
    record = {"host": host, "title": index_title, "revid": revid, "html": "", "subpages": [], "from_scans": True}
    for start in range(0, len(all_pages), BATCH):
        batch = all_pages[start:start + BATCH]
        got = parse_batch(host, batch, placeholder=PLACEHOLDER)
        for title in batch:
            if title in got:
                record["subpages"].append({"title": title, "revid": revid, "html": got[title], "depth": 1})
    json.dump(record, open(path, "w"), ensure_ascii=False)
    print(f"{work_id}: {index_title} rev {revid} + {len(record['subpages'])} scan pages", flush=True)

if __name__ == "__main__":
    rows_file, language = sys.argv[1], sys.argv[2]
    out_dir = os.path.join(os.path.dirname(os.path.abspath(rows_file)), "..", "raw", "eu", language)
    os.makedirs(out_dir, exist_ok=True)
    for work_id, host, title, author, _ in json.load(open(rows_file))[language]:
        if AUTHOR_PAGE.match(title):
            json.dump({"title": title, "missing": True, "reason": "an author's page, not a work"},
                      open(os.path.join(out_dir, work_id + ".json"), "w")); continue
        try:
            if SCAN_INDEX.match(title): fetch_index(work_id, host, title, out_dir, author)
            else: fetch(work_id, host, title, out_dir, author)
        except Exception as error:
            print(f"{work_id}: ERROR {error}", flush=True)
