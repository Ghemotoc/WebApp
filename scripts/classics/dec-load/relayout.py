"""Layout repair in the packed December files (19 Dec 2026): Bibles with raw verse numbers. Reports
every word lost or added for each book, so run it once without --write first.
Usage: relayout.py <bulk folder> [--write]
"""
import gzip
import json
import re
import sys
from collections import Counter

import verses

KJV = ("Genesis,Exodus,Leviticus,Numbers,Deuteronomy,Joshua,Judges,Ruth,1 Samuel,2 Samuel,1 Kings,2 Kings,1 Chronicles,"
       "2 Chronicles,Ezra,Nehemiah,Esther,Job,Psalms,Proverbs,Ecclesiastes,Song of Solomon,Isaiah,Jeremiah,Lamentations,"
       "Ezekiel,Daniel,Hosea,Joel,Amos,Obadiah,Jonah,Micah,Nahum,Habakkuk,Zephaniah,Haggai,Zechariah,Malachi,Matthew,Mark,"
       "Luke,John,Acts,Romans,1 Corinthians,2 Corinthians,Galatians,Ephesians,Philippians,Colossians,1 Thessalonians,"
       "2 Thessalonians,1 Timothy,2 Timothy,Titus,Philemon,Hebrews,James,1 Peter,2 Peter,1 John,2 John,3 John,Jude,Revelation").split(",")


def letters(chapters):
    """Every word without digits, for the before-and-after comparison."""
    return re.findall(r"[^\W\d_]+", "\n".join(c["body"] for c in chapters))


def bible(work):
    """(chapters, notes, edition lines taken out) for a Bible with raw numbers, or None."""
    ident, text = work["id"], "\n".join(c["body"] for c in work["chapters"])
    if len(re.findall(verses.VERSE, text)) < 10:
        return None
    dropped = []
    if ident == "en-dec-the-king-james-version-of-the-bible":
        name = lambda k, p: (KJV[k], p)
    elif ident in ("en-dec-the-bible-king-james-version", "en-dec-the-bible-king-james-version-complete",
                   "en-dec-the-bible-king-james-version-complete-contents", "en-dec-the-king-james-bible"):
        name = lambda k, p: (dropped.extend(p) or KJV[k], [])
    elif ident == "sv-dec-bibeln-gamla-och-nya-testamentet":
        closing = {}  # a book's last line can stand after a blank line, ahead of the next book's name
        def name(k, p):
            contents = re.compile(r"^(Gamla Testamentet|Nya Testamentet|.*\n.*\n.*)$", re.S)
            closing[k - 1] = [b for b in p[:-1] if not contents.search(b)]
            dropped.extend([b for b in p[:-1] if contents.search(b)] + p[-1:])
            return p[-1].split("\n")[-1].strip(), []
    elif "world-english-bible-web" in ident and "Martin Ward" in text:
        titles = re.findall(r"(?m)^Book \d\d (.+?)\s*$", text)
        work = dict(work, chapters=[dict(c, body=re.sub(r"(?m)^Book \d\d .+?\s*\n", "", c["body"] + "\n").rstrip("\n")) for c in work["chapters"]])
        name = lambda k, p: (dropped.extend(p) or titles[k], [])
    elif "weymouth-new-testament" in ident:
        title = re.sub(r"^Book \d\d\s+", "", work["chapters"][0]["title"]).split(" (part")[0]
        name = lambda k, p: (dropped.extend(p) or title, [])
    elif ident.startswith("es-dec-buena-nueva"):
        name = lambda k, p: (dropped.extend(p) or "Capítulo", [])
    else:
        return None
    if ident.startswith("sv-dec-bibeln"):  # two notes that point to a word list the e-text doesn't have
        work = dict(work, chapters=[dict(c, body=re.sub(r"(?m)^\\\[[12]\\\] (?:V\. 9-20 se|7:53-8:11\.)[^\n]*(?:\n(?!\s*\n)[^\n]+)*", lambda m: dropped.append(m[0]) or "", c["body"]).replace("\\[1\\] ", "").replace("\\[2\\] ", "")) for c in work["chapters"]])
    if "world-english-bible-web" in ident:  # the translators' footnotes, set inside the verses in braces
        work = dict(work, chapters=[dict(c, body=re.sub(r"\{[^{}]*\}(\w?)", lambda m: dropped.append(m[0][:len(m[0]) - len(m[1])]) or (" " + m[1] if m[1] else ""), c["body"])) for c in work["chapters"]])
    chapters, books, odd, tail = verses.rebuild(work, name)
    if ident == "sv-dec-bibeln-gamla-och-nya-testamentet":
        for k, blocks in closing.items():
            if blocks:
                last = [c for c in chapters if re.fullmatch(re.escape(books[k]["title"]) + r"( \d+(–\d+)?)?", c["title"])][-1]
                last["body"] += "\n\n" + "\n\n".join(blocks)
                print("   returned to", last["title"], blocks)
    if ident.startswith("es-dec-buena-nueva"):  # it already had a chapter for each Bible chapter
        chapters = []
        for number, lines in books[0]["chapters"]:
            chapters.append({"title": str(number), "body": re.sub(r" ?\\\[\d+\\\](?= ?[^\w\s¿¡«(])|\\\[\d+\\\](?=[ \n])|\\\[\d+\\\]$", "", "  \n".join(lines))})
            chapters[-1]["body"] = re.sub(r"\\\[\d+\\\]", " ", chapters[-1]["body"])
    count = sum(len([line for line in lines if not line.startswith("\n")]) for b in books for _, lines in b["chapters"])
    return chapters, odd, dropped + tail, count


def sources(work):
    """The packed text, with a first verse that had become a chapter title put back."""
    return [{"body": re.sub(r" \(part 1\)$", "", c["title"]) if re.match(r"(0\$|\d{1,2}|\d{3}):\d", c["title"])
             and not re.search(r"\(part (?!1\))", c["title"]) else ""} for c in work["chapters"]] + work["chapters"]


if __name__ == "__main__":
    folder, write = sys.argv[1], "--write" in sys.argv
    for pack in ("decreligiousb", "decreligiousc"):
        path, out, changed = f"{folder}/works-{pack}.jsonl.gz", [], 0
        for line in gzip.open(path, "rt", encoding="utf-8"):
            work = json.loads(line)
            done = bible(work) if work.get("id") and work.get("chapters") else None
            if done:
                chapters, odd, dropped, count = done
                before, after = Counter(letters(sources(work))), Counter(letters(chapters))
                cut = Counter(letters([{"body": d} for d in dropped]))
                headings = set(re.findall(r"[^\W\d_]+", " ".join(KJV) + " Book Buena Nueva de acuerdo a Juan Lucas Marcos Mateo "))
                lost = {w: n for w, n in (before - after - cut).items() if w not in headings}
                new = {w: n for w, n in (after - before).items()}
                raw = sum(len(re.findall(r"\d{3}:\d{3}|\{|\}|0\$", c["body"] + c["title"])) for c in chapters)
                longest = max(len(c["body"]) for c in chapters)
                print(work["id"], f"{count} verses, {len(work['chapters'])} -> {len(chapters)} chapters, longest {longest}",
                      f"LOST {lost}" if lost else "", f"NEW {new}" if new else "", f"RAW {raw}" if raw else "",
                      [o for o in odd if "->" in o] or "", f"cut {sum(cut.values())} words")
                work["chapters"], line, changed = chapters, None, changed + 1
            out.append(line or json.dumps(work, ensure_ascii=False) + "\n")
        print(pack, changed, "books")
        if write:
            with open(path, "wb") as raw_file, gzip.GzipFile(fileobj=raw_file, mode="wb", mtime=0) as packed:
                packed.write("".join(out).encode("utf-8"))
