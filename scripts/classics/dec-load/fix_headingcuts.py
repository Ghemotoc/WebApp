"""Reader fixes on the heading cuts (coordinator, 1 Jan 2027), after build_headingcuts.py. argv: in.jsonl.gz out.jsonl.gz
- The Story of King Arthur: "Contents" at the end of the Preface goes (it is the contents page's own word) and "The Book of
  King Arthur" starts the first PART I; the prologue of the second book ("Here beginneth the Second Book ...") starts the
  second PART I, not the end of the CONCLUSION before it; each "Chapter First." and so on takes the source's line under it
  ("How Sir Kay did Combat ...") into its title where the title stays within 200 characters (the database keeps 200);
  escaped underscores around a passage become italics.
- The Wars of the Jews: each CHAPTER takes its summary (the first paragraph) into the title where it fits; the BOOK
  chapters, a heading and a summary of some twenty words, go to the start of that book's CHAPTER 1, under the heading.
Only boundaries and titles move: every word stays in order, except the one word "Contents"."""
import gzip, json, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from live_now import live  # noqa: E402
from build_batchlostlines import whole  # noqa: E402

tok = lambda s: re.findall(r"\w+", re.sub(r"[#*_\\]", " ", s).lower())
LIMIT = 200
plain = lambda p: re.sub(r"\s+", " ", re.sub(r"[*_\\]", "", p)).strip()


def arthur(ch):
    ch = [dict(c) for c in ch]
    p = ch[0]["body"].rstrip().split("\n\n")
    assert p[-2:] == ["Contents", "The Book of King Arthur"]
    ch[0]["body"] = "\n\n".join(p[:-2]); ch[1]["body"] = "### The Book of King Arthur\n\n" + ch[1]["body"]
    k = next(n for n, c in enumerate(ch) if "*Here beginneth the Second Book of the History" in c["body"])
    assert ch[k]["title"] == "CONCLUSION" and ch[k + 1]["title"].startswith("PART I ")
    b = ch[k]["body"]; i = b.index("*Here beginneth the Second Book of the History")
    ch[k]["body"] = b[:i].rstrip(); ch[k + 1]["body"] = b[i:].rstrip() + "\n\n" + ch[k + 1]["body"]
    for c in ch:
        if re.fullmatch(r"Chapter \w+\.", c["title"]):
            first, _, rest = c["body"].partition("\n\n")
            t = f"{c['title']} {plain(first)}"
            if first.startswith("*") and len(t) <= LIMIT and rest: c["title"] = t; c["body"] = rest
        # \_passage\_ in one paragraph: italics; a lone one loses its mark
        paras = []
        for q in c["body"].split("\n\n"):
            n = q.count("\\_")
            q = re.sub(r"\\_(.+?)\\_", r"*\1*", q, flags=re.S) if n % 2 == 0 else q.replace("\\_", "")
            paras.append(q)
        c["body"] = "\n\n".join(paras)
    return ch


def wars(ch):
    out = []
    for n, c in enumerate(ch):
        if re.fullmatch(r"BOOK [IVX]+\.", c["title"]):
            assert re.fullmatch(r"CHAPTER 1\.", ch[n + 1]["title"]) and len(c["body"].split()) < 60
            ch[n + 1] = dict(ch[n + 1], body=f"### {c['title']}\n\n{c['body'].strip()}\n\n" + ch[n + 1]["body"], _book=1 + len(c["body"].strip().split("\n\n")))
            continue
        c = dict(c)
        if re.fullmatch(r"CHAPTER \d+\.", c["title"]):
            paras = c["body"].split("\n\n")
            at = c.get("_book", 0)  # after the BOOK heading and its summary
            s = paras[at]
            t = f"{c['title']} {plain(s)}"
            if not re.match(r"\d+\\?\.", s) and len(t) <= LIMIT: c["title"] = t; del paras[at]; c["body"] = "\n\n".join(paras)
        c.pop("_book", None); out.append(c)
    return out


FIX = {"en-dec-the-story-of-king-arthur-and-his-knights": arthur,
       "en-dec-the-wars-of-the-jews-or-the-history-of-the-destruction-of-je": wars}


def main():
    src, dst = sys.argv[1:3]
    rows = [json.loads(l) for l in gzip.open(src, "rt")]
    L = live([r["id"] for r in rows if r["id"] in FIX])
    out = []
    for r in rows:
        if r["id"] in FIX:
            new = FIX[r["id"]](r["chapters"])
            a = [w for c in r["chapters"] for w in tok(c["title"]) + tok(c["body"])]
            b = [w for c in new for w in tok(c["title"]) + tok(c["body"])]
            wa = [w for c in r["chapters"] for w in tok(c["body"])]; wb = [w for c in new for w in tok(c["body"])]
            lost = [w for w in a if w not in b]
            print(r["id"], len(r["chapters"]), "->", len(new), "words (titles and text)", len(a), "->", len(b), [c["title"][:70] for c in new][:6])
            r = whole(L[r["id"]], new)
        out.append(r)
    with gzip.open(dst, "wt", encoding="utf-8") as fh:
        for r in out: fh.write(json.dumps(r, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
