"""Anna (Ceea ce nu se poate), Duiliu Zamfirescu, 1911: the whole novel from the ELTeC Romanian
collection's TEI file (ROM093, "recorectat și citit", CC BY 4.0), for decfirstlist (the coordinator,
25 Dec 2026: CC BY is allowed; credit the collection, link the licence and the source page;
compare word for word with the downloaded file).

Chapters: the author's foreword (the untitled page before chapter I, "Romanul de față nu e
scris..."), then chapters I to XVI; verse quotes keep their lines; the closing "- SFÂRȘIT -" stays.
The TEI header (the collection's encoding notes) is not the author's and is left out.
Then a word-for-word comparison of the chapters with every word of the file's <text>.

Usage: python3 -I build_anna.py <ROM093.xml> <work dir> <commit sha>
Writes <work dir>/works/decfirstlist/ro-dec-anna.json and prints the comparison.
"""
import json
import os
import re
import sys
import xml.etree.ElementTree as ET

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "eu-download", "tools"))
from mdtools import escape_text, split_long  # noqa: E402

T = "{http://www.tei-c.org/ns/1.0}"


def text_of(el):
    return re.sub(r"\s+", " ", "".join(el.itertext())).strip()


def blocks(div):
    out = []
    for el in div:
        tag = el.tag.replace(T, "")
        if tag == "head":
            continue
        if tag == "p":
            t = text_of(el)
            if t:
                out.append(escape_text(t))
        elif tag == "quote":
            lines = [escape_text(text_of(l)) for l in el.iter(T + "l") if text_of(l)]
            if lines:
                out.append("  \n".join(lines))
            elif text_of(el):
                out.append(escape_text(text_of(el)))
        elif tag == "trailer":
            out.append(escape_text(text_of(el)))
        else:
            raise SystemExit(f"unexpected element {tag}")
    return out


def words(text):
    text = re.sub(r"[\\*_#]", " ", text.lower())
    return re.findall(r"\w+", text)


def main(xml_path, work_dir, sha):
    root = ET.parse(xml_path).getroot()
    text = root.find(T + "text")
    chapters = []
    front = text.find(T + "front")
    for div in front.iter(T + "div"):
        chapters.append(("Cuvânt înainte", blocks(div)))
    body = text.find(T + "body")
    for div in body.findall(T + "div"):
        head = div.find(T + "head")
        title = text_of(head).rstrip(".") if head is not None else "Anna"
        chapters.append((title, blocks(div)))
    trailer = body.find(T + "trailer")
    if trailer is not None:
        chapters[-1][1].append(escape_text(text_of(trailer)))
    out = []
    for title, bl in chapters:
        for t, piece in split_long(title, "\n\n".join(bl), "partea"):
            out.append({"title": t, "body": piece})
    record = {
        "id": "ro-dec-anna", "group": "First list", "pack": "decfirstlist", "language": "ro",
        "title": "Anna", "author": "Duiliu Zamfirescu", "author_died": 1922, "kind": "novel",
        "first_published": 1911, "hidden_in_countries": [],
        "source_title": "Source edition: 1911; text: ELTeC-rom, COST Action CA16204, CC BY 4.0 "
                        "(https://creativecommons.org/licenses/by/4.0/)",
        "source_url": f"https://github.com/COST-ELTeC/ELTeC-rom/blob/{sha}/level1/ROM093.xml",
        "_source": [["eltec", "ROM093", sha]],
        "chapters": out,
    }
    path = os.path.join(work_dir, "works", "decfirstlist", "ro-dec-anna.json")
    json.dump(record, open(path, "w", encoding="utf-8"), ensure_ascii=False)
    # Word for word: the chapters in order against every word of the file's <text>.
    ours = words(" ".join(c["body"] for c in out))
    for head in text.iter(T + "head"):  # chapter numbers are our titles, not body text
        head.text = ""
    theirs = words(" ".join(text.itertext()))
    print(f"{len(out)} chapters, {len(ours)} words; the file's text has {len(theirs)} words; "
          f"same sequence: {ours == theirs}")
    if ours != theirs:
        for i, (a, b) in enumerate(zip(ours, theirs)):
            if a != b:
                print("first difference at word", i, ours[i - 5:i + 5], theirs[i - 5:i + 5])
                break


if __name__ == "__main__":
    main(*sys.argv[1:4])
