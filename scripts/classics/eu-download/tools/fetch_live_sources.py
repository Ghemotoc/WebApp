"""Fetch the source text of every classic already live, for the word-for-word check (1 Dec 2026).

What it is for: the CONTENT thread compares each live classic with its source, so this saves the
source exactly as the source site serves it, one gzip file per work.
Who calls it: a person on a home connection (Wikisource throttles the cloud):
    python3 tools/fetch_live_sources.py
What it reads: content/classics/bulk-2026-11/works-*.jsonl.gz (each work's id and source_url) and
content/classics/texts/classic-*.md (the 20 trial classics; their source_note holds the url).
What it writes, in out/live-sources/:
- Wikisource: <id>.json.gz, {"url", "host", "oldid", "main": {title, revid, html}, "subpages":
  [{title, revid, html}]}. The main page is rendered at the exact revision in the credit
  (action=parse&oldid=); its subpages are found the same way the downloader finds them
  (wsapi_eu.children) and rendered at their current revision, ten per call.
- Standard Ebooks: <id>.xhtml.gz, the book's single-page XHTML.
- Project Gutenberg: <id>.txt.gz, the plain-text UTF-8 file.
- Any other site: <id>.html.gz, the page as served.
- _missing.csv: id, url, HTTP status (or the error) for anything it could not get.
Safe to stop and start again: a work whose file exists is skipped. Polite: about one request a
second per host (wsapi_eu.api waits 1.2 s per call; plain downloads wait 1 s), and 429 or 5xx
answers are retried with a growing pause.
"""
import csv, glob, gzip, json, os, re, sys, time, urllib.error, urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import wsapi_eu

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
OUT = os.path.join(HERE, "..", "out", "live-sources")
MISSING = os.path.join(OUT, "_missing.csv")
# The six Project Gutenberg texts among the trial classics: their files carry no ebook number,
# so the numbers are listed here (Project Gutenberg's own catalogue).
GUTENBERG_TRIALS = {
    "classic-15-a-christmas-carol": 46,
    "classic-16-the-raven": 1065,
    "classic-17-the-fall-of-the-house-of-usher": 932,
    "classic-18-the-yellow-wallpaper": 1952,
    "classic-19-the-rime-of-the-ancient-mariner": 151,
    "classic-20-goblin-market": 16950,
}


def live_works():
    """Every live classic as (id, url): the bulk packs first, then the trial classics."""
    works = []
    for path in sorted(glob.glob(os.path.join(REPO, "content/classics/bulk-2026-11/works-*.jsonl.gz"))):
        for line in gzip.open(path, "rt", encoding="utf-8"):
            work = json.loads(line)
            works.append((work["id"], work.get("source_url") or ""))
    for path in sorted(glob.glob(os.path.join(REPO, "content/classics/texts/classic-*.md"))):
        work_id = os.path.basename(path)[:-3]
        note = next((line for line in open(path, encoding="utf-8") if line.startswith("source_note:")), "")
        match = re.search(r"https?://\S+?(?=,|\s|$)", note)
        if match: works.append((work_id, match.group(0)))
        elif work_id in GUTENBERG_TRIALS:
            number = GUTENBERG_TRIALS[work_id]
            works.append((work_id, f"https://www.gutenberg.org/cache/epub/{number}/pg{number}.txt"))
        else: works.append((work_id, ""))
    return works


def download(url):
    """One plain GET with retries on 429 and 5xx. Returns (status, bytes); bytes is None on failure."""
    for attempt in range(8):
        time.sleep(1)
        try:
            request = urllib.request.Request(url, headers={"User-Agent": wsapi_eu.USER_AGENT})
            with urllib.request.urlopen(request, timeout=120, context=wsapi_eu.CONTEXT) as response:
                return response.status, response.read()
        except urllib.error.HTTPError as error:
            if error.code in (429, 500, 502, 503, 504):
                time.sleep(min(300, 10 * (attempt + 1))); continue
            return error.code, None
        except Exception as error:
            last = str(error); time.sleep(10 * (attempt + 1))
    return "gave up", None


def wikisource_source(url):
    """The main page at the credited revision, plus its subpages. Returns the record or None."""
    host = re.match(r"https?://([^/]+)/", url).group(1)
    oldid = re.search(r"oldid=(\d+)", url).group(1)
    data = wsapi_eu.api(host, {"action": "parse", "oldid": oldid, "prop": "text|revid", "disablelimitreport": "1"})
    if "error" in data: return None
    main = data["parse"]
    record = {"url": url, "host": host, "oldid": int(oldid),
              "main": {"title": main["title"], "revid": main["revid"], "html": main["text"]}, "subpages": []}
    # The same three levels the downloader follows, in reading order.
    queue = [(title, 1) for title in wsapi_eu.children(host, main["title"], main["text"])]
    seen = {title for title, _ in queue}
    position = 0
    while position < len(queue) and position < wsapi_eu.MAX_PAGES:
        batch = queue[position:position + wsapi_eu.BATCH]
        rendered = wsapi_eu.parse_batch(host, [title for title, _ in batch])
        found = []
        for title, depth in batch:
            if title not in rendered: continue
            record["subpages"].append({"title": title, "html": rendered[title]})
            if depth < 3:
                found += [(child, depth + 1) for child in wsapi_eu.children(host, title, rendered[title]) if child not in seen]
        seen.update(child for child, _ in found)
        queue[position + len(batch):position + len(batch)] = found
        position += len(batch)
    return record


def standard_ebooks_url(url):
    """Standard Ebooks keeps the whole book on one page at <book>/text/single-page."""
    return url.rstrip("/") + "/text/single-page"


def note_missing(work_id, url, status):
    new = not os.path.exists(MISSING)
    with open(MISSING, "a", encoding="utf-8", newline="") as handle:
        writer = csv.writer(handle, lineterminator="\n")
        if new: writer.writerow(["id", "url", "status"])
        writer.writerow([work_id, url, status])


def main():
    os.makedirs(OUT, exist_ok=True)
    done_missing = set()
    if os.path.exists(MISSING):
        done_missing = {row["id"] for row in csv.DictReader(open(MISSING, encoding="utf-8"))}
    works = live_works()
    print(f"{len(works)} live classics", flush=True)
    for work_id, url in works:
        if glob.glob(os.path.join(OUT, work_id + ".*.gz")) or work_id in done_missing: continue
        if not url:
            note_missing(work_id, "", "no source url"); continue
        try:
            if "wikisource.org" in url and "oldid=" in url:
                record = wikisource_source(url)
                if record is None: note_missing(work_id, url, "revision not found"); continue
                with gzip.open(os.path.join(OUT, work_id + ".json.gz"), "wt", encoding="utf-8") as out:
                    json.dump(record, out, ensure_ascii=False)
                print(f"{work_id}: {record['main']['title']} + {len(record['subpages'])} subpages", flush=True)
                continue
            if "standardebooks.org" in url: target, extension = standard_ebooks_url(url), "xhtml"
            elif "gutenberg.org" in url and url.endswith(".txt"): target, extension = url, "txt"
            else: target, extension = url, "html"
            status, body = download(target)
            if body is None: note_missing(work_id, target, status); continue
            with gzip.open(os.path.join(OUT, f"{work_id}.{extension}.gz"), "wb") as out: out.write(body)
            print(f"{work_id}: {target} ({len(body)} bytes)", flush=True)
        except Exception as error:
            note_missing(work_id, url, f"error: {error}")
    print("== done", flush=True)


if __name__ == "__main__":
    main()
