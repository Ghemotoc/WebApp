"""decproselines: a print line end inside a prose paragraph (two spaces and a new line) becomes one space.
A patch (load-classic.sql Step 1b3, "no_revision": "line_ends"): no text in the pack, the words stay identical.
A paragraph is joined only when it reads as prose wrapped at a fixed width:
- every line but the last ends with the two spaces, and none of them is shorter than 40 or longer than 100 signs;
- no line holds a run of three spaces inside it (verse line numbers), starts with a list, heading, quote or
  picture mark, or starts with a space;
- at least half the line ends fall inside a sentence (no closing punctuation before them);
- in a script with capitals, at least a quarter of the lines after a line end start with a small letter
  (verse starts every line with a capital; the first letter is read past *, \\[, quotes and brackets).
Kept: a line end the rule in line_ends.py refuses (after a hyphen, dash or soft hyphen, before a list, heading,
quote, picture, table or divider: counted, never joined), poems, songs and plays (kind or category), books with
fixed settings, and languages written without spaces between words.
Usage: python3 build_decproselines.py <live rows .jsonl.gz> <out pack .jsonl.gz> <counts .tsv>"""
import gzip, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from patch_rows import as_stored, md5  # noqa: E402
from line_ends import may_join  # noqa: E402

# Books with fixed settings take no text change here (build-load-sql.py refuses them).
KEEP = {l.split()[0] for l in open(os.path.join(HERE, "..", "keep-hidden-ids.txt"), encoding="utf-8") if l.strip() and not l.startswith("#")}
NO_SPACES = {"zh", "ja", "th", "lo", "km", "my"}
VERSE = {"poem", "poetry", "song", "songs", "play", "drama", "hymn", "verse"}
MARK = re.compile(r"^([-*+][ \t]|[0-9]+[.)][ \t]|#|>|!\[)")
INSIDE_RUN = re.compile(r"\S {3,}\S|\S {3,}\d+\s*$")
CLOSES = re.compile(r"[.!?:;»«\"”’)\]…]$")
DASHES = "-‐‑‒–—―\u00ad"


def prose_paragraph(lines):
    """True when the paragraph's lines read as prose wrapped at a fixed width."""
    if len(lines) < 2:
        return False
    inner = lines[:-1]
    if not all(l.endswith("  ") and not l.endswith("   ") for l in inner):
        return False
    if not all(40 <= len(l.rstrip()) <= 100 for l in inner):
        return False
    if any(INSIDE_RUN.search(l) or MARK.match(l) or l[:1] in (" ", "\t") for l in lines):
        return False
    inside = sum(1 for l in inner if not CLOSES.search(l.rstrip()))
    if inside * 2 < len(inner):
        return False
    firsts = [ch for ch in (first_letter(l) for l in lines[1:]) if ch]
    return not firsts or sum(ch.islower() for ch in firsts) * 4 >= len(firsts)


def first_letter(line):
    """The line's first letter that has a capital form, or "" when its first letter has none (or it has no letter)."""
    for ch in line:
        if ch.isalpha():
            return ch if ch.lower() != ch.upper() else ""
        if ch.isdigit():
            return ""
    return ""


def join(body, count):
    """The new text and its changes [position, "  \\n", " "], counted in characters of the old text."""
    out, changes, at = [], [], 0
    for k, par in enumerate(body.split("\n\n")):
        if k:
            out.append("\n\n"); at += 2
        lines = par.split("\n")
        if not prose_paragraph(lines):
            out.append(par); at += len(par); continue
        count["paragraphs"] += 1
        for j, line in enumerate(lines):
            if j == len(lines) - 1:
                out.append(line); at += len(line); break
            text = line[:-2]
            if text[-1:] in DASHES or not may_join(text[-1:], "\n".join(lines[j + 1:])):
                count["kept"] += 1
                out.append(line + "\n"); at += len(line) + 1; continue
            out.append(text + " "); changes.append([at + len(text), "  \n", " "]); at += len(line) + 1
    new = "".join(out)
    assert len(body) - len(new) == 2 * len(changes)
    assert body.split() == new.split()
    return new, changes


def main():
    rows_file, out_file, counts_file = sys.argv[1:4]
    pack, table = [], []
    total = {"books": 0, "chapters": 0, "joined": 0, "paragraphs": 0, "kept": 0, "skipped_books": 0}
    for line in gzip.open(rows_file, "rt", encoding="utf-8"):
        r = json.loads(line)
        lang = (r.get("language") or "").split("-")[0].lower()
        kind = {(r.get("kind") or "").lower(), (r.get("category") or "").lower()}
        if r["id"] in KEEP:
            total["skipped_books"] += 1; table.append([r["id"], "fixed settings", lang, "", 0, 0, 0]); continue
        if lang in NO_SPACES or kind & VERSE:
            total["skipped_books"] += 1; table.append([r["id"], "skipped", lang, "/".join(sorted(kind - {""})), 0, 0, 0]); continue
        count = {"paragraphs": 0, "kept": 0}
        entries = []
        for position, c in enumerate(r["chapters"], 1):
            old = as_stored(c.get("body") or "", r.get("language"))
            new, changes = join(old, count)
            if changes:
                entries.append({"position": position, "before_md5": md5(old), "after_md5": md5(new), "changes": changes})
        if not entries:
            table.append([r["id"], "nothing", lang, "", 0, 0, count["kept"]]); continue
        finding = {key: r[key] for key in ("id", "title", "author", "language", "source_url", "translator_name") if r.get(key)}
        # At most 5,000 changes in one row, by whole chapters, so each part stays small.
        batch, n = [], 0
        for e in entries:
            if batch and n + len(e["changes"]) > 5000:
                pack.append(dict(finding, no_revision="line_ends", patch=batch, chapters=[])); batch, n = [], 0
            batch.append(e); n += len(e["changes"])
        pack.append(dict(finding, no_revision="line_ends", patch=batch, chapters=[]))
        joined = sum(len(e["changes"]) for e in entries)
        total["books"] += 1; total["chapters"] += len(entries); total["joined"] += joined
        total["paragraphs"] += count["paragraphs"]; total["kept"] += count["kept"]
        table.append([r["id"], "joined", lang, "", len(entries), joined, count["kept"]])
    with gzip.open(out_file, "wt", encoding="utf-8") as f:
        for row in pack:
            f.write(json.dumps(row, ensure_ascii=False) + "\n")
    with open(counts_file, "w", encoding="utf-8") as f:
        f.write("book\tresult\tlanguage\tkind\tchapters\tline ends joined\tline ends kept\n")
        for t in table:
            f.write("\t".join(map(str, t)) + "\n")
    print(json.dumps(total), len(pack), "rows")


if __name__ == "__main__":
    main()
