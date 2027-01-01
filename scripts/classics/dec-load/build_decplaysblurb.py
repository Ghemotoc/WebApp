"""decplaysblurb: a sentence at the end of the blurb of four books of plays, saying which front or back
matter the book leaves out. Details-only rows: the loader saves the new blurb and leaves the text alone.
Usage: python3 build_decplaysblurb.py <live rows .jsonl.gz>"""
import gzip, json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "..", "content", "classics", "bulk-2026-11", "works-decplaysblurb.jsonl.gz")
ADD = {
    "en-dec-proserpine-and-midas": "The editor's introduction and notes are not included.",
    "en-dec-hecuba-and-other-plays": "The editor's introduction is not included.",
    "en-dec-plays-by-anton-chekhov-second-series": "The translator's introduction is not included.",
    "de-dec-verstand-schafft-leiden-schauspiel-in-vier-akten":
        "Die Erläuterungen des Übersetzers zu den einzelnen Akten sind nicht enthalten.",
}


def main():
    live = {json.loads(l)["id"]: json.loads(l) for l in gzip.open(sys.argv[1], "rt", encoding="utf-8")}
    with gzip.open(OUT, "wt", encoding="utf-8") as f:
        for i, sentence in ADD.items():
            row = {k: v for k, v in live[i].items() if k not in ("chapters", "moves_from", "moves_md5")}
            assert sentence not in row["blurb"]
            row["blurb"] = row["blurb"].rstrip() + " " + sentence
            row["details_only"] = True
            row["chapters"] = []
            f.write(json.dumps(row, ensure_ascii=False) + "\n")
            print(i, "->", row["blurb"][-90:])


if __name__ == "__main__":
    main()
