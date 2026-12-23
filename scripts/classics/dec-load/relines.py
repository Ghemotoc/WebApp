"""Puts a poem's own line breaks back (19 Dec 2026). Two faults in the page reader: the lines of a
preformatted block (<pre>) were run together, and in some poems every line became a paragraph. The breaks come
from the downloaded Wikisource page; only white space changes, and that is checked for every book.
Usage: relines.py <work dir> <bulk folder> [--write]
"""
import glob
import gzip
import html
import json
import os
import re
import sys

from fetch_ws import page_key

# Poems with a paragraph for every line, and how many <br> in a row make a new stanza there.
WHOLE = {"fi-dec-kymmenen-virran-maa": 2, "fi-dec-kun-joulu-on": 2, "fi-dec-on-hanget-korkeat-nietokset": 2,
         "hr-dec-hajdmo-braco-sada": 3, "hr-dec-veseli-se-majko-bozja": 3, "no-dec-glade-jul": 2,
         "pl-dec-w-gore-serca-i-czoa": 2, "pl-dec-witaj-jezu-dzieciatko": 2, "fi-dec-kesapaiva-kangasalla": 2,
         "de-dec-the-night-is-nearly-over": 2, "es-dec-vuelta-a-la-patria": 2, "es-dec-sueno": 2}

NOTES = {"pl-dec-w-gore-serca-i-czoa": ["Polska kolęda kościelna"], "pl-dec-witaj-jezu-dzieciatko": ["Polska pieśń kolędnicza"]}


def letters(text):
    return [(at, c) for at, c in enumerate(text) if c.isalnum()]


def plain(markup):
    return html.unescape(re.sub(r"<[^>]+>", "", markup))


def page_lines(markup, stanza):
    """The page as text: one line per verse line, a blank line between stanzas."""
    markup = re.sub(r"<style.*?</style>|<!--.*?-->", "", markup, flags=re.S).replace("\n", " ")
    markup = re.sub(r"<p>\s*<br[^>]*>", "<p>\v", markup)
    markup = re.sub(r"(?:<br[^>]*>\s*)+", lambda m: "\v" if m[0].count("<br") >= stanza else "\n", markup)
    markup = re.sub(r"</dl>|<dl>|</div>|<div[^>]*>|</h\d>|<hr[^>]*>", "\v", re.sub(r"</dd>\s*</dl>", "</dl>", re.sub(r"(?<!>)\s*<dl>(?=<dd>)", "\n", markup)))
    text = plain(re.sub(r"</dd>|</p>", "\n", markup))
    return re.sub(r"\s*\v\s*", "\n\n", re.sub(r"[ \t]*\n[ \t\n]*", "\n", text)).strip()


def put_back(body, lines, start=0):
    """(body with the breaks of `lines`, position after them), or None when the text isn't there."""
    here, there = letters(body), letters(lines)
    key = "".join(c for _, c in there)
    if len(key) < 20:
        return None
    all_of_it = "".join(c for _, c in here)
    at = all_of_it.find(key, start)
    at = all_of_it.find(key) if at < 0 else at
    if at < 0:
        return None
    edits = []
    for n in range(len(there) - 1):
        gap = lines[there[n][0] + 1:there[n + 1][0]]
        if "\n" not in gap:
            continue
        first, last = here[at + n][0] + 1, here[at + n + 1][0]
        space = body[first:last]
        before = len(re.sub(r"\s", "", gap[:gap.index("\n")]))  # punctuation that ends the line
        runs = [m for m in re.finditer(r"\s+", space)]
        if not runs:
            continue
        best = min(runs, key=lambda m: abs(len(re.sub(r"[\s*\\_]", "", space[:m.start()])) - before))
        if "#" in space or "* * *" in space:
            continue
        new = "\n\n" if re.search(r"\n\s*\n", gap) else "  \n"
        edits.append((first + best.start(), first + best.end(), new))
    for a, b, new in reversed(edits):
        body = body[:a] + new + body[b:]
    return body, at + len(key)


def main():
    work_dir, folder, write = sys.argv[1], sys.argv[2], "--write" in sys.argv
    preformatted = json.load(open(os.path.join(work_dir, "logs", "pre-books.json"), encoding="utf-8"))
    wanted = {**{k: 0 for k, pages in preformatted.items() if any(p[2] > 1 for p in pages)}, **WHOLE}
    built = {os.path.basename(p)[:-5]: p for p in glob.glob(os.path.join(work_dir, "works", "*", "*.json"))}
    for path in sorted(glob.glob(os.path.join(folder, "works-dec*.jsonl.gz"))):
        out, touched = [], 0
        for line in gzip.open(path, "rt", encoding="utf-8"):
            work = json.loads(line)
            ident = work.get("id")
            if ident not in wanted or not work.get("chapters"):
                out.append(line)
                continue
            for note in NOTES.get(ident, []):  # Wikisource's own introduction, not the poem
                assert note in work["chapters"][0]["body"], ident
                head = work["chapters"][0]["body"].index(note)
                work["chapters"][0]["body"] = work["chapters"][0]["body"][work["chapters"][0]["body"].index("\n\n", head) + 2:]
            was, missing, done = [c["body"] for c in work["chapters"]], [], 0
            place = [0] * len(was)
            for source in json.load(open(built[ident], encoding="utf-8")).get("_source") or []:
                page = os.path.join(work_dir, "raw", "ws", page_key(source[1], source[2]) + ".json") if source[0] == "ws" else ""
                if not os.path.exists(page):
                    continue
                markup = json.load(open(page, encoding="utf-8")).get("html") or ""
                if wanted[ident]:
                    blocks = page_lines(markup, wanted[ident]).split("\n\n")
                    joined = "\n\n".join(b for b in blocks if b.strip())
                    blocks = [joined[m:] for m in [0]]
                else:
                    blocks = [re.sub(r"[ \t\xa0]+(?=\n|$)", "", plain(b)).strip("\n")
                              for b in re.findall(r"<pre[^>]*>(.*?)</pre>", markup, re.S) if b.strip().count("\n") > 1]
                for block in blocks:
                    if wanted[ident]:  # the page has notes round the poem: match from the book's first line to its last
                        book, whole = "".join(c for _, c in letters(work["chapters"][0]["body"])), letters(block)
                        key = "".join(c for _, c in whole)
                        head = next((key.find(book[s:s + 25]) - s for s in range(0, 400, 5) if key.find(book[s:s + 25]) >= 0), -1)
                        if head < 0:
                            missing.append("page")
                            continue
                        size = next((n for n in range(len(book), 40, -1) if key[head:head + n] == book[:n]), 0) if head >= 0 else 0
                        if not size:
                            missing.append("page text differs")
                            continue
                        block = block[whole[head][0]:whole[head + size - 1][0] + 1]
                    for number, chapter in enumerate(work["chapters"]):
                        result = put_back(chapter["body"], block, place[number])
                        if result:
                            chapter["body"], place[number] = result
                            done += 1
                            break
                    else:
                        missing.append(plain(block)[:50].replace("\n", " / "))
            same = [re.sub(r"\s", "", a) == re.sub(r"\s", "", c["body"]) for a, c in zip(was, work["chapters"])]
            assert all(same), ident
            changed = sum(a != c["body"] for a, c in zip(was, work["chapters"]))
            print(os.path.basename(path)[6:-9], ident, f"{done} blocks, {changed} chapters changed",
                  f"NOT FOUND {len(missing)}: {missing[:3]}" if missing else "")
            touched += bool(changed)
            out.append(json.dumps(work, ensure_ascii=False) + "\n")
        if touched:
            print("==", os.path.basename(path), touched, "books")
            if write:
                with open(path, "wb") as raw, gzip.GzipFile(fileobj=raw, mode="wb", mtime=0) as packed:
                    packed.write("".join(out).encode("utf-8"))


if __name__ == "__main__":
    main()
