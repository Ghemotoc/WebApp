"""deccreditsfix: credit-only rows (labels_only) for live books whose translator credit is empty or only part
of the title page's list, where the title page names someone else only for a foreword, notes or the edited text.
A credit-only row fills an empty credit, and replaces a credit only when it is exactly "was_translator_name";
it never makes a book and leaves the text, blurb and countries alone.
Usage: python3 -I build_deccreditsfix.py <live rows .jsonl.gz>"""
import gzip, json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT = os.path.join(ROOT, "content", "classics", "bulk-2026-11", "works-deccreditsfix.jsonl.gz")
CREDITS = {
    # the title page: translated by Freese, Church and Brodribb; introduction and notes by Duffield Osborne
    "en-dec-roman-history-books-i-iii": dict(translator_name="John Henry Freese, Alfred John Church and William Jackson Brodribb",
                                             translator_died_year=1930, was_translator_name="William Jackson Brodribb"),
    # the title page: "Deutsch von Friederich Bresemann. Mit einem Vorworte von Ludwig Tieck"
    "de-dec-norwegische-volksmahrchen": dict(translator_name="Friederich Bresemann", translator_died_year=1850),
}
live = {json.loads(l)["id"]: json.loads(l) for l in gzip.open(sys.argv[1], "rt", encoding="utf-8")}
with gzip.open(OUT, "wt", encoding="utf-8") as f:
    for i, credit in CREDITS.items():
        r = live[i]
        row = {k: r[k] for k in ("id", "title", "author", "author_died", "language", "source_url")}
        row.update(details_only=True, labels_only=True, chapters=[], translation_rights="public_domain", **credit)
        f.write(json.dumps(row, ensure_ascii=False) + "\n"); print(i, r.get("translator_name"), "->", credit["translator_name"])
