"""Part names in front of chapter titles for books whose chapter numbers start again (decbatchrepairs, group 2).
argv: map.jsonl (laptop: per book the changes [number, title now, new title], read from the source's own
part headings) out.jsonl.gz [id to leave out ...]. Title-only rows; the loader checks each "from" against the
live title, so a chapter renamed meanwhile is left as it is."""
import gzip, json, sys


def main():
    src, out, skip = sys.argv[1], sys.argv[2], set(sys.argv[3:])
    rows = []
    for line in open(src, encoding="utf-8"):
        r = json.loads(line)
        if r["result"] != "mapped" or r["id"] in skip: continue
        order = {"title": r["title"], "author": r["author"], "language": r["language"]}
        if r.get("translator"): order["translator_name"] = r["translator"]
        order["chapters"] = [{"number": k, "from": a, "to": b} for k, a, b in r["changes"]]
        order["reason"] = "part name in front of the chapter title, from the source's headings (coordinator 1 Jan 2027)"
        rows.append({"chapter_title_by_address": order})
        print(r["id"], len(order["chapters"]), "titles")
    with gzip.open(out, "wt", encoding="utf-8") as f:
        for x in rows: f.write(json.dumps(x, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
