"""decbatchauthors (the coordinator, 2 Jan 2027): books whose author is not the one their source page names.

labels_only rows: the author as the source page writes it, found under the old author (was_author); title,
text, blurb and address stay. Only names whose year of death stands on the page or in our own files; the
rest, and names that are a translator, an editor, a collector, a group or a version, wait on the held list.
argv: out.jsonl.gz"""
import gzip, json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from live_now import live  # noqa: E402

# id: (author as the page writes it, year of death, where the year comes from)
FIX = {
    "de-dec-suer-die-glocken-nie-klingen": ("Friedrich Wilhelm Kritzinger", 1890, "source page: (1816–1890)"),
    "en-dec-the-army-and-navy-hymnal-hymns-in-the-lonely-midnight": ("Theodore Chickering Williams", 1915, "en.wikipedia"),
    "pt-dec-hino-de-iguape": ("Waldemiro Fortes", 1932, "source page: (1873-1932)"),
    "pt-dec-hynno-nacional": ("Machado de Assis", 1908, "author in our packs"),
    "ro-dec-craciunul-copiilor": ("Octavian Goga", 1938, "author in our packs"),
    "ro-dec-slava-sa-aiba-nesfarsita": ("Anton Pann", 1854, "author in our packs"),
    "ro-dec-in-seara-de-craciun": ("George Coșbuc", 1918, "author in our packs"),
}


def main():
    L = live(list(FIX)); out = []
    for rid, (name, died, _) in FIX.items():
        o = L[rid]; assert not o["gone"], rid
        r = o["row"]; assert r["author"] != name, rid
        out.append({"id": rid, "title": r["title"], "author": name, "was_author": r["author"], "author_died": died,
                    "language": r["language"], "source_url": r["source_url"], "labels_only": True, "chapters": []})
    with gzip.open(sys.argv[1], "wt", encoding="utf-8") as fh:
        for row in out: fh.write(json.dumps(row, ensure_ascii=False) + "\n")
    print(len(out), "rows", file=sys.stderr)


if __name__ == "__main__":
    main()
