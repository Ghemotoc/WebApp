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
import difflib
import hashlib
import re
import unicodedata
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


def norm_title(title):
    """The title as a work's name: no bracket (an author's name, "in 3 parts"), old Russian letters as
    today's, Latin and own script compared as they are (coordinator, 27 Dec 2026 02:31 UTC)."""
    t = unicodedata.normalize("NFKC", title or "").lower()
    t = re.sub(r"\([^)]*\)|\[[^]]*\]", " ", t)
    t = t.replace("ѣ", "е").replace("і", "и").replace("ѳ", "ф").replace("ѵ", "и")
    t = re.sub(r"ъ\b", "", t)
    return re.sub(r"[\W_]+", " ", t).strip()


# Two different works the title test takes for one (a book and its sequel). Only pairs the coordinator
# approved by name go in, each with the reason; the pair is let through the title test only, never a
# shared id, source or text.
DIFFERENT_WORKS = {
    frozenset(("en-dec-english-fairy-tales", "en-dec-more-english-fairy-tales")):
        "first book of 1890 and its sequel of 1894, different tales (coordinator, 31 Dec 2026 19:50 UTC; no tale shared)",
}


def size(row):
    if "_size" in row:
        return row["_size"]
    return sum(len(c.get("body") or "") for c in row.get("chapters", []))


def same_work(a, b):
    """Same language, one title inside the other (or nearly the same letters for a Chinese or
    Japanese title), and texts within a quarter of each other's size: the same work under another
    author spelling (吳承恩 / Wu Cheng'en) or another title form (Чѣмъ люди живы)."""
    ta, tb = norm_title(a["title"]), norm_title(b["title"])
    fam = lambda l: "zh" if (l or "").split("-")[0] in ("zh", "lzh") else (l or "").split("-")[0]
    if not ta or not tb or fam(a.get("language")) != fam(b.get("language")):
        return False
    if re.search(r"[\u3040-\u9fff]", ta + tb):
        A, B = set(ta.replace(" ", "")), set(tb.replace(" ", ""))
        close = len(A & B) / max(len(A | B), 1) >= 0.75 and min(len(A), len(B)) >= 2
    else:
        # the shorter title at least half the longer: "Harap-Alb" in "Povestea lui Harap-Alb",
        # not "Simon" in "La dernière Aldini: Simon"
        close = min(len(ta), len(tb)) >= 4 and (ta in tb or tb in ta) and min(len(ta), len(tb)) >= 0.4 * max(len(ta), len(tb))
        # an older spelling of the same title (Vlaenderen / Vlaanderen, Illustre / Ilustre)
        close = close or difflib.SequenceMatcher(None, ta, tb).ratio() >= 0.9
    if close and ta != tb:
        # one title inside the other: the same writer too, by surname, or written in another script
        na, nb = (unicodedata.normalize("NFKD", x.get("author") or "").lower() for x in (a, b))
        last = lambda n: re.sub(r"[^a-z]", "", (re.findall(r"[a-z\u00c0-\u024f']+", n) or [""])[-1])
        latin = lambda n: bool(re.search(r"[a-z]", n)) and not re.search(r"[^\x00-\u024f\s.,'()-]", n)
        close = (latin(na) != latin(nb)) or (last(na) and last(na) == last(nb))
    sa, sb = size(a), size(b)
    return close and sa > 0 and sb > 0 and min(sa, sb) / max(sa, sb) >= 0.75


def key(row):
    return (row["title"].strip(), (row.get("author") or "").strip(), row.get("language"))


def own_key(row, live_books):
    """The live book a full row stands for. A whole row with "was_title" renames a live book (the loader finds
    it by the old title, load-classic.sql): it is that book only when exactly one live book has the old title,
    author and language, and no live book has the new title by the same author. Otherwise its own key."""
    k = key(row)
    if row.get("was_title"):
        old = (row["was_title"].strip(), k[1], k[2])
        if len(live_books.get(old, ())) == 1 and k not in live_books:
            return old
    return k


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
    by_id, by_source, by_text, by_lang = {}, {}, {}, {}
    # A details-only row with "was_author" renames a live book's author (deccredits, 26 Dec 2026):
    # the book is then live under its new name, so a row with the new name is the same page, not a twin.
    renames = {}
    for pack in loaded:
        for row in rows_of(pack):
            if row.get("details_only") and row.get("was_author") and row.get("title"):
                renames[(row["title"].strip(), row["was_author"].strip(), row.get("language"))] = key(row)
    def live_key(k, seen=()):
        return live_key(renames[k], seen + (k,)) if k in renames and k not in seen else k
    for pack in loaded:
        for row in rows_of(pack):
            if not full(row):
                continue
            entry = (pack, live_key(key(row)))
            by_id.setdefault(row["id"], set()).add(entry)
            if row.get("source_url"):
                by_source.setdefault((row["source_url"], row.get("language")), set()).add(entry)
            if checksum(row):
                by_text.setdefault(checksum(row), set()).add(entry)
            by_lang.setdefault(("zh" if (row.get("language") or "").split("-")[0] in ("zh", "lzh") else (row.get("language") or "").split("-")[0]), []).append((pack, {"title": row["title"], "language": row.get("language"), "author": row.get("author"),
                                                                        "_size": size(row), "id": row["id"]}, live_key(key(row))))
    # The live books by title, author and language (their ids), for the rename test below.
    live_books = {}
    for pack in loaded:
        for row in rows_of(pack):
            if full(row):
                live_books.setdefault(live_key(key(row)), set()).add(row["id"])
    risky = 0
    for pack in checked:
        count = 0
        for row in rows_of(pack):
            if not full(row):
                continue
            mine = own_key(row, live_books)
            seen = {}
            for how, found in (("id", by_id.get(row["id"], ())),
                               ("source", by_source.get((row.get("source_url"), row.get("language")), ())),
                               ("text", by_text.get(checksum(row), ()) if checksum(row) else ())):
                for other_pack, other_key in found:
                    seen.setdefault(other_key, set()).add(f"{how}:{other_pack}")
            for other_pack, other, other_key in by_lang.get(("zh" if (row.get("language") or "").split("-")[0] in ("zh", "lzh") else (row.get("language") or "").split("-")[0]), ()):
                if other_key != mine and frozenset((row["id"], other["id"])) not in DIFFERENT_WORKS and same_work(row, other):
                    seen.setdefault(other_key, set()).add(f"work:{other_pack}")
            # A source shared by several books (a collection page) is only a risk with the same text.
            if seen and mine not in seen:
                for other_key, hows in seen.items():
                    if any(h.startswith(("id:", "text:", "work:")) for h in hows):
                        count += 1
                        print(f"{pack}\t{row['id']}\t{row['title']}\tlive as\t{other_key[0]}\t({', '.join(sorted(hows))})")
                        break
        print(f"{pack}: {count} row(s) would make a twin")
        risky += count
    return 1 if risky else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
