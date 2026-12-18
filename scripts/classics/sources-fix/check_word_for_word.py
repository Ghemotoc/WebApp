"""Check a pack word for word against the sources it was built from (Robert's rule, 30 Nov 2026).

What it is for: before any load, every work's text must be its source's text, with only the
formatting changed. This reads the source independently of the converters (the plain text of the
saved page: Standard Ebooks' book sections, a Wikisource page's text block), lines the words up
with the pack's words and prints every difference.
Who calls it: a person, before pressing Load classics:
    python3 -I check_word_for_word.py <pack.jsonl.gz> <work id>=<saved source> [...]
What a clean result looks like: no word the pack has that the source lacks ("added"), and the
only words the pack lacks ("left out") are the publisher's pages: title pages, printers' imprints,
headings repeated by the chapter titles, Standard Ebooks' own pages. Numbers are ignored (page and
line numbers differ by edition); so are letter case and quote marks.
"""
import difflib
import gzip
import json
import re
import sys
import unicodedata

from bs4 import BeautifulSoup

# Standard Ebooks' own pages, never the author's text.
SE_FURNITURE = ("titlepage", "imprint", "halftitlepage", "copyright-page", "colophon", "endnotes",
                "loi", "toc", "landmarks")


def words(text):
    """Lower-case words, quote marks, numbers, soft hyphens and word joiners left out."""
    text = unicodedata.normalize("NFKC", text).replace("’", "'").replace("‘", "'")
    text = re.sub(r"[⁠­​]", "", text)
    found = []
    for word in re.findall(r"[\w']+", text):
        word = word.strip("'").lower()
        if word and not word.isdigit():
            found.append(word)
    return found


def source_text(path):
    """The plain text of a saved source page."""
    opener = gzip.open if path.endswith(".gz") else open
    html = opener(path, "rt", encoding="utf-8").read()
    soup = BeautifulSoup(html, "html.parser")
    if "standardebooks" in html[:5000] or soup.find(attrs={"epub:type": True}):
        for section in soup.find_all(["section", "article", "nav"]):
            kinds = (section.get("epub:type") or "").split()
            if any(kind in SE_FURNITURE for kind in kinds):
                section.decompose()
        for note in soup.find_all(attrs={"epub:type": re.compile("noteref")}):
            note.decompose()
        return soup.body.get_text(" ")
    # A drop capital ("I" + "T is") is one word split by markup: join it before reading.
    for initial in soup.select(".dropinitial"):
        initial.replace_with(initial.get_text(""))
    soup = BeautifulSoup(str(soup), "html.parser")
    blocks = soup.select(".mw-parser-output") or [soup.select_one("#mw-content-text")]
    best = max(blocks, key=lambda block: len(block.get_text()))
    for junk in best.select(".ws-noexport, .wst-header, #headertemplate, style, sup.reference, "
                            ".mw-references-wrap, .ws-pagenum, .pagenum, .errortiptext"):
        junk.decompose()
    return best.get_text(" ")


def compare(pack_words, source_words):
    """Every difference: (what, pack words, source words) with a few words of context."""
    matcher = difflib.SequenceMatcher(None, pack_words, source_words, autojunk=False)
    blocks = matcher.get_matching_blocks()
    # Only compare the stretch of the source the work covers (a collection holds other works).
    first = blocks[0].b if blocks and blocks[0].size else 0
    last = max((block.b + block.size for block in blocks if block.size), default=len(source_words))
    matcher = difflib.SequenceMatcher(None, pack_words, source_words[first:last], autojunk=False)
    out = []
    for tag, i1, i2, j1, j2 in matcher.get_opcodes():
        if tag != "equal":
            out.append((tag, " ".join(pack_words[i1:i2]), " ".join(source_words[first + j1:first + j2])))
    return out


def main(pack_path, pairs):
    works = {json.loads(line)["id"]: json.loads(line) for line in gzip.open(pack_path, "rt", encoding="utf-8")}
    failed = 0
    for pair in pairs:
        work_id, _, path = pair.partition("=")
        work = works[work_id]
        pack_words = words(" ".join(chapter["body"] for chapter in work["chapters"]))
        differences = compare(pack_words, words(source_text(path)))
        added = [d for d in differences if d[1]]
        print(f"{work_id}: {len(pack_words)} words, {len(added)} with words the source lacks, "
              f"{len(differences) - len(added)} left out")
        for tag, pack_part, source_part in differences[:40]:
            print(f"   {tag}: pack {pack_part[:120]!r} | source {source_part[:120]!r}")
        failed += len(added)
    return failed


if __name__ == "__main__":
    sys.exit(1 if main(sys.argv[1], sys.argv[2:]) else 0)
