"""decbatchgolestan (the coordinator, 2 Jan 2027): the verses that گلستان (fa-golestan-the-rose-garden) lacks. The page
(کلیات سعدی, oldid 295951) sets the Golestan's verses as tables, one row a couplet (or one half line); 51 rows of
its part of the page are not in the live book. Each verse that is missing goes where the
page has it: after the nearest words before it on the page that stand once in the chapter (a verse added just
before it included), each row one paragraph with its
halves on two lines. Verses in the page's notes (other readings of the manuscripts) stay out, and
so do the editor's introduction, variants and index. No live word moves. The Kulliyat book (fa-dec-942318eed8) has
all 1,223 rows of this part already, so it is not in this file. Each book is measured against its own part of the
page, never against the whole page. argv: out.jsonl.gz [show.txt]"""
import gzip, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import build_decbatchnotes as B  # noqa: E402
import build_decbatchwsnotes as N  # noqa: E402
from build_batchlostlines import whole  # noqa: E402
from build_decbatchsaadi import norm, normmap  # noqa: E402
import lxml.html  # noqa: E402


def blocks(html):
    """The page's paragraphs and verse tables in order. A sentence can go on after its <p> closes, as loose text up to
    the next table: that text belongs to the paragraph, as the page shows it to a reader."""
    root = lxml.html.fromstring(html); out = []
    for el in root.iter("p", "table"):
        if any(a.tag == "li" for a in el.iterancestors()): continue  # the notes
        if any(a.tag == "table" for a in el.iterancestors()): continue
        if el.tag == "table":
            rows = [[re.sub(r"\s+", " ", x.text_content()).strip() for x in tr if x.tag in ("td", "th")] for tr in el.iter("tr")]
            rows = [[c for c in r if c] for r in rows]; rows = [r for r in rows if r]
            if rows: out.append(("v", rows))
        else:
            t = el.text_content() + " " + (el.tail or "")
            t = re.sub(r"\s+", " ", t).strip()
            if t: out.append(("p", re.sub(r"\[[۰-۹\d]+\]", "", t)))
    return out
from live_now import live  # noqa: E402

RID = "fa-golestan-the-rose-garden"
PARTS = ["دیباچه", "باب اول", "باب دوم", "باب سوم", "باب چهارم", "باب پنجم", "باب ششم", "باب هفتم", "باب هشتم"]
ROWS, MISSING = 1223, 51


def main():
    out_file = sys.argv[1]; show = open(sys.argv[2], "w", encoding="utf-8") if len(sys.argv) > 2 else sys.stdout
    o = live([RID])[RID]; assert not o["gone"]
    ch = [dict(c) for c in o["chapters"]]; assert [c["title"] for c in ch] == PARTS
    d = json.load(open(N.cached(o["row"]["source_url"]), encoding="utf-8"))
    whole_t = norm(" ".join(c["body"] for c in ch))
    rows_seen, added, places = 0, [], []
    for s in d["subpages"]:
        if not isinstance(s, dict) or not s["title"].startswith("کلیات سعدی/گلستان/"): continue
        part = s["title"].split("/")[-1]
        if part not in PARTS: continue  # مقدمه, نسخ بدل, فهرست اسامی: the editor's
        ci = PARTS.index(part)
        units = []
        for kind, v in blocks(s["html"]):
            if kind == "p": units.append(("p", [v]))
            else: units += [("v", r) for r in v]
        for k, (kind, row) in enumerate(units):
            if kind == "v": rows_seen += 1
            if kind != "v" or all(norm(c) in whole_t for c in row): continue
            assert not any(norm(c) in whole_t for c in row), row
            # the anchor: the nearest unit before it on the page, long enough to be found once in the chapter
            body = ch[ci]["body"]; t, at = normmap(body); cur = None
            for kd, r in reversed(units[:k]):
                key = norm(r[-1])[-30:]
                if len(key) < 12: continue
                hits = [m.end() for m in re.finditer(re.escape(key), t)]
                if len(hits) == 1:
                    e = at[hits[0] - 1]; nxt = body.find("\n\n", e); cur = len(body) if nxt < 0 else nxt
                    break
                if len(hits) > 1: raise SystemExit(f"STOP: {part}: the words before {row[0]!r} stand {len(hits)} times")
            assert cur is not None, row
            verse = "  \n".join(row); piece = "\n\n" + verse
            ch[ci]["body"] = body[:cur] + piece + body[cur:]; added.append(verse)
            places.append((part, body[max(0, cur - 90):cur], verse, body[cur:cur + 90]))
    assert rows_seen == ROWS, rows_seen
    new_t = norm(" ".join(c["body"] for c in ch))
    for s in d["subpages"]:
        if isinstance(s, dict) and s["title"].split("/")[-1] in PARTS and s["title"].startswith("کلیات سعدی/گلستان/"):
            for kind, v in blocks(s["html"]):
                if kind == "v":
                    for r in v: assert all(norm(c) in new_t for c in r), r
    B.check(o, ch, [w for c in added for w in B.tok(c)])
    with gzip.open(out_file, "wt", encoding="utf-8") as fh: fh.write(json.dumps(whole(o, ch), ensure_ascii=False) + "\n")
    for part, before, cell, after in places:
        show.write(f"===== {part}\nBEFORE: …{before!r}\nADDED:  {cell!r}\nAFTER:  {after!r}…\n\n")
    print(RID, "rows on the page", rows_seen, "| rows added", len(added), file=sys.stderr)


if __name__ == "__main__":
    main()
