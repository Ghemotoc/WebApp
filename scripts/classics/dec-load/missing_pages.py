"""Books whose Wikisource scan still has pages nobody has typed in (19 Dec 2026): the page reader left the page's
name ("Página:….djvu/37") where its text should be, so the book is not whole. Such a book leaves its pack, and is
withdrawn when it had loaded already. Robert, 30 Nov 2026: a book that can't be fixed is removed entirely.
Then the books changed after their pack had loaded go to their own small pack, decrepair.
Usage: missing_pages.py <bulk folder> <plan folder> <tags file> <file of ids changed by relines.py>
"""
import csv
import gzip
import json
import os
import re
import sys

PAGE = re.compile(r"(?:পৃষ্ঠা|Halaman|താൾ|Laman|పుట|Page|Página|Pagină):[^\n]{3,120}?\.(?:pdf|djvu)(?:/[\w০-৯]+)?")
LOADED = ("decasiaa", "decasiab", "decasiac", "decasiad", "decasiae", "decasiaf")
STRAY = {"pt-dec-jose-de-alencar-selected-works-c781a526", "en-dec-a-tragic-actor"}  # a page heading, nothing missing
WITHOUT = {"ro-dec-sertarul-cu-fantome-o-antologie-despre-poeti-uitati-si-versu": "Fauna României",
           "pt-dec-augusto-victorino-alves-sacramento-blake-selected-works": "Justiniano José da Rocha",
}  # a collection keeps its other pieces


# The e-Bible files' three-letter codes, and books in two languages filed under the one most of the text is in.
CODES = dict(zip("eng deu fra epo hrv ita jpn mya nld pes por ron spa srp swh ton ukr vie arb cha cmn ces dan heb hbo lat rus bre hat xx".split(),
                 "en de fr eo hr it ja my nl fa pt ro es sr sw to uk vi ar ch zh cs da he he la ru br ht en".split()))
BOTH = {"dr-martin-luthers-deutsche-geistliche-lieder-2": "en", "the-hymns-of-prudentius": "en",
        "contes-et-legendes-1re-partie": "fr", "hero-and-leander-and-other-poems": "en",
        "maori-religion-and-mythology": "en", "academica": "la",
        "cato-maior-de-senectute-with-introduction-and-notes": "la", "de-officiis": "en",
        "minor-tibetan-texts-1-the-song-of-the-eastern-snow-mountain": "en", "hymni-ecclesiae": "la"}


def save(path, lines):
    with open(path, "wb") as raw, gzip.GzipFile(fileobj=raw, mode="wb", mtime=0) as packed:
        packed.write("".join(json.dumps(w, ensure_ascii=False) + "\n" for w in lines).encode("utf-8"))


def main():
    folder, plan, tags, changed_file = sys.argv[1:5]
    relined = set(open(changed_file).read().split())
    repair, gone = [], []
    packs = sorted(n[6:-9] for n in os.listdir(folder) if re.fullmatch(r"works-dec[a-z]+\.jsonl\.gz", n) and n != "works-decrepair.jsonl.gz")
    for pack in packs:
        path = f"{folder}/works-{pack}.jsonl.gz"
        works, keep, touched = [json.loads(line) for line in gzip.open(path, "rt", encoding="utf-8")], [], False
        for work in works:
            ident, changed = work.get("id"), work.get("id") in relined
            code = work.get("language")
            if code and (";" in code or code in CODES):
                work["language"] = BOTH.get(ident.split("-dec-")[-1]) or CODES.get(code) or sys.exit(f"{ident}: which language, {code}?")
                touched = True
                print("language", ident, code, "->", work["language"])
            missing = sum(len(PAGE.findall(c["body"])) for c in work.get("chapters") or [])
            if missing and ident in STRAY:
                for c in work["chapters"]:
                    c["body"] = re.sub(r"\s*==" + PAGE.pattern + r"==\s*", "\n\n", c["body"]).strip()
                changed = True
            elif missing and ident in WITHOUT:
                name, chapters = WITHOUT[ident], []
                for c in work["chapters"]:
                    if c["title"] == name:
                        continue
                    blocks = re.split(r"(?m)^(?=### )", c["body"])
                    chapters.append(dict(c, body="".join(b for b in blocks if not (name in b.split("\n")[0] and PAGE.search(b)) ).strip()))
                print(ident, "without", name, sum(len(c["body"]) for c in work["chapters"]) - sum(len(c["body"]) for c in chapters))
                work["chapters"], changed = chapters, True
                assert not any(PAGE.search(c["body"]) for c in chapters)
            elif missing:
                gone.append((ident, work["title"], work["author"], missing))
                touched = True
                if pack in LOADED:
                    repair.append(dict(work, chapters=[], withdraw=True))
                continue
            if changed and pack in LOADED:
                repair.append(work)
                touched = True
                continue
            touched |= changed
            keep.append(work)
        if touched:
            save(path, keep)
            print(pack, len(works), "->", len(keep))
    save(f"{folder}/works-decrepair.jsonl.gz", repair)
    print("decrepair", len(repair), "rows,", sum(bool(w.get("withdraw")) for w in repair), "withdrawn")
    with open(f"{plan}/dropped-on-load.csv", "a", newline="", encoding="utf-8") as out:
        rows = csv.writer(out, lineterminator="\n")
        for ident, title, author, missing in gone:
            rows.writerow([ident, "", title, author, f"not whole at the source: {missing} pages of the scan are not typed in"])
            print("gone", ident, missing)
    names = {g[0] for g in gone}
    lines = [line for line in open(tags, encoding="utf-8") if json.loads(line).get("id") not in names]
    open(tags, "w", encoding="utf-8").writelines(lines)


if __name__ == "__main__":
    main()
