"""decbatchusprints (the coordinator, 2 Jan 2027): books first printed 1932 or later, still protected at home on
1 January 1996, are hidden in the US and its territories; where that is unclear they are hidden there too and go
on a list for Laura. Each row keeps its live countries and adds the US group. Books with an answer of Laura's
(no change until the first printing is known, normal rules only), official anthems and books already hidden in
the US are left out.
argv: ids.txt out.jsonl.gz left.tsv"""
import gzip, json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from live_now import live  # noqa: E402

US = ["AS", "GU", "MP", "PR", "UM", "US", "VI"]
KEEP = os.path.join(HERE, "..", "keep-hidden-ids.txt")
ANSWERED = {
    "es-dec-marcha-real": "official anthem: stays visible",
    "id-dec-menuju-republik-indonesia": "Laura: first printed 1925, normal rules only",
    "ta-dec-66e24aa06d": "Laura: no change until the first printing is known",
    "ta-dec-b5af815283": "Laura: no change until the first printing is known",
    "te-dec-konangi": "countries decided 31 Dec 2026",
}


def main():
    ids_file, out_file, left_file = sys.argv[1:4]
    ids = [l.split()[0] for l in open(ids_file) if l.strip()]
    keep = {l.split()[0] for l in open(KEEP) if l.strip() and not l.startswith("#")}
    L = live(ids); out = []; left = open(left_file, "w", encoding="utf-8")
    for i in ids:
        o = L.get(i); why = None
        if i in ANSWERED: why = ANSWERED[i]
        elif i in keep: why = "on the keep-hidden list"
        elif not o or o["gone"]: why = "not live"
        elif "US" in (o["row"].get("hidden_in_countries") or []): why = "already hidden in the US"
        elif o["row"].get("anthem_kind") == "national_official": why = "official national anthem: stays visible"
        if why: print(i, why, sep="\t", file=left); continue
        r = o["row"]; had = r.get("hidden_in_countries") or []
        out.append({"id": i, "title": r["title"], "author": r["author"], "language": r["language"],
                    "source_url": r["source_url"], "details_only": True, "flags_only": True, "chapters": [],
                    "hidden_in_countries": sorted(set(had) | set(US))})
    with gzip.open(out_file, "wt", encoding="utf-8") as fh:
        for r in out: fh.write(json.dumps(r, ensure_ascii=False) + "\n")
    print(len(out), "rows", file=sys.stderr)


if __name__ == "__main__":
    main()
