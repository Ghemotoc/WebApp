"""Whole rows that put back chapters missing from a live book (decbatchrepairs, group 2).
argv: chapters.json out.jsonl.gz before.jsonl.gz. chapters.json (laptop only) gives per book the title of the
chapter the new ones follow and the new chapters, each read from the same source series as the chapters
around them. Built from the live state (live_now); every other chapter stays exactly as it is."""
import gzip, json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from live_now import live  # noqa: E402
from build_batchlostlines import whole  # noqa: E402


def main():
    spec_file, out_file, before_file = sys.argv[1:4]
    spec = json.load(open(spec_file, encoding="utf-8"))
    L = live(list(spec))
    rows, before = [], []
    for i, s in spec.items():
        o = L[i]; ch = o["chapters"]
        assert not o["gone"] and not (o["row"].get("hidden_in_countries") or []), i
        titles = [c["title"] for c in ch]
        assert not set(c["title"] for c in s["chapters"]) & set(titles), i   # not there already
        k = titles.index(s["after"]) + 1
        new = [dict(c) for c in ch[:k]] + [dict(title=c["title"], body=c["body"]) for c in s["chapters"]] + [dict(c) for c in ch[k:]]
        assert [c["body"] for c in new[:k] + new[k + len(s["chapters"]):]] == [c["body"] for c in ch], i
        rows.append(whole(o, new)); before.append(dict(o["row"], chapters=ch))
        print(json.dumps({"id": i, "chapters_before": len(ch), "chapters_after": len(new), "added_at": k + 1,
                          "words_added": sum(len(c["body"].split()) for c in s["chapters"]), "moves_from": rows[-1]["moves_from"]}))
    with gzip.open(out_file, "wt", encoding="utf-8") as fh:
        for r in rows: fh.write(json.dumps(r, ensure_ascii=False) + "\n")
    with gzip.open(before_file, "wt", encoding="utf-8") as fh:
        for r in before: fh.write(json.dumps(r, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
