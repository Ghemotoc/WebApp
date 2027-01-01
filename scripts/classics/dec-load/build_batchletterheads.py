"""Letter headings taken as chapter titles, put back into the text (decbatchrepairs, group 2; coordinator 1 Jan 2027).
argv: out.jsonl.gz before.jsonl.gz. Built from the live state (live_now). Each book: the chapters whose title is
a letter's address, greeting or signature go back into the chapter before (the title becomes a line of the text),
and the lines the converter lost at the same letters are put back where the source prints them."""
import gzip, json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from live_now import live  # noqa: E402
from build_batchlostlines import fold, whole, all_words  # noqa: E402

# id: (chapters to fold, [(chapter as numbered now, text that ends the line before, line to put after it)])
BOOKS = {
    "en-dec-robert-orange": ({6, 17, 19, 23, 31}, [  # source PG 27997, lines 4914 to 4916 and 5412 to 5416
        (14, "Yours ever lovingly,", "PENSÉE."),
        (16, "The letter in question ran as follows:--", "ALMOUTH HOUSE."),
    ]),
    # each checked by hand against its source: the title is a letter's heading, greeting or signature, or a quoted
    # heading, printed inside the running text (Gutenberg numbers in the laptop table)
    "en-dec-my-lady-ludlow": ({15}, []),
    "en-dec-round-the-sofa": ({16}, []),
    "en-dec-the-murder-of-delicia": ({8}, []),
    "en-dec-lombard-street-a-description-of-the-money-market": ({12}, []),
    "en-dec-george-fox-an-autobiography": ({20, 22, 28}, []),
    "en-dec-the-interesting-narrative-of-the-life-of-olaudah-equiano-or": ({15}, []),
    "en-dec-female-scripture-biography": ({23}, []),
    "en-dec-the-last-twelve-verses-of-the-gospel-according-to-s-mark": ({19}, []),
    "en-dec-curious-if-true": ({8}, []),
    "en-dec-a-modern-mephistopheles-and-a-whisper-in-the-dark": ({12}, []),
    "en-dec-o-t-a-danish-romance": ({46}, []),
}


def main():
    out_file, before_file = sys.argv[1:3]
    L = live(list(BOOKS))
    rows, before = [], []
    for i, (ks, lost) in BOOKS.items():
        o = L[i]; ch = [dict(c) for c in o["chapters"]]
        assert not o["gone"] and not (o["row"].get("hidden_in_countries") or []), i
        for n, end, line in lost:
            b = ch[n - 1]["body"]
            assert b.rstrip().endswith(end), (i, n)
            ch[n - 1]["body"] = b.rstrip() + "\n\n" + line
        new = fold(ch, ks)
        assert len(all_words(new)) == len(all_words(o["chapters"])) + sum(len(x.split()) for _, _, x in lost), i  # titles count in both
        rows.append(whole(o, new)); before.append(dict(o["row"], chapters=o["chapters"]))
        print(json.dumps({"id": i, "chapters_before": len(o["chapters"]), "chapters_after": len(new), "folded": sorted(ks),
                          "lines_back": len(lost), "moves_from": rows[-1]["moves_from"]}))
    with gzip.open(out_file, "wt", encoding="utf-8") as fh:
        for r in rows: fh.write(json.dumps(r, ensure_ascii=False) + "\n")
    with gzip.open(before_file, "wt", encoding="utf-8") as fh:
        for r in before: fh.write(json.dumps(r, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
