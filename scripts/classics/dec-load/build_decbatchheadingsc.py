"""decbatchheadingsc: the two heading books held back from decbatchheadingsb (the coordinator, 1 Jan 2027), each
row of works-decbatchheadings (commit 22518164f) with only text added, from the same catalogue file:
- The Story of King Arthur and his Knights (PG 60184): the Prologue ("In ancient days there lived ..." to "... and so
  beginneth this story."), which stood after the list of illustrations, goes between the Preface and PART I.
- A Record of Buddhistic Kingdoms (PG 2124): Legge's NOTES block goes back under each of the 20 chapters that lost it,
  in the layout of the other 20 ("### NOTES" at the chapter's end). The 20 kept blocks are checked against the same
  build first, word for word.
No word of the row moves or goes: the check compares the row's words with the new row's words less the added ones.
argv: out.jsonl.gz"""
import gzip, json, os, re, subprocess, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import pg_text  # noqa: E402
from live_now import live  # noqa: E402
from build_batchlostlines import whole  # noqa: E402

WORK = os.path.expanduser("~/Ghemotoc/dec-raw")
tok = lambda s: re.findall(r"\w+", re.sub(r"[#*_\\]", " ", s).lower())
ARTHUR, FAXIAN = "en-dec-the-story-of-king-arthur-and-his-knights", "en-dec-a-record-of-buddhistic-kingdoms"


def rows_at(commit):
    repo = os.path.join(HERE, "..", "..", "..")
    raw = subprocess.run(["git", "-C", repo, "show", f"{commit}:content/classics/bulk-2026-11/works-decbatchheadings.jsonl.gz"],
                         capture_output=True, check=True).stdout
    return {json.loads(l)["id"]: json.loads(l) for l in gzip.decompress(raw).decode().splitlines()}


def prologue():
    src = open(os.path.join(WORK, "raw", "pg", "60184.txt"), encoding="utf-8").read().replace("\r", "")
    a = src.index("In ancient days there lived a very noble King")
    z = src.index("and so beginneth this story.") + len("and so beginneth this story.")
    blocks = [b for b in pg_text.clean_blocks(pg_text.paragraphs(src[a:z])) if b]
    return "\n\n".join(pg_text.block_markdown(b) for b in blocks)


def arthur(row):
    ch = [dict(c) for c in row["chapters"]]
    assert ch[0]["title"] == "Preface" and ch[1]["title"].startswith("PART I ")
    text = prologue()
    assert text.startswith("In ancient days") and text.endswith("and so beginneth this story.")
    return ch[:1] + [{"title": "Prologue", "body": text}] + ch[1:], tok(text)


def plain(s):
    import unicodedata
    s = "".join(c for c in unicodedata.normalize("NFKD", s) if not unicodedata.combining(c)).replace("\u02bd", " ")
    return tok(re.sub(r"\\?[\(\[]\d+\\?[\)\]]", " ", s))


def faxian(row):
    built, _ = pg_text.book(WORK, [2124], "en")
    notes, last, xl = {}, None, None
    for t, b in built:
        if t.startswith("CHAPTER XL."): xl = b
        m = re.match(r"CHAPTER ([IVXL]+)\.", t)
        if m: last = m.group(1)
        elif t.strip().upper() == "NOTES" and last:
            # CHAPTER XL's heading is over 80 signs, so the builder takes it for text inside XXXIX's notes:
            # cut there, and the last NOTES block is XL's.
            if "\n\nCHAPTER XL. " in b: b = b.split("\n\nCHAPTER XL. ", 1)[0]; notes[last] = b; last = "XL"; continue
            notes[last] = b; last = None
    ch = [dict(c) for c in row["chapters"]]
    # CHAPTER XL of the old row came from the second catalogue number (64535), joined at the build of 16 Dec: its
    # text goes back to 2124's, like the other 39 chapters. The two differ only in spelling (accents, the Chinese
    # aspirate mark and the note marks), which is checked here.
    assert ch[-1]["title"].startswith("CHAPTER XL.") and xl
    old_xl = ch[-1]["body"]
    assert "\n\n### NOTES\n\n" not in old_xl
    assert plain(old_xl) == plain(xl), "CHAPTER XL differs in more than spelling"
    ch[-1]["body"] = xl
    added = []
    for c in ch:
        num = re.match(r"CHAPTER ([IVXL]+)\.", c["title"]).group(1)
        b = c["body"]
        if "\n\n### NOTES\n\n" in b:
            kept = b.split("\n\n### NOTES\n\n", 1)[1]
            assert tok(kept) == tok(notes[num]), f"kept notes of {num} differ from the build"
            continue
        assert num in notes, num
        c["body"] = b.rstrip() + "\n\n### NOTES\n\n" + notes[num]
        added += tok("NOTES " + notes[num])
    return ch, added


def main():
    rows = rows_at("22518164f")
    L = live([ARTHUR, FAXIAN])
    out = []
    for rid, fix in ((ARTHUR, arthur), (FAXIAN, faxian)):
        old = rows[rid]; new, added = fix(old)
        a = [w for c in old["chapters"] for w in tok(c["title"]) + tok(c["body"])]
        b = [w for c in new for w in tok(c["title"]) + tok(c["body"])]
        from collections import Counter
        if rid == FAXIAN:  # chapter XL swapped for its 2124 text above, checked there: compare the rest
            a = [w for c in old["chapters"][:-1] for w in tok(c["title"]) + tok(c["body"])] + tok(old["chapters"][-1]["title"]) + tok(new[-1]["body"].split("\n\n### NOTES\n\n")[0])
        assert Counter(b) - Counter(a) == Counter(added) + (Counter(["prologue"]) if rid == ARTHUR else Counter()), rid
        assert not (Counter(a) - Counter(b)), rid  # nothing of the row is lost
        for c in new: assert c["title"] == c["title"].strip() and len(c["title"]) <= 200 and c["body"].strip() and len(c["body"]) <= 100000, (rid, c["title"])
        print(rid, len(old["chapters"]), "->", len(new), "chapters;", len(added), "words added")
        out.append(whole(L[rid], new))
    with gzip.open(sys.argv[1], "wt", encoding="utf-8") as fh:
        for r in out: fh.write(json.dumps(r, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
