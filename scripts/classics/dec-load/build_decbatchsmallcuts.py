"""decbatchsmallcuts: three small cuts at the start of a book, one book in each part.

- as-dec-1cee1544b4: the editor's introduction goes, from its first line to his name and place; the play
  starts at its own heading. One sentence at the end of the blurb says so.
- pa-dec-6088a184b7: the contents list with page numbers at the start of part 1 goes; the first song stays.
- kn-dec-bd6aa1db73: the two lines of site navigation at the start go.
Each cut is checked: the text before the cut point is exactly what the file expects to remove, the rest of the
book is unchanged sign for sign, and no chapter becomes empty.
Usage: python3 -I build_decbatchsmallcuts.py <out .jsonl.gz> <before-after .txt>"""
import gzip, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from live_now import live  # noqa: E402
from build_batchlostlines import whole  # noqa: E402

CUTS = {
    # id: (chapter index, first words of what goes, where the kept text starts, blurb sentence or None)
    "as-dec-1cee1544b4": (0, "**শ্ৰী শ্ৰীকৃষ্ণায় নমঃ**\n\nঘটনা বিন্যাস", "**দধি মথন**\n\n**শ্ৰীকৃষ্ণায় নমঃ**",
                          "সম্পাদকৰ পাতনিটো ইয়াত বাদ দিয়া হৈছে।"),
    "pa-dec-6088a184b7": (0, "ਅਬ ਕਿਉਂ ਸਾਜਨ ਚਿਰ ਲਾਇਓ ਰੇ\n\n13\n\n", "**ਉੱਠ ਚੱਲੇ ਗੁਆਂਢੋ ਯਾਰ**", None),
    "kn-dec-bd6aa1db73": (0, "\\<ಕನಕದಾಸರ ಸಾಹಿತ್ಯ\n\n\\<ತಾತ್ವಿಕ ಸಾಹಿತ್ಯ\n\n", "### ಕನಕದಾಸ ವಿರಚಿತ ಹರಿಭಕ್ತಿಸಾರ", None),
}
# The editor's signature closes what goes in the play; it must stand just before the kept heading.
SIGNED = {"as-dec-1cee1544b4": "**শ্ৰীজয়কৃষ্ণ দেব মিশ্ৰ**  \n**বৰপেটা।**\n\n"}


def main(out, report):
    L = live(list(CUTS)); rows = []; rep = open(report, "w", encoding="utf-8")
    for i, (ci, head, keep, sentence) in CUTS.items():
        o = L[i]; assert not o["gone"], i
        ch = [dict(c) for c in o["chapters"]]; b = ch[ci]["body"]
        assert b.startswith(head), (i, b[:80])
        k = b.find(keep); assert k > 0 and b.count(keep) == 1, (i, k)
        gone = b[:k]
        if i in SIGNED: assert gone.endswith(SIGNED[i]), (i, gone[-80:])
        if i == "pa-dec-6088a184b7":
            # every paragraph that goes is a song title or a page number: nothing of a song goes with it
            paras = [p for p in gone.split("\n\n") if p.strip()]
            assert all("  \n" not in p and len(p) < 80 for p in paras), i
        new = b[k:]; assert new.strip()
        ch[ci]["body"] = new
        row = whole(o, ch)
        if sentence:
            blurb = (row.get("blurb") or "").rstrip(); assert sentence not in blurb
            row["blurb"] = (blurb + " " + sentence).strip()
        rows.append(row)
        rep.write(f"===== {i} | {o['row']['title']} | chapter {ci + 1} | {len(gone)} signs go, {len(gone.split())} words\n"
                  f"BEFORE: {b[:300]!r}\nAFTER:  {new[:300]!r}\nBLURB:  {row.get('blurb', '')!r}\n\n")
        print(i, len(gone), "signs go; chapters", len(ch), "moves_from", row.get("moves_from"))
    with gzip.open(out, "wt", encoding="utf-8") as fh:
        for r in rows: fh.write(json.dumps(r, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main(*sys.argv[1:3])
