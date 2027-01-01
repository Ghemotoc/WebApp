"""Put decbatchrepairs together from its parts (coordinator, 1 Jan 2027, group 1). Every part is built from the
live state (live_now), so no row undoes a loaded patch.
- Whole rows (move guard): the three books, the lost lines, the picture captions, the letters recut, Samson.
  A book may have only one whole row.
- Verse line ends (decverseback): patch rows. Where the book also has a whole row here, the patch is applied to
  that row's chapter instead (its text before must match the patch's before_md5) and no patch row is written.
- Markdown marks out of chapter titles: chapter_title_by_address rows. Where the book has a whole row here, the
  title is changed inside it (found by its old title) and the book leaves the title row.
- The credits of two books (details only).
Refuses if a book is also in another waiting pack, unless that pack only changes other fields.
Usage: python3 -I pack_decbatchrepairs.py <parts dir> <verse .jsonl.gz> <titles .jsonl.gz> <credits .jsonl.gz>
       <out pack .jsonl.gz> <report .json> <waiting pack> ..."""
import gzip, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from patch_rows import as_stored, md5  # noqa: E402
from live_now import live  # noqa: E402

WHOLE = ["threebooks", "lostlines", "captions", "recutletters", "samson"]
ID = re.compile(r'"id": "([^"]+)"')


def rows(path):
    return [json.loads(l) for l in gzip.open(path, "rt", encoding="utf-8") if l.strip()]


def apply(body, changes):
    for pos, old, new in sorted(changes, key=lambda x: -x[0]):
        assert body[pos:pos + len(old)] == old
        body = body[:pos] + new + body[pos + len(old):]
    return body


def main():
    parts, verse_f, titles_f, credits_f, out_f, report_f = sys.argv[1:7]
    waiting = sys.argv[7:]
    whole, src = {}, {}
    for p in WHOLE:
        for r in rows(os.path.join(parts, f"{p}.jsonl.gz")):
            assert r["id"] not in whole, ("two whole rows", r["id"], src.get(r["id"]), p)
            # only chapters dropped at the end: the guard starts at the last chapter that stays
            if r.get("moves_from", 0) > len(r["chapters"]):
                r["moves_from"] = len(r["chapters"]); r["moves_md5"] = md5(r["chapters"][-1]["body"])
            whole[r["id"]] = r; src[r["id"]] = p
    # no new full text of a book that is hidden in any country (coordinator, 1 Jan 2027): those whole rows wait
    L = live(list(whole))
    held = sorted(i for i in whole if L[i]["row"].get("hidden_in_countries") or L[i]["row"].get("hidden"))
    for i in held: del whole[i]
    rep_held = [[i, src.pop(i), len(L[i]["row"].get("hidden_in_countries") or [])] for i in held]
    rep = {"held_hidden_somewhere": rep_held, "whole_rows": {p: sum(1 for v in src.values() if v == p) for p in WHOLE}, "verse_folded": [], "titles_folded": []}
    patches = []
    for r in rows(verse_f):
        if r["id"] in whole:
            w = whole[r["id"]]
            for e in r["patch"]:
                c = w["chapters"][e["position"] - 1]
                old = as_stored(c["body"], w.get("language"))
                assert md5(old) == e["before_md5"], ("verse place no longer matches", r["id"], e["position"])
                c["body"] = apply(old, e["changes"])
                assert md5(c["body"]) == e["after_md5"]
            rep["verse_folded"].append([r["id"], src[r["id"]], sum(len(e["changes"]) for e in r["patch"])])
            # the guard's md5 is of the chapter it names: make it again after the change
            m = w.get("moves_from")
            if m and m <= len(w["chapters"]): w["moves_md5"] = md5(w["chapters"][m - 1]["body"])
        else:
            # putting line ends back is not the "line_ends" kind (that only joins lines): an ordinary patch,
            # with the revision kept (build-load-sql check_patch)
            r.pop("no_revision", None)
            patches.append(r)
    key = {(w["title"], w.get("author"), w["language"]): i for i, w in whole.items()}
    trows = []
    for r in rows(titles_f):
        t = r["chapter_title_by_address"]
        i = key.get((t["title"], t.get("author"), t["language"]))
        if i is None:
            assert not any(w["title"] == t["title"] and w["language"] == t["language"] for w in whole.values()), t["title"]
            trows.append(r); continue
        w = whole[i]
        for c in t["chapters"]:
            hit = [x for x in w["chapters"] if x["title"].strip() == c["from"].strip()]
            assert hit, ("title not found in the whole row", i, c["from"])
            for x in hit: x["title"] = c["to"]
        rep["titles_folded"].append([i, len(t["chapters"])])
    # chapter titles of a book hidden in any country wait too (they are pieces of its text): status file
    import csv
    st = {}
    for r in csv.DictReader(open(os.path.join(HERE, "..", "status", "classics-status.csv"), encoding="utf-8")):
        st.setdefault((r["title"], r["language"]), []).append((r["hidden_in_countries"] or "").strip())
    keep_t = []
    for r in trows:
        t = r["chapter_title_by_address"]; h = st.get((t["title"], t["language"]))
        if h is None or any(h): rep_held.append([t["title"], "titles", len(t["chapters"])])
        else: keep_t.append(r)
    trows = keep_t
    credits = rows(credits_f)
    for c in credits: assert c["id"] not in whole, c["id"]
    # books in other waiting packs
    ids = set(whole) | {r["id"] for r in patches} | {r["id"] for r in credits}
    tl = {(r["chapter_title_by_address"]["title"], r["chapter_title_by_address"]["language"]) for r in trows}
    clash = []
    for p in waiting:
        for w in rows(p):
            if "chapter_title_by_address" in w:
                t = w["chapter_title_by_address"]
                if (t["title"], t["language"]) in tl or any(x["title"] == t["title"] and x["language"] == t["language"] for x in whole.values()):
                    clash.append([os.path.basename(p), t["title"], "titles"])
                continue
            if w.get("id") in ids:
                what = "chapters" if (w.get("chapters") or w.get("patch")) else "fields"
                clash.append([os.path.basename(p), w["id"], what])
    rep["in_other_waiting_packs"] = clash
    bad = [c for c in clash if c[2] != "fields"]
    rep["counts"] = {"credits": len(credits), "whole": len(whole), "verse_patch_rows": len(patches),
                     "verse_places": sum(len(e["changes"]) for r in patches for e in r["patch"]), "title_rows": len(trows),
                     "titles": sum(len(r["chapter_title_by_address"]["chapters"]) for r in trows)}
    json.dump(rep, open(report_f, "w"), ensure_ascii=False, indent=1)
    print(json.dumps(rep, ensure_ascii=False)[:3000])
    assert not bad, bad
    with gzip.open(out_f, "wt", encoding="utf-8") as f:
        for r in credits + list(whole.values()) + patches + trows: f.write(json.dumps(r, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
