"""Re-render Wikisource pages that came back cut short (CLASSICS-BULK-DEC, 16 Dec 2026).

What it is for: a page that transcludes a whole scanned volume, or carries thousands of small
templates (Japanese ruby, Bengali verse), passes MediaWiki's "post-expand include size" limit when
rendered in one call. The HTML then holds only a warning comment, and the builder drops the work.
Each such page is rendered again in pieces, each under the limit:
  1. the page's <pages index=... from=... to=...> tags, one scan page at a time (ten per call);
  2. otherwise its wikitext, in chunks of about 20,000 characters cut at blank lines.
The repaired record keeps the same file name, with "repaired" set to how it was done.
Usage: python3 -I repair_ws.py <work dir>
"""
import glob
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "eu-download", "tools"))
import wsapi_eu  # noqa: E402

WARNING = "post-expand include size too large"
PAGES_TAG = re.compile(r"<pages\s+([^>]*?)/?>", re.I)
CHUNK = 20000
_PAGE_NS = {}


def page_namespace(host):
    """The local name of the ProofreadPage "Page" namespace (fr "Page", es "Página", ja "Page")."""
    if host not in _PAGE_NS:
        data = wsapi_eu.api(host, {"action": "query", "meta": "siteinfo", "siprop": "namespaces"})
        names = [ns["name"] for ns in data["query"]["namespaces"].values() if ns.get("canonical") == "Page"]
        _PAGE_NS[host] = names[0] if names else "Page"
    return _PAGE_NS[host]


def wikitext(host, title):
    data = wsapi_eu.api(host, {"action": "query", "prop": "revisions", "titles": title, "redirects": "1",
                               "rvprop": "content", "rvslots": "main"})
    pages = data.get("query", {}).get("pages") or [{}]
    revisions = pages[0].get("revisions") or [{}]
    return revisions[0].get("slots", {}).get("main", {}).get("content", "")


def attribute(text, name):
    found = re.search(r"\b" + name + r"""\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s/>]+))""", text)
    return next((g for g in found.groups() if g is not None), "").strip() if found else None


def by_scans(host, source):
    """HTML of every scan page the <pages> tags name, in order; None when there are none."""
    titles = []
    for tag in PAGES_TAG.finditer(source):
        index = attribute(tag.group(1), "index")
        start, end = attribute(tag.group(1), "from"), attribute(tag.group(1), "to")
        if not index or not (start or "").isdigit() or not (end or "").isdigit():
            continue
        titles += [f"{page_namespace(host)}:{index}/{number}" for number in range(int(start), int(end) + 1)]
    if not titles:
        return None
    parts = []
    for begin in range(0, len(titles), wsapi_eu.BATCH):
        batch = titles[begin:begin + wsapi_eu.BATCH]
        got = wsapi_eu.parse_batch(host, batch, placeholder=wsapi_eu.PLACEHOLDER)
        parts += [got[title] for title in batch if title in got]
    return one_block(parts) if parts else None


def one_block(parts):
    """The pieces' html as one well-formed mw-parser-output block. Joining raw pieces left blocks that
    the parser closed early, so build and check read a sliver (Juliette vol. 4: 1,700 of 70,000
    words, 17 Dec 2026). lxml balances the tags; every inner wrapper is unwrapped."""
    from bs4 import BeautifulSoup
    soup = BeautifulSoup("".join(parts), "lxml")
    for block in soup.body.select("div.mw-parser-output"):
        block.unwrap()
    return '<div class="mw-parser-output">' + soup.body.decode_contents() + "</div>"


def by_chunks(host, title, source):
    """HTML of the wikitext rendered in pieces cut at blank lines."""
    pieces, current = [], ""
    for block in re.split(r"(\n\s*\n)", source):
        if len(current) + len(block) > CHUNK and current.strip():
            pieces.append(current)
            current = ""
        current += block
    if current.strip():
        pieces.append(current)
    parts = []
    for piece in pieces:
        data = wsapi_eu.api(host, {"action": "parse", "title": title, "text": piece, "contentmodel": "wikitext",
                                   "prop": "text", "disablelimitreport": "1"})
        parts.append(data.get("parse", {}).get("text", ""))
    return one_block(parts)


def repair(host, title):
    source = wikitext(host, title)
    if not source:
        return None, None
    html = by_scans(host, source)
    if html and WARNING not in html:
        return html, "scans"
    html = by_chunks(host, title, source)
    return (html, "chunks") if WARNING not in html else (None, None)


def main(work_dir):
    fixed = failed = 0
    for path in sorted(glob.glob(os.path.join(work_dir, "raw", "ws", "*.json"))):
        try:
            text = open(path, encoding="utf-8").read()
        except FileNotFoundError:
            continue  # moved by the refetch while this ran
        if WARNING not in text:
            continue
        record = json.loads(text)
        changed = False
        for part in [record] + record.get("subpages", []):
            if WARNING in (part.get("html") or ""):
                html, how = repair(record["host"], part["title"])
                if html:
                    part["html"], part["repaired"] = html, how
                    changed = True
                    print(f"{os.path.basename(path)} {record['host']} {part['title']}: {how}, {len(html):,} characters", flush=True)
                else:
                    failed += 1
                    print(f"{os.path.basename(path)} {record['host']} {part['title']}: could not repair", flush=True)
        if changed:
            json.dump(record, open(path, "w", encoding="utf-8"), ensure_ascii=False)
            fixed += 1
    print(f"{fixed} records repaired, {failed} pages could not be")


if __name__ == "__main__":
    main(sys.argv[1])
