"""Turn a chapter joined by a "line_ends" patch (decproselines) back into its old text, and prove it by the md5.
The patch keeps, for each chapter, the md5 before and after and every place joined (counted in the old text),
so the old text can always be made again from the new one: each joined space becomes two spaces and a new line.
Usage:
  python3 undo_line_ends.py <pack .jsonl.gz> <book id> <position> <new text file>   writes the old text to stdout
  python3 undo_line_ends.py --check <pack .jsonl.gz> <rows before .jsonl.gz>        joins and undoes every chapter
Exit 1 when an md5 doesn't match."""
import gzip, json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from patch_rows import as_stored, md5  # noqa: E402


def undo(new, entry):
    """The old text of one chapter, from its new text and its patch entry."""
    if md5(new) != entry["after_md5"]:
        raise ValueError(f"chapter {entry['position']}: the text is not the one the patch made")
    out, at = [], 0
    for shift, (position, old, joined) in enumerate(sorted(entry["changes"])):
        here = position - shift * (len(old) - len(joined))   # earlier joins made the text shorter
        assert new[here:here + len(joined)] == joined, (entry["position"], position)
        out.append(new[at:here]); out.append(old); at = here + len(joined)
    out.append(new[at:])
    text = "".join(out)
    if md5(text) != entry["before_md5"]:
        raise ValueError(f"chapter {entry['position']}: the old md5 did not come back")
    return text


def entries(pack, book):
    for line in gzip.open(pack, "rt", encoding="utf-8"):
        row = json.loads(line)
        if row["id"] == book:
            yield from row["patch"]


def check(pack, rows):
    by_book = {}
    for line in gzip.open(pack, "rt", encoding="utf-8"):
        row = json.loads(line)
        by_book.setdefault(row["id"], []).extend(row["patch"])
    done = 0
    for line in gzip.open(rows, "rt", encoding="utf-8"):
        r = json.loads(line)
        for e in by_book.get(r["id"], []):
            old = as_stored(r["chapters"][e["position"] - 1].get("body") or "", r.get("language"))
            assert md5(old) == e["before_md5"], (r["id"], e["position"])
            new = old
            for position, o, n in sorted(e["changes"], reverse=True):
                assert new[position:position + len(o)] == o
                new = new[:position] + n + new[position + len(o):]
            assert md5(new) == e["after_md5"], (r["id"], e["position"])
            assert undo(new, e) == old
            done += 1
    print(done, "chapters joined and turned back, every md5 the same")


if __name__ == "__main__":
    try:
        if sys.argv[1] == "--check":
            check(sys.argv[2], sys.argv[3])
        else:
            pack, book, position, text_file = sys.argv[1:5]
            entry = next(e for e in entries(pack, book) if e["position"] == int(position))
            sys.stdout.write(undo(open(text_file, encoding="utf-8").read(), entry))
    except (ValueError, AssertionError, StopIteration) as problem:
        sys.exit(f"undo_line_ends: {problem!r}")
