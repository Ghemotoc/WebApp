"""decbatchtitles (the coordinator, 1 Jan 2027): live chapter titles that end in a contents-page number after
many spaces ("CHARMING.      243 (part 1)"): the chapter started at the last line of a contents list. Each new
title is the heading the book's own file prints where that chapter starts (quoted below). Titles only; no
book text. Books hidden anywhere, and chapters whose file prints no heading there (a table row taken as a
title), are left out and listed for the coordinator. Usage: python3 -I build_decbatchtitlespage.py <out .jsonl.gz>"""
import gzip, json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); sys.path.insert(0, os.path.join(HERE, ".."))
from live_now import live  # noqa: E402
import chapter_titles  # noqa: E402

# id: {chapter: (new title, the file's line)}
NEW = {
    "en-dec-the-sand-hills-of-jutland": {
        2: ("The Sand-hills of Jutland.", "26491 line 133: _The Sand-hills of Jutland._"),
        3: ("The Mud-king's Daughter.", "26491 line 1569: _The Mud-king's Daughter._ (the story chapter 3 starts in)")},
    "en-dec-a-bible-hand": {1: ("PREFACE.", "52232: PREFACE. (the heading after the title page)")},
    "en-dec-the-bible-story": {
        128: ("MISSIONARY JOURNEYS AND ADVENTURES OF PAUL.", "32736 contents: MISSIONARY JOURNEYS AND ADVENTURES OF PAUL."),
        129: ("The Life of the Lord Jesus", "32736 line 41819: The Life of the Lord Jesus")},
    "en-dec-spinning-wheel-stories": {1: ("Grandma's Story", "36221 line 100: Grandma's Story")},
}


def main():
    out = sys.argv[1]
    L = live(list(NEW)); rows = []
    for i, ch in NEW.items():
        o = L[i]; r = o["row"]
        assert not o["gone"] and not r.get("hidden_in_countries"), i
        chapters = []
        for k, (to, proof) in sorted(ch.items()):
            frm = o["chapters"][k - 1]["title"]
            assert "   " in frm, (i, k, frm)
            assert not chapter_titles.weak_title(to), (i, to)
            chapters.append({"number": k, "from": frm, "to": to})
        order = {key: r[key] for key in ("title", "author", "language", "translator_name") if r.get(key)}
        order.update(chapters=chapters, reason="a contents-page number in the chapter title; the heading the book prints there (coordinator, 1 Jan 2027)")
        rows.append({"chapter_title_by_address": order})
        for c in chapters: print(f"{i}\t{c['number']}\t{c['from']!r} -> {c['to']!r}")
    with gzip.open(out, "wt", encoding="utf-8") as fh:
        for r in rows: fh.write(json.dumps(r, ensure_ascii=False) + "\n")
    print(len(rows), "books,", sum(len(r["chapter_title_by_address"]["chapters"]) for r in rows), "titles")


if __name__ == "__main__":
    main()
