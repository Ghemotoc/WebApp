"""decbatchsubpages (the coordinator, 2 Jan 2027): pages of a book's source that our text leaves out go in.

A page goes where the source puts it: inside the part that holds its place, or, for a chapter with no part of its
own, at the end of the part before (at the start of the next part if that would pass 99,000 characters). An
author's preface goes at the front of part 1. Only pages read as the same edition and the book's own text.
Builds on the live text; stops if a book stands in another file still waiting to load.
argv: out.jsonl.gz show.txt"""
import glob, gzip, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from build_batchlostlines import whole  # noqa: E402
from live_now import live  # noqa: E402

R = os.path.expanduser("~/Ghemotoc/dec-raw/")
sys.path.insert(0, R + "subpages")
from conv import units  # noqa: E402
PACKS = os.path.join(HERE, "..", "..", "..", "content", "classics", "bulk-2026-11")
WAITING = ["decbatchemptytitles"]
MAX = 99000

# id: (page, part number, where: "end" | "front" | "before:<heading>", new part title or None, heading to add or None)
BOOKS = {
    "zh-dec-ff341fe9a1": ("官場現形記/58", 57, "end", "57 – 58", "### 58"),
    "ro-dec-letopisetul-tarii-moldovei": ("Letopisețul Țării Moldovei/Capitolul XVIII", 19, "end",
                                          "Capitolul XVII – Capitolul XVIII", "### Capitolul XVIII"),
    "zh-dec-selected-works-89-efc11c38": ("春秋左傳正義/卷23", 25, "end", "卷 22 – 卷 23", "### 卷 23"),
    "zh-dec-selected-works-432-4776e75a": ("智囊/00", 1, "front", "00 – 01", None),
    "it-dec-corano-calza": ("Corano/Capitolo LXXXVIII", 88, "end", "Capitolo LXXXVII – Capitolo LXXXVIII", None),
    "or-dec-5f9cd8fb5b": ("କିଶୋରଚନ୍ଦ୍ରାନନ୍ଦ ଚମ୍ପୂ/ବ (ଅନ୍ତସ୍ଥ) ଚମ୍ପୂ", 1, "before:### ଶ ଚମ୍ପୂ", None,
                          "### ବ (ଅନ୍ତସ୍ଥ) ଚମ୍ପୂ"),
}
# Headings at a page's end with nothing under them (the wiki's further-reading and notes boxes)
TAIL = {"### ଅଧିକ ପଠନ", "### Note"}


def pages():
    P = {}
    for f in glob.glob(R + "job2/ptext/*.json"):
        c = json.load(open(f, encoding="utf-8")); P[c["title"]] = c
    return P


def text(page, title):
    u = units(page["html"]); name = title.split("/")[-1]
    if u and u[0][0] == "h" and u[0][1] == name: u = u[1:]
    ps = [("### " + t) if k == "h" else t for k, t in u]
    while ps and ps[-1] in TAIL: ps.pop()
    out = []
    for p in ps:
        if title.startswith("官場"): p = re.sub(r"\s*〈（[^〉]*）〉", "", p)  # five glosses of the wiki's, not the novel's
        p = re.sub(r"〈[（(](.*?)）〉", r"（\1）", p)          # the wiki's small-note marks, as in the book's other parts
        p = re.sub(r"^(\d+)\. ", r"\1\\.  ", p)          # a verse number, not a list
        out.append(p)
    assert all("〈" not in p and "{{" not in p for p in out), title
    return "\n\n".join(out)


def waiting_ids():
    s = set()
    for p in WAITING:
        for l in gzip.open(os.path.join(PACKS, f"works-{p}.jsonl.gz"), "rt", encoding="utf-8"):
            s.add(json.loads(l)["id"])
    return s


def main():
    out_file, show_path = sys.argv[1:3]; show = open(show_path, "w", encoding="utf-8")
    clash = waiting_ids() & set(BOOKS); assert not clash, clash
    P = pages(); L = live(list(BOOKS)); out = []
    for rid, (title, n, where, new_title, head) in BOOKS.items():
        o = L[rid]; assert not o["gone"] and not o["row"].get("hidden_in_countries"), rid
        base = o["chapters"]; new = [dict(c) for c in base]; c = new[n - 1]
        add = text(P[title], title)
        if head: add = head + "\n\n" + add
        body = c["body"]
        for s in [q for q in sorted(add.split("\n\n"), key=len)[-3:] if len(q) > 40]: assert s not in body, (rid, s[:40])  # not there already
        if where == "end": body = body.rstrip("\n") + "\n\n" + add
        elif where == "front": body = add + "\n\n" + body
        else:
            h = where.split(":", 1)[1]; i = body.index(h); assert body.count(h) == 1, rid
            body = body[:i] + add + "\n\n" + body[i:]
        assert len(body) <= MAX, (rid, len(body))
        print(f"{rid} | part {n} «{c['title']}»{' → «' + new_title + '»' if new_title else ''} | {where} | "
              f"{len(c['body'])} → {len(body)} characters | page {title}", file=show)
        c["body"] = body
        if new_title: c["title"] = new_title
        out.append(whole({**o, "chapters": base}, new))
    with gzip.open(out_file, "wt", encoding="utf-8") as fh:
        for r in out: fh.write(json.dumps(r, ensure_ascii=False) + "\n")
    print(len(out), "rows", file=sys.stderr)


if __name__ == "__main__":
    main()
