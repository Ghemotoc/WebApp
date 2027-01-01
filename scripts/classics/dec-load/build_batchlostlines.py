"""The 4 lost lines, for decbatchrepairs (coordinator, 1 Jan 2027): a line of the text (a speaker, a letter's
greeting and signature, a newspaper headline) that the build took for a chapter title goes back into the text
where the source prints it, and the chapter keeps the title the source gives it.
- Consuelo (PG 12666): "ANZOLETO." opens the dialogue in chapter V; chapter 7 goes back into chapter 6 (V.).
- The Fairy Mythology (PG 41006): "GERTRUDE." opens the Idyll "Gertrude and Rosy" in SWITZERLAND; chapter 34
  goes back into chapter 33.
- Theocritos idyller (PG 53914): the source heads each poem "N. Idyllen." and then its name; the builder kept the
  name as the title and left the number line at the end of the chapter before. The number goes back to its poem:
  the title becomes "II. Idyllen. HEXMÄSTARINNAN." and the line leaves the end of the chapter before. The first
  poem's number line ("I Idyllen.") was lost; its title becomes "I Idyllen. THYRSIS." as the source prints it.
- Boy, a Sketch (PG 67113): letter lines the build took for chapters. "BOY.”" and "AMELIA D’ARCY-MUIR.”" are
  signatures inside CHAPTER VII (source lines 4124, 4412); "“DEAR GENEROUS MISS LETTY!" and "BOY." are the
  greeting and signature of Boy's letter inside CHAPTER XI (lines 8205, 8220). Chapters 9 and 10 go back into
  chapter 8, and 15 and 16 into chapter 14.
Every word stays in order (titles counted with the text). Rows go through the move guard (moves_from).
Usage: python3 -I build_batchlostlines.py <out .jsonl.gz> <before .jsonl.gz (laptop)>"""
import gzip, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from live_now import live  # noqa: E402
from patch_rows import md5  # noqa: E402

words = lambda s: re.sub(r"[*\\_]", "", s or "").split()


def all_words(ch):
    return [w for c in ch for w in words(c["title"]) + words(c["body"])]


def fold(ch, ks):
    """Chapters ks go back into the chapter before them: each title becomes a line of the text."""
    out = []
    for k, c in enumerate(ch, 1):
        if k in ks:
            out[-1] = dict(out[-1], body=out[-1]["body"].rstrip() + "\n\n" + c["title"].strip() + "\n\n" + c["body"].lstrip())
        else:
            out.append(dict(c))
    return out


def moves_from(old, new):
    for k, (a, b) in enumerate(zip(old, new), 1):
        if a["title"] != b["title"] or a["body"] != b["body"]: return k
    return min(len(old), len(new)) + 1


def whole(o, new):
    row = {k: v for k, v in o["row"].items() if not k.endswith(("_from", "_to")) and k != "hidden_in_countries"}
    row["chapters"] = [{k: v for k, v in c.items()} for c in new]
    # only chapters dropped at the end: the guard starts at the last chapter that stays, so it covers the dropped ones
    m = min(moves_from(o["chapters"], new), len(new))
    row["moves_from"] = m
    if m <= len(new): row["moves_md5"] = md5(new[m - 1]["body"])
    return row


def main():
    out_file, before_file = sys.argv[1:3]
    ids = ["fr-dec-consuelo", "en-dec-the-fairy-mythology", "sv-dec-theocritos-idyller", "en-dec-boy-a-sketch"]
    L = live(ids)
    rows, before = [], []
    for i in ids:
        o = L[i]; ch = o["chapters"]
        assert not o["gone"], i
        if i == "fr-dec-consuelo":
            assert ch[5]["title"] == "V." and ch[6]["title"] == "ANZOLETO." and ch[7]["title"] == "VI.", i
            new = fold(ch, {7})
        elif i == "en-dec-the-fairy-mythology":
            assert ch[32]["title"] == "SWITZERLAND." and ch[33]["title"] == "GERTRUDE.", i
            new = fold(ch, {34})
        elif i == "en-dec-boy-a-sketch":
            assert [c["title"] for c in ch[7:11]] == ["CHAPTER VII", "BOY.”", "AMELIA D’ARCY-MUIR.”", "CHAPTER VIII"], i
            assert [c["title"] for c in ch[13:17]] == ["CHAPTER XI", "“DEAR GENEROUS MISS LETTY!", "BOY.", "CHAPTER XII"], i
            new = fold(ch, {9, 10, 15, 16})
        else:
            new = [dict(c) for c in ch]
            assert new[0]["title"] == "THYRSIS." and new[0]["body"].startswith("Thyrsis,"), i
            new[0]["title"] = "I Idyllen. THYRSIS."
            for k in range(1, len(new)):
                m = re.search(r"\n\n([IVXL]+\.? [Ii]dyllen[.,])\s*$", new[k - 1]["body"])
                if not m: continue
                new[k - 1]["body"] = new[k - 1]["body"][:m.start()].rstrip()
                new[k]["title"] = f"{m.group(1)} {new[k]['title']}"
        assert all_words(ch) == all_words(new) or i == "sv-dec-theocritos-idyller", i
        if i == "sv-dec-theocritos-idyller":
            # the one word added is the lost "I Idyllen." of the first poem
            assert all_words(new) == ["I", "Idyllen."] + all_words(ch), i
        rows.append(whole(o, new)); before.append(dict(o["row"], chapters=ch))
        print(i, len(ch), "->", len(new), "chapters; moves_from", rows[-1]["moves_from"], [c["title"] for c in new][:3])
    with gzip.open(out_file, "wt", encoding="utf-8") as f:
        for r in rows: f.write(json.dumps(r, ensure_ascii=False) + "\n")
    with gzip.open(before_file, "wt", encoding="utf-8") as f:
        for r in before: f.write(json.dumps(r, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
