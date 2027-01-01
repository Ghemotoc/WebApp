"""decbatchspaces (the coordinator, 1 Jan 2027): the space before a comma or a full stop goes, in the es, ro,
pt, ru and fr books that have 10 or more of them. Only the space goes: a word (or a closing quote, bracket or
*) then spaces then "," or a "." that is not part of "..." or of a row of spaced dots. French keeps its space
before ; : ? ! and inside « » (those are not touched). The speaker marks of Spanish plays ("JULIÁN .-") are a
print convention and stay. Each place is compared with the book's source first (the cached Wikisource page,
~/Ghemotoc/dec-raw/spaces/compare.py): only where the source also has nothing but spaces between the word and
the sign does the space go; where the source has a note mark there the book is on the list of lost words and
keeps its spaces; places not found in the source stay. Patch rows only: no chapter text, every change at most 30 characters, md5 before
and after. argv: counts.tsv out.jsonl.gz review.tsv"""
import csv, gzip, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from live_now import live  # noqa: E402
from patch_rows import as_stored, md5  # noqa: E402

SP = re.compile(r"(?<=[\w»\"”’)\]*])[ \u00a0]+(?=,|\.(?![ \u00a0]?\.)(?!\w))")
SPEAKER = re.compile(r"\.-")
LANGS = {"es", "ro", "pt", "ru", "fr"}
MIN = 10


SRC = {}
W = re.compile(r"\w+")


def checked(text, m, src):
    """'space' when the source has only spaces between the three words before and the sign."""
    before = W.findall(re.sub(r"[*_\\]", "", text[max(0, m.start() - 80):m.start()]))[-3:]; sign = text[m.end()]
    after = W.findall(re.sub(r"[*_\\]", "", text[m.end() + 1:m.end() + 80]))[:2]
    if len(before) < 2: return "unfound"
    rx = r"\W+".join(map(re.escape, before)) + r"(?P<gap>[^\w]*?|.{0,60}?)" + re.escape(sign) + r"\W*" + r"\W+".join(map(re.escape, after))
    f = re.search(rx, src, re.I)
    if not f: return "unfound"
    return "lost" if re.search(r"\w", f.group("gap")) else "space"


def fixed(text, src, where=None):
    out, n, at = [], 0, 0
    for m in SP.finditer(text):
        if SPEAKER.match(text, m.end()): continue
        if checked(text, m, src) != "space": continue
        out.append(text[at:m.start()]); at = m.end(); n += 1
        if where is not None: where.append([m.start(), m.group(), ""])
    out.append(text[at:])
    return "".join(out), n


def main():
    counts, out_file, review = sys.argv[1:4]
    sys.argv = [sys.argv[0], "/dev/null", "/dev/null"]
    C = "/Users/robert-marianstanescu/Ghemotoc/dec-raw/spaces/"
    g = {}; exec(open(C + "compare.py").read().split("rows = [l.rstrip")[0], g)
    summary = {}
    for l in open(C + "compare-summary.txt"):
        i, d = l.split(" ", 1); summary[i] = eval(d)
    ids = [i for i, d in summary.items() if d["lost"] == 0 and d["space"] >= MIN]
    urls = {l.split("\t")[0]: l.split("\t")[1] for l in open(C + "sources.tsv")}
    L = live(ids); rows, rev = [], []
    for i in ids:
        o = L[i]; row = dict(o["row"], chapters=o["chapters"])
        assert not o["gone"] and (row.get("language") or "").split(";")[0].split(",")[0].strip() in LANGS, i
        if row.get("hidden_in_countries"): continue  # protected somewhere: not in the public repository
        mm = re.match(r"https://([^/]+)/w/index.php\?oldid=(\d+)", urls[i])
        src = g["plain"](g["text_of"](g["idx"][(mm.group(1), mm.group(2))], set()))
        new, total = {}, 0
        for k, c in enumerate(o["chapters"], 1):
            body = as_stored(c["body"], row.get("language"))
            b, n = fixed(body, src)
            if n:
                new[k] = b; total += n
                for m in SP.finditer(body):
                    if not SPEAKER.match(body, m.end()) and checked(body, m, src) == "space":
                        rev.append([i, k, repr(body[max(0, m.start() - 30):m.end() + 10])])
        if total < MIN: continue
        # check: only spaces went, nothing else
        for k, b in new.items():
            a = as_stored(o["chapters"][k - 1]["body"], row.get("language"))
            assert a.replace(" ", "").replace("\u00a0", "") == b.replace(" ", "").replace("\u00a0", ""), (i, k)
        # the changes are the spaces themselves, in the live text's own positions (no diff, so no word moves)
        entries = []
        for k, b in sorted(new.items()):
            a = as_stored(o["chapters"][k - 1]["body"], row.get("language")); ch = []
            assert fixed(a, src, ch)[0] == b
            t = a
            for pos, old, nw in sorted(ch, reverse=True): t = t[:pos] + nw + t[pos + len(old):]
            assert t == b
            entries.append({"position": k, "before_md5": md5(a), "after_md5": md5(b), "changes": ch})
        finding = {key: row[key] for key in ("id", "title", "author", "language", "source_url", "translator_name") if row.get(key)}
        r = dict(finding, patch=entries, chapters=[]); rows.append(r)
        print(f"{i}\t{row.get('language')}\t{total} spaces in {len(new)} chapters")
    with gzip.open(out_file, "wt", encoding="utf-8") as fh:
        for r in rows: fh.write(json.dumps(r, ensure_ascii=False) + "\n")
    csv.writer(open(review, "w"), delimiter="\t").writerows([["id", "chapter", "before"]] + rev)
    print(len(rows), "books,", sum(len(e["changes"]) for r in rows for e in r["patch"]), "changes")


if __name__ == "__main__":
    main()
