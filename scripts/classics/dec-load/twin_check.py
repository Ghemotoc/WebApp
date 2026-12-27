"""twin_check: refuses a pack row that would make a second page of a book already live (TWINS-1,
23 Dec 2026, after decownpage made 8 twins).

The loader finds a live book by its title, author, language and translator, not by its row id. So a
row whose id, source address or text is already live under another title (or author) makes a new
page. This script compares every full row of the packs named (rows with chapters, not details_only
or labels_only) with every row of the packs already loaded, by row id, by source address with the
language, and by a checksum of the chapter texts.

Usage: python3 twin_check.py <loaded packs...> -- <packs to check...>
Prints one line per risky row and a total per pack; exits 1 if any pack has one.
Who calls it: night-one.sh before every run, and build_own_pages.py / build.py when they write a pack.
"""
import gzip
import hashlib
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
PACKS = os.path.join(HERE, "..", "..", "..", "content", "classics", "bulk-2026-11")


def rows_of(pack):
    with gzip.open(os.path.join(PACKS, f"works-{pack}.jsonl.gz"), "rt", encoding="utf-8") as f:
        return [json.loads(line) for line in f if line.strip()]


def full(row):
    return bool(row.get("id") and row.get("title") and row.get("chapters")) and not (
        row.get("details_only") or row.get("labels_only") or row.get("delete") or row.get("withdraw"))


def checksum(row):
    text = "\n".join((c.get("body") or "").strip() for c in row.get("chapters", []))
    return hashlib.md5(text.encode()).hexdigest() if len(text) > 200 else None


def key(row):
    return (row["title"].strip(), (row.get("author") or "").strip(), row.get("language"))


def loaded_packs():
    """The packs already on the site: the file named by CLASSICS_LOADED_PACKS (one per line, kept by
    the night loader), else every pack not in labels.NOT_LOADED."""
    listed = os.environ.get("CLASSICS_LOADED_PACKS", os.path.expanduser("~/Ghemotoc/dec-raw/logs/loaded-packs.txt"))
    if os.path.exists(listed):
        # The night loader's list also holds step names (TAGSHAC, RECHECK-<pack>) that are no pack file.
        return [line.strip() for line in open(listed, encoding="utf-8")
                if line.strip() and os.path.exists(os.path.join(PACKS, f"works-{line.strip()}.jsonl.gz"))]
    sys.path.insert(0, HERE)
    from labels import NOT_LOADED
    return [name[6:-9] for name in sorted(os.listdir(PACKS))
            if name.startswith("works-") and name.endswith(".jsonl.gz") and name[6:-9] not in NOT_LOADED]


def refuse_twins(new_packs):
    """For a builder, right after it writes new_packs: renames any pack with a twin row to
    works-<pack>.jsonl.gz.TWINS (so it can't be loaded) and stops with exit status 1."""
    loaded = [name for name in loaded_packs() if name not in new_packs]
    if main(loaded + ["--"] + list(new_packs)):
        for name in new_packs:
            path = os.path.join(PACKS, f"works-{name}.jsonl.gz")
            os.replace(path, path + ".TWINS")
        sys.exit("Refused: a row above would make a second page of a live book (TWINS-1). Give it the "
                 "live title or take it out, then build again. The pack was renamed to .TWINS.")


def main(argv):
    split = argv.index("--")
    loaded, checked = argv[:split], argv[split + 1:]
    by_id, by_source, by_text = {}, {}, {}
    for pack in loaded:
        for row in rows_of(pack):
            if not full(row):
                continue
            entry = (pack, key(row))
            by_id.setdefault(row["id"], set()).add(entry)
            if row.get("source_url"):
                by_source.setdefault((row["source_url"], row.get("language")), set()).add(entry)
            if checksum(row):
                by_text.setdefault(checksum(row), set()).add(entry)
    risky = 0
    for pack in checked:
        count = 0
        for row in rows_of(pack):
            if not full(row):
                continue
            seen = {}
            for how, found in (("id", by_id.get(row["id"], ())),
                               ("source", by_source.get((row.get("source_url"), row.get("language")), ())),
                               ("text", by_text.get(checksum(row), ()) if checksum(row) else ())):
                for other_pack, other_key in found:
                    seen.setdefault(other_key, set()).add(f"{how}:{other_pack}")
            # A source shared by several books (a collection page) is only a risk with the same text.
            if seen and key(row) not in seen:
                for other_key, hows in seen.items():
                    if any(h.startswith(("id:", "text:")) for h in hows):
                        count += 1
                        print(f"{pack}\t{row['id']}\t{row['title']}\tlive as\t{other_key[0]}\t({', '.join(sorted(hows))})")
                        break
        print(f"{pack}: {count} row(s) would make a twin")
        risky += count
    return 1 if risky else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
