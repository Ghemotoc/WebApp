"""decbatchtabletexte (the coordinator, 2 Jan 2027): tables our import lost in 高麗史, read as in
decbatchtabletextc.

Loading order: decbatchtabletextc, decbatchtabletextd, decbatchtabletexte, decbatchemptytitles. The builder stops
unless decbatchtabletextc is loaded first (logs/loaded-packs.txt); --before-c-is-loaded builds before that.
The cached copy of a page with the most subpages is read (an older copy of 高麗史 holds its root page alone).
argv: out.jsonl.gz show.txt [--before-c-is-loaded]"""
import glob, gzip, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import build_decbatchtabletextc as T  # noqa: E402
import build_decbatchwsnotes as N  # noqa: E402
import build_decbatchnotes as B  # noqa: E402
from build_batchlostlines import whole  # noqa: E402
from live_now import live  # noqa: E402

ORDER = ["decbatchtabletextc", "decbatchtabletextd", "decbatchtabletexte", "decbatchemptytitles"]
BOOKS = {"zh-dec-b7091f99cd": None}  # id: the file it builds on (海国图志 has all its tables in decbatchtabletextc)
R = os.path.expanduser("~/Ghemotoc/dec-raw/")


def fullest(url):
    m = re.match(r"https://([^/]+)/w/index.php\?oldid=(\d+)", url); best = None
    for p in glob.glob(R + "spaces/wsindex*.tsv"):
        for l in open(p):
            h, r, f, t = l.rstrip("\n").split("\t", 3)
            if (h, r) == m.groups():
                c = R + N.DIRS[os.path.basename(p)] + "/" + f
                if os.path.exists(c):
                    n = len(json.load(open(c)).get("subpages") or [])
                    if best is None or n > best[0]: best = (n, c)
    return best and best[1]


def check_order(allow_before):
    loaded = [l.split()[0] for l in open(R + "logs/loaded-packs.txt") if l.strip()]
    if "decbatchtabletextc" in loaded: return
    if not allow_before: raise SystemExit("decbatchtabletextc is not loaded: load c, d, e, emptytitles in that order")


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    check_order("--before-c-is-loaded" in sys.argv)
    out_file, show_path = args; show = open(show_path, "w", encoding="utf-8")
    N.cached = fullest; T.N.cached = fullest
    L = live(list(BOOKS)); out = []
    for rid, pack in BOOKS.items():
        o = L[rid]; assert not o["gone"] and not o["row"].get("hidden_in_countries"), rid
        T.SEP = "、"
        base = None
        if pack:
            base = next(json.loads(l)["chapters"] for l in gzip.open(T.PACKS + f"/works-{pack}.jsonl.gz", "rt", encoding="utf-8")
                        if json.loads(l).get("id") == rid)
        ch, n = T.book(rid, o, base, None, show)
        print(rid, n, "tables", [len(c["body"]) for c in (base or o["chapters"])], "→", [len(c["body"]) for c in ch or []], file=sys.stderr)
        if ch and n:
            had = {p for c in (base or o["chapters"]) for p in c["body"].split("\n\n")}
            for c in ch:  # the source's note marks («[2]») in the added tables go: the book keeps none of them
                c["body"] = "\n\n".join(p if p in had else re.sub(r"\[\d+\]", "", p) for p in c["body"].split("\n\n"))
            assert all(len(c["body"]) <= 100000 for c in ch), rid
            out.append(whole({**o, "chapters": base} if base else o, ch))
    with gzip.open(out_file, "wt", encoding="utf-8") as fh:
        for r in out: fh.write(json.dumps(r, ensure_ascii=False) + "\n")
    print(len(out), "rows", file=sys.stderr)


if __name__ == "__main__":
    main()
