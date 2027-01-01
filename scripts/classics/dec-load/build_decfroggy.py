"""decfroggy: the scene titles of Żabusia carry their act, since the scenes start again at I in each act
(coordinator, 1 Jan 2027). Title-only row; the text stays.
Usage: python3 build_decfroggy.py <live rows .jsonl.gz>"""
import gzip, json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "..", "content", "classics", "bulk-2026-11", "works-decfroggy.jsonl.gz")


def main():
    row = next(json.loads(l) for l in gzip.open(sys.argv[1], "rt", encoding="utf-8") if json.loads(l)["id"] == "pl-froggy")
    act, chapters = 0, []
    for n, c in enumerate(row["chapters"], 1):
        t = c["title"]
        assert t.startswith("Scena ") and c["body"].startswith(f"**{t.upper()}.**"), (n, t)
        if t == "Scena I": act += 1
        roman = ["I", "II", "III", "IV", "V"][act - 1]
        chapters.append({"number": n, "from": t, "to": f"Akt {roman}, scena {t.split()[1]}"})
    assert act == 3
    order = {"author": row["author"], "title": row["title"], "language": row["language"], "chapters": chapters,
             "reason": "act in front of the scene titles (coordinator 1 Jan 2027)"}
    with gzip.open(OUT, "wt", encoding="utf-8") as f:
        f.write(json.dumps({"chapter_title_by_address": order}, ensure_ascii=False) + "\n")
    print(" | ".join(c["to"] for c in chapters))


if __name__ == "__main__":
    main()
