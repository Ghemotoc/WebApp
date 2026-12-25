"""Poesii, Mihai Eminescu, 1884 (Editura Librăriei Socec & Comp., edited by Titu Maiorescu): the
64 poems in the order of the first edition, for decfirstlist (the coordinator, 25 Dec 2026: build
Maiorescu's 1884 Poesii after the twin check, without Maiorescu's foreword).

Order and pages: ro.wikisource's index of the 1884 volume (Format:Eminescu poesii), one poem page
per entry, redirects followed. Maiorescu's "Prefața la ediția dintâi" is not the author's and is
left out, and so are the illustrations the editors added to some pages. Each poem is one chapter; Călin and Strigoii keep their numbered parts as sub-headings.
Wikitext to text: <poem> lines keep their line breaks, blank lines part the stanzas; ''italic''
stays italic; links show their label; templates, categories, audio links and source notes go.
Then a word-for-word comparison of every chapter with the poem blocks of the page as the site
renders it (the parsed HTML), so nothing is lost or added in the conversion.

Usage: python3 -I build_poesii.py <eminescu dir> <work dir>
  <eminescu dir> holds navbox.json, pages/*.json and alt/*.json (fetched by fetch_ws_list.py).
Writes <work dir>/works/decfirstlist/ro-dec-poesii-1884.json.
"""
import glob
import html
import json
import os
import re
import sys
import unicodedata

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "eu-download", "tools"))
from mdtools import escape_text  # noqa: E402


def clean_inline(text):
    text = re.sub(r"(?i)</?i>", "''", text)
    text = re.sub(r"\[\[(?:[^\]|]*\|)?([^\]]*)\]\]", r"\1", text)
    text = re.sub(r"\[https?://\S+ ([^\]]*)\]", r"\1", text)
    text = html.unescape(text.replace("&nbsp;", " "))
    text = re.sub(r"(?i)<br\s*/?>", "", text)
    return text


def italics(line):
    parts = line.split("''")
    out = []
    for i, part in enumerate(parts):
        part = escape_text(part) if part.strip() else part
        out.append(f"*{part.strip()}*" if i % 2 and part.strip() else part)
    return "".join(out)


def poem_block(block):
    stanzas, current = [], []
    for raw in block.strip("\n").split("\n"):
        line = clean_inline(raw).lstrip(":").strip()
        line = re.sub(r"\s+", " ", line)
        if not line:
            if current:
                stanzas.append(current)
                current = []
            continue
        current.append(italics(line))
    if current:
        stanzas.append(current)
    return "\n\n".join("  \n".join(s) for s in stanzas)


def page_text(wikitext):
    # Illustrations the editors added (with their captions) are not part of the poem.
    body = re.sub(r"(?m)^\[\[(?:File|Fișier|Imagine):.*\]\]\s*$", "", wikitext)
    start = body.find("{{titlu")
    if start >= 0:
        depth, i = 0, start
        while i < len(body):
            if body.startswith("{{", i):
                depth += 1; i += 2; continue
            if body.startswith("}}", i):
                depth -= 1; i += 2
                if depth == 0:
                    break
                continue
            i += 1
        body = body[i:]
    pieces = []
    for m in re.finditer(r"(?s)(^=+\s*(.*?)\s*=+\s*$)|<poem>(.*?)</poem>", body, re.M):
        if m.group(1):
            pieces.append("### " + escape_text(clean_inline(m.group(2)).strip()))
        else:
            pieces.append(poem_block(m.group(3)))
    return "\n\n".join(p for p in pieces if p.strip())


def words(text):
    text = unicodedata.normalize("NFC", text.lower())
    text = re.sub(r"[\\*_#]", " ", text)
    return re.findall(r"\w+", text)


def html_words(rendered):
    rendered = re.sub(r'(?s)<div[^>]*class="thumb[^"]*".*?</div>\s*</div>\s*</div>', " ", rendered)
    rendered = re.sub(r'(?s)<figure.*?</figure>', " ", rendered)
    rendered = re.sub(r'<h2 id="mw-toc-heading">.*?</h2>', " ", rendered)
    blocks = re.findall(r'(?s)<div class="poem">(.*?)</div>|<h\d[^>]*>(.*?)</h\d>', rendered)
    text = " ".join(a or b for a, b in blocks)
    text = re.sub(r'(?s)<span class="mw-editsection.*?</span></span>', " ", text)
    text = re.sub(r"<[^>]+>", " ", text)
    return words(html.unescape(text))


def main(src, work_dir):
    nav = json.load(open(os.path.join(src, "navbox.json"), encoding="utf-8"))["wikitext"]
    entries = [t.replace("_", " ").strip() for t, _ in re.findall(r"\[\[([^\]|]+)(?:\|([^\]]+))?\]\]", nav)
               if t != "Mihai Eminescu"]
    fetched = {}
    for path in glob.glob(os.path.join(src, "pages", "*.json")) + glob.glob(os.path.join(src, "alt", "*.json")):
        page = json.load(open(path, encoding="utf-8"))
        for name in (page["title"], page.get("asked", "")):
            if name:
                fetched.setdefault(name.replace("_", " "), page)
    redirects = {"Când iarăși glasul": "Când însuși glasul", "De-oi adormi": "De-oi adormi..."}
    chapters, sources, bad = [], [], []
    for entry in entries:
        page = fetched.get(entry) or fetched.get(redirects.get(entry, ""))
        if page is None:
            raise SystemExit(f"no page fetched for {entry}")
        title = re.search(r"\|\s*titlu\s*=([^\n]*)", page["wikitext"])
        title = clean_inline(title.group(1)).strip() if title else entry
        if entry.startswith("Satira "):  # the 1884 volume calls the four epistles satires
            title = entry
        title = re.sub(r"(\S)\((variantă)\)$", r"\1 (\2)", title)
        body = page_text(page["wikitext"])
        ours, theirs = words(body), html_words(page["text"])
        if ours != theirs:
            bad.append((entry, len(ours), len(theirs)))
        chapters.append({"title": title, "body": body})
        sources.append([page["title"], page["revid"]])
    record = {
        "id": "ro-dec-poesii-1884", "group": "First list", "pack": "decfirstlist", "language": "ro",
        "title": "Poesii", "author": "Mihai Eminescu", "author_died": 1889, "kind": "poem",
        "first_published": 1884, "hidden_in_countries": [],
        "source_title": "Source edition: 1884",
        "source_url": "https://ro.wikisource.org/wiki/Format:Eminescu_poesii",
        "_source": [["ws", "ro", t, r] for t, r in sources],
        "chapters": chapters,
    }
    path = os.path.join(work_dir, "works", "decfirstlist", "ro-dec-poesii-1884.json")
    json.dump(record, open(path, "w", encoding="utf-8"), ensure_ascii=False)
    total = sum(len(words(c["body"])) for c in chapters)
    print(f"{len(chapters)} poems, {total} words; pages whose words differ from the rendered page: {len(bad)}")
    for row in bad:
        print("  ", row)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
