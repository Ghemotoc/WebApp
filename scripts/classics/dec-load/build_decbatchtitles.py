"""Chapter titles with Markdown marks, for decbatchrepairs: a chapter title shows as plain text, so the marks of
emphasis (_word_, *word*, **word**) and the backslash before a sign (\\[, \\*) show on the page as they are.
They go; every letter, digit and other sign of the title stays, in order (checked for each title).
Kept as they are: brackets (the editor's [King Of Egypt] or a note number [1]), a run of three stars (a
divider), a lone star with no partner, and titles that would become weak or empty.
Rows: chapter_title_by_address by the book's title, author, language and translator (its address where known), "from" = the live title, "to" = the title without marks.
Usage: python3 -I build_decbatchtitles.py <out .jsonl.gz> <table .tsv (laptop)>"""
import csv, gzip, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); sys.path.insert(0, os.path.join(HERE, ".."))
from live_now import live  # noqa: E402
import chapter_titles  # noqa: E402

ST = os.path.join(HERE, "..", "status", "classics-status.csv")
PAIRS = [re.compile(r"(?<![\w*])\*\*(?=\S)(.+?)(?<=\S)\*\*(?![\w*])"),
         re.compile(r"(?<![\w*])\*(?=[^\s*])(.+?)(?<=[^\s*])\*(?![\w*])"),
         re.compile(r"(?<![\w_])_(?=\S)(.+?)(?<=\S)_(?![\w_])")]
ESC = re.compile(r"\\([\\`*_{}\[\]()#+\-.!|<>~])")


def plain(t):
    s = t
    for _ in range(3):
        for rx in PAIRS: s = rx.sub(r"\1", s)
    s = ESC.sub(r"\1", s)
    s = re.sub(r"\s+", " ", s).strip()
    return s


def same_signs(a, b):
    keep = lambda s: [ch for ch in s if ch not in "*_\\" and not ch.isspace()]
    return keep(a) == keep(b)


def main():
    out_file, table_file = sys.argv[1:3]
    only = set(sys.argv[3:])  # optional: only these ids
    st = {r["classic_id"]: r for r in csv.DictReader(open(ST, encoding="utf-8")) if r.get("status", "").lower() == "live"}
    ids = [i for i in st if not only or i in only]
    L = live(ids)
    rows, table = [], []
    for i in ids:
        o = L[i]
        if o["gone"] or not o["chapters"] or not o["row"].get("author"): continue
        fix = []
        for n, c in enumerate(o["chapters"], 1):
            # the title as the database keeps it: the loader trims it (btrim) and keeps 200 characters, so a
            # title cut at 120 characters with a space at its end is stored without that space
            t = (c.get("title") or "").strip()[:200]
            if not re.search(r"[*_\\]", t): continue
            to = plain(t)
            marks = lambda x: sum(x.count(ch) for ch in "*_\\")
            if marks(to) >= marks(t) or not to or len(to) > 200 or not same_signs(t, to): continue
            if chapter_titles.weak_title(to) or "gutenberg" in to.lower(): continue
            fix.append({"number": n, "from": t, "to": to}); table.append((i, n, t, to))
        if fix:
            r = o["row"]
            order = {"title": r["title"].strip(), "author": r.get("author"), "language": r["language"],
                     "chapters": fix, "reason": "Markdown marks out of chapter titles (coordinator, 1 Jan 2027)"}
            if st[i].get("site_address"): order["slug"] = st[i]["site_address"]
            if r.get("translator_name"): order["translator_name"] = r["translator_name"]
            assert order["title"] == order["title"].strip() and all(x["from"] == x["from"].strip() and x["to"] == x["to"].strip() for x in fix), i
            rows.append({"chapter_title_by_address": order})
    with gzip.open(out_file, "wt", encoding="utf-8") as f:
        for r in rows: f.write(json.dumps(r, ensure_ascii=False) + "\n")
    with open(table_file, "w", encoding="utf-8") as f:
        f.write("id\tchapter\tfrom\tto\n")
        for t in table: f.write("\t".join(map(str, t)) + "\n")
    print(len(rows), "books", len(table), "titles")


if __name__ == "__main__":
    main()
