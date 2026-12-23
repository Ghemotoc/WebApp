"""Download the subpages a Wikisource work links to but the first download left out (CLASSICS-BULK-DEC, 18 Dec 2026).

What it is for: wsapi_eu.fetch() follows a work's subpages three levels deep. Deep trees (the Sanskrit
Vedas: Veda/kanda/sukta/..., Rodkinson's Talmud: Book/Tract/Chapter) keep going below that, and
complete.py reports "N linked subpages not downloaded". This fetches every linked subpage still
missing, level by level, and puts each one straight after its parent's other children, so the book
keeps the site's reading order. A record is only rewritten when the new pages came back; the old one
is kept beside it as <name>.before-deepen.
Usage: python3 deepen_ws.py <work dir> <raw ws file name> [...]
"""
import json
import os
import shutil
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "eu-download", "tools"))
import wsapi_eu  # noqa: E402

MAX_NEW = 4000


def missing_children(record):
    """Linked subpages of the pages we have that are not downloaded, as (parent, child) in link order."""
    host = record["host"]
    pages = [(record["title"], record.get("html", ""))] + [(s["title"], s.get("html", "")) for s in record.get("subpages", [])]
    have = {title for title, _ in pages}
    out, seen = [], set()
    for title, html in pages:
        html = wsapi_eu.remap(wsapi_eu.remap(html, title, wsapi_eu.OLD_PLACEHOLDER), title, wsapi_eu.PLACEHOLDER)
        for child in wsapi_eu.children(host, title, html):
            if child not in have and child not in seen:
                seen.add(child)
                out.append((title, child))
    return out


def insert_after_family(subpages, parent, page):
    """Put page after the last page whose title starts with parent's (its parent and siblings)."""
    place = len(subpages)
    for index, sub in enumerate(subpages):
        if sub["title"] == parent or sub["title"].startswith(parent + "/"):
            place = index + 1
    subpages.insert(place, page)


def deepen(path):
    record = json.load(open(path, encoding="utf-8"))
    host, added = record["host"], 0
    depth_of = {record["title"]: 0, **{s["title"]: s.get("depth", 1) for s in record.get("subpages", [])}}
    while added < MAX_NEW:
        todo = missing_children(record)
        if not todo:
            break
        got_any = False
        for start in range(0, len(todo), wsapi_eu.BATCH):
            chunk = todo[start:start + wsapi_eu.BATCH]
            got = wsapi_eu.parse_batch(host, [child for _, child in chunk])
            for parent, child in chunk:
                if child in got:
                    depth = depth_of.get(parent, 1) + 1
                    depth_of[child] = depth
                    insert_after_family(record["subpages"], parent,
                                        {"title": child, "revid": record.get("revid"), "html": got[child], "depth": depth})
                    added += 1
                    got_any = True
            time.sleep(1)  # one request a second, as the rest of the downloads
        if not got_any:
            break
    if added:
        shutil.copy(path, path + ".before-deepen")
        record["deepened"] = added
        json.dump(record, open(path, "w", encoding="utf-8"), ensure_ascii=False)
    left = len(missing_children(record))
    print(f"{os.path.basename(path)}: {added} subpages added, {left} still missing", flush=True)


if __name__ == "__main__":
    for name in sys.argv[2:]:
        deepen(os.path.join(sys.argv[1], "raw", "ws", name))
