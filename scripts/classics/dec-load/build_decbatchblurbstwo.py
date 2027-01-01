"""decbatchblurbstwo (the coordinator, 1 Jan 2027): The Secret Doctrine, details only, no chapter touched.
The live blurb calls the book "the second volume", but the row holds Volumes I to III (the Third and Revised
Edition: Vol. I 1893, catalogue 54824; Vol. II 1893, 54488; Vol. III 1897, 56880; the index volume, 61626, was
left out by the readers), and the source line names Volume II only. The blurb's first sentence is corrected in one
plain sentence; the source line names the three volumes, with one https link (Volume I), as the loader needs.
argv: out.jsonl.gz"""
import gzip, json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from live_now import live  # noqa: E402

RID = "en-dec-the-secret-doctrine"
OLD_FIRST = "The second volume of Helena Blavatsky's The Secret Doctrine, on Anthropogenesis."
NEW_FIRST = ("Helena Blavatsky's The Secret Doctrine in its first three volumes: Cosmogenesis, Anthropogenesis and "
             "the third volume published after her death.")
SOURCE_TITLE = "Source edition: 1893 to 1897, Volumes I to III (catalogue numbers 54824, 54488 and 56880)"
SOURCE_URL = "https://www.gutenberg.org/ebooks/54824"


def main():
    row = live([RID])[RID]["row"]
    assert row["blurb"].startswith(OLD_FIRST), row["blurb"][:90]
    assert row["source_url"] == "https://www.gutenberg.org/ebooks/54488" and row["source_title"] == "Source edition: 1893"
    out = {k: v for k, v in row.items() if not k.startswith("_") and not k.endswith(("_from", "_to")) and k != "hidden_in_countries"}
    out["blurb"] = NEW_FIRST + row["blurb"][len(OLD_FIRST):]
    out["source_title"] = SOURCE_TITLE; out["source_url"] = SOURCE_URL
    out["details_only"] = True; out["chapters"] = []
    assert len(out["blurb"]) <= 300, len(out["blurb"])
    print(out["blurb"]); print(out["source_title"], out["source_url"])
    with gzip.open(sys.argv[1], "wt", encoding="utf-8") as fh: fh.write(json.dumps(out, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
