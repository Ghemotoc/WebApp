"""decbatchlicences (the coordinator, 2 Jan 2027): wiki members' translations under an open licence.

Only pages whose own words name CC0, CC BY or CC BY-SA. The countries stay as they are: the licence covers the
translation, not the author's text. argv: out.jsonl.gz"""
import gzip, json, sys

BY_SA_3 = "https://creativecommons.org/licenses/by-sa/3.0/"
ROWS = [
    ("en-dec-the-acorns-and-wildcat", "https://en.wikisource.org/w/index.php?oldid=11242922", "The Acorns and Wildcat"),
    ("en-dec-the-restaurant-of-many-orders", "https://en.wikisource.org/w/index.php?oldid=16345015", "The Restaurant of Many Orders"),
]
COUNTRIES = ["AQ", "CI", "ER", "MX", "SO", "SS"]


def main():
    with gzip.open(sys.argv[1], "wt", encoding="utf-8") as fh:
        for rid, src, title in ROWS:
            fh.write(json.dumps({"open_licence_show": {
                "id": rid, "source_url": src, "title": title, "language": "en", "translator_name": "Wikisource",
                "licence_url": BY_SA_3, "countries": COUNTRIES,
                "reason": "licence shown on the source page: Creative Commons Attribution-ShareAlike 3.0 Unported"}},
                ensure_ascii=False) + "\n")
    print(len(ROWS), "rows", file=sys.stderr)


if __name__ == "__main__":
    main()
