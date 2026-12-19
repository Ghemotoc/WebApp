"""Download the December list's Wikisource pages with the existing downloader (CLASSICS-BULK-DEC).

Reuses scripts/classics/eu-download/tools/wsapi_eu.py (the API downloader with back-off on 429,
subpages three levels deep, scan indexes). Each page is saved once under a name made from its
host and title, so a carol that is both its own work and a piece of a carol volume is fetched once.
Jobs: every "ws" row of rows.jsonl, every piece of the anthology lists
(anthology-members-ro.csv, anthology-members-regions.csv, carol-members.csv) and every row
resolved by resolve.py. Finished pages are skipped, so stopping and starting again is safe.
Usage: python3 fetch_ws.py <work dir> <list dir> <shard> <shards> [<group> ...]
    shard/shards split the jobs by host so a few downloads can run side by side, one per host set.
Output: <work dir>/raw/ws/<key>.json (wsapi_eu's record), logs on stdout.
"""
import csv
import hashlib
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "..", "eu-download", "tools"))
from order import groups_in_order  # noqa: E402

PREFIXES = ("Autor:", "Author:")


def page_key(host, page):
    """The file name a page is saved under: a hash of its host and title."""
    return hashlib.sha1(f"{host}|{page}".encode()).hexdigest()[:20]


def address(url):
    """(host, page title) of a Wikisource address, or None."""
    import urllib.parse
    parsed = urllib.parse.urlparse(url.strip())
    if not parsed.netloc.endswith("wikisource.org") or "/wiki/" not in parsed.path:
        return None
    return parsed.netloc, urllib.parse.unquote(parsed.path.split("/wiki/", 1)[1]).replace("_", " ")


def jobs(work_dir, list_dir):
    """Every (group, host, page, author) to download, in group order, without repeats."""
    rows = [json.loads(line) for line in open(os.path.join(work_dir, "rows.jsonl"), encoding="utf-8")]
    resolved = {}
    resolved_path = os.path.join(work_dir, "resolved.jsonl")
    if os.path.exists(resolved_path):
        for line in open(resolved_path, encoding="utf-8"):
            found = json.loads(line)
            resolved[found["id"]] = found
    found = []
    for row in rows:
        source = resolved.get(row["id"], {}).get("source") or row["source"]
        if source["type"] == "ws":
            for page in source.get("pages") or [source["page"]]:
                found.append((row["group"], source["host"], page, row["author"]))
    for row in csv.DictReader(open(os.path.join(list_dir, "anthology-members-ro.csv"), encoding="utf-8")):
        where = address(row["source"])
        if where:
            found.append(("Romanian anthologies", *where, row["piece_author"]))
    for row in csv.DictReader(open(os.path.join(list_dir, "anthology-members-regions.csv"), encoding="utf-8")):
        where = address(row["source"])
        if where:
            found.append((row["group"], *where, row["author"]))
    for row in csv.DictReader(open(os.path.join(list_dir, "anthology-members-spain.csv"), encoding="utf-8")):
        where = address(row["source"])
        if where:
            found.append(("Spain", *where, row["author"]))
    for row in csv.DictReader(open(os.path.join(list_dir, "carol-members.csv"), encoding="utf-8")):
        where = address(row["source"])
        if where:
            found.append(("Christmas carols", *where, row["author"]))
    order = {group: number for number, group in enumerate(groups_in_order())}
    seen, out = set(), []
    for group, host, page, author in sorted(found, key=lambda job: order.get(job[0], 99)):
        if (host, page) not in seen:
            seen.add((host, page))
            out.append((group, host, page, author))
    return out


def quick_batch(host, batch, out_dir):
    """Fetch up to 50 single pages with two kinds of call: one query for their final titles and
    revision ids, then wsapi_eu.parse_batch for their HTML, ten at a time. Most pieces (a poem, a
    carol, a hymn) are one page, so this is about ten times faster than one parse per page.
    A page with subpages, or one that is an editions or disambiguation page, is left for
    wsapi_eu.fetch. Returns: the (page, author) pairs still to fetch the slow way.
    """
    import wsapi_eu
    from wsfetch_eu import DISAMBIGUATION
    titles = [page for page, _ in batch]
    data = wsapi_eu.api(host, {"action": "query", "titles": "|".join(titles), "redirects": "1",
                               "prop": "revisions", "rvprop": "ids"})
    query = data.get("query", {})
    final = {title: title for title in titles}
    for step in ("normalized", "redirects"):
        for change in query.get(step, []):
            for title, now in final.items():
                if now == change["from"]:
                    final[title] = change["to"]
    pages = {page["title"]: page for page in query.get("pages", [])}
    left, present = [], []
    for page, author in batch:
        info = pages.get(final[page])
        if not info or info.get("missing") or info.get("invalid"):
            json.dump({"title": page, "missing": True}, open(os.path.join(out_dir, page_key(host, page) + ".json"), "w"))
            print(f"{page_key(host, page)} {host} {page}: MISSING", flush=True)
            continue
        present.append((page, author, final[page], info["revisions"][0]["revid"]))
    for start in range(0, len(present), 10):
        chunk = present[start:start + 10]
        try:
            got = wsapi_eu.parse_batch(host, [title for _, _, title, _ in chunk])
        except RuntimeError:
            got = {}  # the ten together were too much to render: each goes the slow way
        for page, author, title, revid in chunk:
            html = got.get(title)
            # Relative links ([[/Part]]) in a batch resolve against the placeholder title and come
            # out as red links to "Text_batch/Part": such a page has subpages, so fetch it whole.
            if html is None or DISAMBIGUATION.search(html) or wsapi_eu.children(host, title, html) \
                    or wsapi_eu.PLACEHOLDER.replace(" ", "_") + "/" in html:
                left.append((page, author))
                continue
            record = {"host": host, "title": title, "revid": revid, "html": html, "subpages": [], "capped": False}
            json.dump(record, open(os.path.join(out_dir, page_key(host, page) + ".json"), "w"), ensure_ascii=False)
            print(f"{page_key(host, page)} {host} {title} rev {revid}", flush=True)
    return left


def main(work_dir, list_dir, shard, shards, groups):
    import wsapi_eu
    out_dir = os.path.join(work_dir, "raw", "ws")
    os.makedirs(out_dir, exist_ok=True)
    todo = []
    for group, host, page, author in jobs(work_dir, list_dir):
        if groups and group not in groups:
            continue
        if int(hashlib.sha1(page_key(host, page).encode()).hexdigest(), 16) % shards != shard:
            continue
        if os.path.exists(os.path.join(out_dir, page_key(host, page) + ".json")):
            continue
        todo.append((host, page, author, group))
    print(f"shard {shard}: {len(todo)} pages to fetch", flush=True)
    # Step 1: single pages in batches of 50 per host, keeping the group order between batches.
    slow, pending, current_group = [], {}, None
    for host, page, author, group in todo:
        # Finish one group's pages before the next group's, so its packs can be built early.
        if group != current_group:
            for waiting_host, batch in pending.items():
                try:
                    slow += [(waiting_host, p, a) for p, a in quick_batch(waiting_host, batch, out_dir)]
                except Exception as error:
                    print(f"batch on {waiting_host}: ERROR {error}", flush=True)
            pending, current_group = {}, group
        if wsapi_eu.AUTHOR_PAGE.match(page) or wsapi_eu.SCAN_INDEX.match(page) or "|" in page:
            slow.append((host, page, author))
            continue
        pending.setdefault(host, []).append((page, author))
        if len(pending[host]) == 50:
            try:
                slow += [(host, p, a) for p, a in quick_batch(host, pending.pop(host), out_dir)]
            except Exception as error:
                print(f"batch on {host}: ERROR {error}", flush=True)
    for host, batch in pending.items():
        try:
            slow += [(host, p, a) for p, a in quick_batch(host, batch, out_dir)]
        except Exception as error:
            print(f"batch on {host}: ERROR {error}", flush=True)
    # Step 2: pages with subpages, editions pages and scan indexes, the full way.
    for host, page, author in slow:
        key = page_key(host, page)
        if os.path.exists(os.path.join(out_dir, key + ".json")):
            continue
        try:
            if wsapi_eu.AUTHOR_PAGE.match(page):
                json.dump({"title": page, "missing": True, "reason": "an author's page, not a work"},
                          open(os.path.join(out_dir, key + ".json"), "w"))
            elif wsapi_eu.SCAN_INDEX.match(page):
                wsapi_eu.fetch_index(key, host, page, out_dir, author)
            else:
                wsapi_eu.fetch(key, host, page, out_dir, author)
        except Exception as error:  # one broken page must not stop the run; build.py retries later
            print(f"{key} {host} {page}: ERROR {error}", flush=True)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), sys.argv[5:])
