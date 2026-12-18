"""Download the December list's works from archive.org, the eBible corpus, Gallica, DBNL and the
Biblioteca Virtual Miguel de Cervantes (CLASSICS-BULK-DEC, 16 Dec 2026).

Sources the Wikisource and catalogue fetchers don't cover. archive.org: the item's OCR text
(<name>_djvu.txt), one request at a time. eBible: the corpus file (one verse per line, lined up
with vref.txt). Gallica: the document's plain OCR text (texteBrut). DBNL: the title's plain-text
download. Cervantes: the HTML page. The three libraries are used only for the "Only on Gallica
DBNL Cervantes" rows (Robert's exception, content/classics/README.md).
Usage: python3 -I fetch_other.py <work dir>
Output: <work dir>/raw/other/<id>.txt (or .html), <id>.missing with the reason.
"""
import json
import os
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

USER_AGENT = "GhemotocBot/0.1 (hello@ghemotoc.tech)"


def get(url, wait=2):
    """The bytes at url, or None; one try more after a pause on a server error."""
    for attempt in range(4):
        time.sleep(wait)
        try:
            request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
            with urllib.request.urlopen(request, timeout=300) as response:
                return response.read()
        except urllib.error.HTTPError as error:
            if error.code in (404, 403, 410):
                return None
            time.sleep(20 * (attempt + 1))
        except Exception:
            time.sleep(20 * (attempt + 1))
    return None


def archive_text(item):
    """The OCR text of an archive.org item, and the file it came from."""
    meta = get(f"https://archive.org/metadata/{item}")
    if not meta:
        return None, "item not found"
    files = [f["name"] for f in json.loads(meta).get("files", []) if f["name"].endswith("_djvu.txt")]
    if not files:
        return None, "no OCR text in the item"
    # Several volumes in one item: their texts in file order.
    texts = []
    for name in sorted(files):
        data = get(f"https://archive.org/download/{item}/{urllib.parse.quote(name)}")
        if data:
            texts.append(data.decode("utf-8", errors="replace"))
    return ("\n\n".join(texts), None) if texts else (None, "OCR text would not download")


def fetch(row, source, out_dir):
    base = os.path.join(out_dir, row["id"])
    if any(os.path.exists(base + ending) for ending in (".txt", ".html", ".missing")):
        return
    kind, text, why, ending = source["type"], None, None, ".txt"
    if kind == "ia":
        # Several volumes held as separate items: their texts in order, one volume after another.
        parts = []
        for item in source.get("items") or [source["item"]]:
            part, why = archive_text(item)
            if part is None:
                parts = None
                break
            parts.append(part)
        text = "\n\n".join(parts) if parts else None
    elif kind == "bible":
        data = get(source["url"], wait=1)
        text, why = (data.decode("utf-8"), None) if data else (None, "corpus file not found")
    elif kind == "gallica":
        ark = source["ark"].replace("ark:/", "")
        data = get(f"https://gallica.bnf.fr/ark:/{ark}.texteBrut", wait=3)
        text, ending = (data.decode("utf-8", errors="replace"), ".html") if data else (None, ending)
        why = None if data else "no plain text on Gallica"
    elif kind == "dbnl":
        data = get(f"https://www.dbnl.org/nieuws/text.php?id={source['ti']}", wait=3)
        text, why = (data.decode("utf-8", errors="replace"), None) if data else (None, "no plain text on DBNL")
    elif kind == "cervantes":
        data = get(source["url"], wait=3)
        text, ending = (data.decode("utf-8", errors="replace"), ".html") if data else (None, ending)
        why = None if data else "page not found"
    else:
        return
    if text is None:
        open(base + ".missing", "w").write(why + "\n")
        print(f"{row['id']}: MISSING {why}", flush=True)
    else:
        open(base + ending, "w", encoding="utf-8").write(text)
        print(f"{row['id']}: {len(text):,} characters", flush=True)


def main(work_dir):
    out_dir = os.path.join(work_dir, "raw", "other")
    os.makedirs(out_dir, exist_ok=True)
    resolved = {}
    path = os.path.join(work_dir, "resolved.jsonl")
    if os.path.exists(path):
        for line in open(path, encoding="utf-8"):
            found = json.loads(line)
            resolved[found["id"]] = found["source"]
    for line in open(os.path.join(work_dir, "rows.jsonl"), encoding="utf-8"):
        row = json.loads(line)
        source = resolved.get(row["id"]) or row["source"]
        if source["type"] in ("ia", "bible", "gallica", "dbnl", "cervantes"):
            fetch(row, source, out_dir)


if __name__ == "__main__":
    main(sys.argv[1])
