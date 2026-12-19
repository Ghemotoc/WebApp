"""Page numbers and empty picture signs left in the text (19 Dec 2026): "{36}" or "[Pg 36]" where a page of the printed
book began, "[Ilustración]" where a picture stood. Only a book whose numbers climb one by one is touched: "{2}" is also
how a plain-text file writes CO2, powers and footnote signs. A paragraph cut in two by a page joins up again.
Nothing else changes: the script stops if any other letter does.
Usage: marks.py <bulk folder> <file to write the changed ids to>
"""
import glob
import gzip
import re
import sys

from missing_pages import save
import json

CURLY = re.compile(r"\{\s?(\d{1,4})\s?\}")
PAGE = re.compile(r"\\?\[\s?Pg\.?\s?(\d{1,4})[a-z]?\s?\\?\]")
PICTURE = re.compile(r"\\?\[(?:Ilustración|Ilustracion|Abbildung|Illustratie|Illustration)(?:[:/ ][^\[\]]{0,400}?)?\\?\]")
# A poem in pages of one line or none, so some numbers are skipped; looked at by hand.
SEEN = {"en-dec-the-lyrical-dramas-of-aeschylus-translated-into-english-vers"}
ENDS = re.compile(r"[.?!:;…”’\"'»)\]*_]\s*$")


def climbs(numbers):
    """Do the numbers run on like pages, each one more than the last? Footnote signs skip and repeat."""
    if len(numbers) < 30 or max(numbers) < 34:
        return False
    return sum(b - a == 1 for a, b in zip(numbers, numbers[1:])) >= 0.9 * (len(numbers) - 1)


def strip(body, mark):
    """Take the marks out; join a sentence that the page break split."""
    body = re.sub(r"\s*\n\s*\n\s*(?:" + mark.pattern + r")\s*\n\s*\n\s*(?=[a-zà-ÿ(,;])", lambda m: "\n\n\0", body)
    body = re.sub(r"\s*\n\s*\n\s*(?:" + mark.pattern + r")\s*(?=[a-zà-ÿ,;])", lambda m: "\n\n\0", body)
    pieces = body.split("\n\n\0")
    joined = pieces[0]
    for piece in pieces[1:]:
        last = joined.rsplit("\n\n", 1)[-1]
        joined += (("\n\n" if ENDS.search(last) or last.startswith(("#", "|", "\\[Footnote")) else " ") + piece)
    body = joined
    body = re.sub(r"(?m)^[ \t]*(?:" + mark.pattern + r")[ \t]*$\n?", "", body)                # alone on a line
    body = re.sub(r"(?m)^([ \t]*)(?:" + mark.pattern + r")[ \t]*", r"\1", body)               # opens a line
    body = re.sub(r"([ \t]*)(?:" + mark.pattern + r")([ \t]*)", lambda m: " " if m[1] or m[m.lastindex] else "", body)
    return re.sub(r"\n{3,}", "\n\n", body).strip()


def main():
    folder, report = sys.argv[1:3]
    changed = []
    for path in sorted(glob.glob(f"{folder}/works-*.jsonl.gz")):
        works, touched = [json.loads(line) for line in gzip.open(path, "rt", encoding="utf-8")], False
        for work in works:
            if not work.get("chapters") or not work.get("id"):
                continue
            text = "\n\n".join(c["body"] for c in work["chapters"])
            marks = [m for m in (CURLY, PAGE) if climbs([int(n) for n in m.findall(text)]) or m is CURLY and work["id"] in SEEN]
            pictures = [p[0] for p in PICTURE.finditer(text)]
            if not marks and not pictures:
                continue
            count = 0
            for c in work["chapters"]:
                before = c["body"]
                for mark in marks:
                    count += len(mark.findall(c["body"]))
                    c["body"] = strip(c["body"], mark)
                if pictures:
                    c["body"] = re.sub(r"\n{3,}", "\n\n", PICTURE.sub("", c["body"])).strip()
                bare = before
                for mark in marks + ([PICTURE] if pictures else []):
                    bare = mark.sub("", bare)
                if re.sub(r"\s", "", bare) != re.sub(r"\s", "", c["body"]):
                    sys.exit(f"{work['id']}: more than the marks changed in {c['title']}")
            work["chapters"] = [c for c in work["chapters"] if c["body"]]
            pack = path.split("works-")[-1][:-9]
            changed.append((pack, work["id"]))
            touched = True
            print(pack, work["id"][:70], "marks", count, "pictures", len(pictures), pictures[:1])
        if touched:
            save(path, works)
    open(report, "w").write("".join(f"{p}\t{i}\n" for p, i in changed))
    print(len(changed), "books")


main()
