"""decbatchsaadi (the coordinator, 2 Jan 2027): the couplets that رسائل سعدی (fa-saadi-treatises) lacks. The page
(کلیات سعدی, oldid 295951) sets each couplet in the text of the treatises as a table of two halves; nine of them are
not in the live book. Each goes at its place: after the words of the page that stand before it, as a paragraph of
its own with its two halves on two lines, as the book's other couplets are. Couplets in the page's notes (other
readings of the manuscripts) stay out. No live word moves. argv: out.jsonl.gz [show.txt]"""
import gzip, json, os, re, sys, unicodedata
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import build_decbatchnotes as B  # noqa: E402
import build_decbatchwsnotes as N  # noqa: E402
from build_batchlostlines import whole  # noqa: E402
from live_now import live  # noqa: E402
import lxml.html  # noqa: E402

RID = "fa-saadi-treatises"
PARTS = {"رساله نصیحةالملوک": 0, "رساله عقل و عشق": 1, "رساله انکیانو": 2, "مجالس پنجگانه": 3}


def norm(s):
    s = re.sub(r"\\?\[[^\]]{1,8}\\?\]", "", s)
    s = re.sub(r"[\W_\u064b-\u065f\u0670\u200c\u200d\d۰-۹]", "", unicodedata.normalize("NFKC", s))
    return s.replace("ي", "ی").replace("ك", "ک")


def normmap(body):
    """The normalised text of a body, and for each of its signs the index in the body just after it."""
    out, at = [], []
    for i, ch in enumerate(body):
        n = norm(ch) if ch not in "\\[]" else ""
        for x in n: out.append(x); at.append(i + 1)
    return "".join(out), at


def blocks(html):
    root = lxml.html.fromstring(html); out = []
    for el in root.iter("p", "table"):
        if any(a.tag == "li" for a in el.iterancestors()): continue  # the notes
        if any(a.tag == "table" for a in el.iterancestors()): continue
        if el.tag == "table":
            rows = [[re.sub(r"\s+", " ", x.text_content()).strip() for x in tr if x.tag in ("td", "th")] for tr in el.iter("tr")]
            rows = [[c for c in r if c] for r in rows]; rows = [r for r in rows if r]
            if rows: out.append(("v", rows))
        else:
            t = re.sub(r"\s+", " ", el.text_content()).strip()
            if t: out.append(("p", re.sub(r"\[[۰-۹\d]+\]", "", t)))
    return out


def main():
    out_file = sys.argv[1]; show = open(sys.argv[2], "w", encoding="utf-8") if len(sys.argv) > 2 else None
    o = live([RID])[RID]; assert not o["gone"]
    ch = [dict(c) for c in o["chapters"]]
    d = json.load(open(N.cached(o["row"]["source_url"]), encoding="utf-8"))
    added, done = [], []
    for s in d["subpages"]:
        if not isinstance(s, dict): continue
        part = s["title"].split("/")[-1]
        if part not in PARTS: continue
        ci = PARTS[part]; assert ch[ci]["title"] == part, (ch[ci]["title"], part)
        bl = blocks(s["html"])
        for k, (kind, rows) in enumerate(bl):
            if kind != "v": continue
            for r in rows:
                assert len(r) == 2, r
                whole_t, _ = normmap(ch[ci]["body"])
                if norm(r[0]) in whole_t and norm(r[1]) in whole_t: continue
                prev = next(b[1] for b in reversed(bl[:k]) if b[0] == "p")
                tail = norm(prev)[-40:]
                body = ch[ci]["body"]; t, at = normmap(body)
                assert t.count(tail) == 1, (part, prev[-60:])
                end = at[t.index(tail) + len(tail) - 1]
                while end < len(body) and body[end] in ".،؛:!?؟)»”\\]٫ ": end += 1
                verse = f"{r[0]}  \n{r[1]}"
                cut = end; before = body[max(0, cut - 120):cut]
                if cut == len(body) or body[cut:cut + 2] == "\n\n": piece = "\n\n" + verse
                else: piece = "\n\n" + verse + "\n\n"  # the couplet stands inside a live paragraph
                rest = body[cut:] if piece.endswith(verse) else body[cut:].lstrip(" ")
                ch[ci]["body"] = body[:cut].rstrip(" ") + piece + rest
                lead = "\n\n"
                added.append(verse); done.append((part, before, verse, ch[ci]["body"][cut + len(lead) + len(verse):][:120]))
    assert len(added) == 9, len(added)
    B.check(o, ch, [w for v in added for w in B.tok(v)])
    with gzip.open(out_file, "wt", encoding="utf-8") as fh: fh.write(json.dumps(whole(o, ch), ensure_ascii=False) + "\n")
    for part, before, verse, after in done:
        line = f"===== {part}\nBEFORE: …{before!r}\nADDED:  {verse!r}\nAFTER:  {after!r}…\n"
        print(line) if not show else show.write(line + "\n")
    print(RID, len(added), "couplets added")


if __name__ == "__main__":
    main()
