"""decbatchtabletext (the coordinator, 2 Jan 2027): book text that the Wikisource page lays out as a table and the
live book lacks. Each repair only adds text; every live word stays, in its order.
- 説文解字 (zh, oldid 8738930): volume 1 gives its first eleven sections (一 to 屮) as tables, and the live book
  starts at 艸. Each table row goes in as a paragraph in the layout of the rest of the book, "字：釋文。": a head
  word with the text of its fourth cell, a variant row with its variant and its text. As in the other fourteen
  volumes of the live book, the later notes in angle brackets (〈…〉: readings and the notes of Xu Xuan and Xu Kai)
  stay out, and so do the section titles and the eighteen characters that Xu Xuan added (新附), which the
  other volumes of the page leave out.
- স্পেনীয় মুসলমান সভ্যতা (bn): the author's preface, নিবেদন, with his signature, goes before chapter 1.
- পাপৰি (as): the place and date of the dedication, left of the brace, go back before it.
argv: out.jsonl.gz [--show]"""
import gzip, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import build_decbatchnotes as B  # noqa: E402
import build_decbatchwsnotes as N  # noqa: E402
from build_batchlostlines import whole  # noqa: E402
from live_now import live  # noqa: E402
import lxml.html  # noqa: E402

SW, BN, AS = "zh-dec-3a377fdd9e", "bn-dec-ddea41c44c", "as-dec-bcd0dd55d0"
SECTIONS = ["一部", "丄部", "示部", "三部", "王部", "玉部", "𤤴部", "气部", "士部", "丨部", "屮部"]


def text(el): return re.sub(r"\s+", "", el.text_content())


def later(s):
    while re.search(r"〈[^〈〉]*〉", s): s = re.sub(r"〈[^〈〉]*〉", "", s)
    assert "〈" not in s and "〉" not in s, s
    return s


def pages(o): return N.sub_html(json.load(open(N.cached(o["row"]["source_url"]), encoding="utf-8")))


def shuowen(o):
    root = lxml.html.fromstring(pages(o)[1])  # 說文解字/01
    tables = [t for t in root.iter("table") if "wikitable" in (t.get("class") or "")]
    heads = []
    for t in tables:
        h = t.getprevious()
        while h is not None and not h.tag.startswith("div"): h = h.getprevious()
        heads.append(text(h.find(".//h2")))
    assert heads == SECTIONS, heads
    paras, added_later = [], []
    for t in tables:
        for tr in t.iter("tr"):
            c = [x for x in tr if x.tag in ("td", "th")]
            if len(c) == 5 and "新附" in text(c[4]):  # added by Xu Xuan in 986: stays out, as in the other volumes
                assert not later(text(c[3])), text(c[3]); added_later.append(text(c[0])); continue
            if len(c) == 5: word, gloss = text(c[0]), later(text(c[3]))
            elif len(c) == 3: word, gloss = text(c[1]), later(text(c[2]))
            else: raise SystemExit(f"STOP: a row of {len(c)} cells")
            assert word and gloss, (word, gloss)
            paras.append(f"{word}：{gloss}")
    ch = [dict(c) for c in o["chapters"]]
    assert ch[0]["title"] == "01" and ch[0]["body"].startswith("艸（）：百芔也。"), ch[0]["body"][:20]
    assert "惟初太始" not in "".join(c["body"] for c in ch)
    ch[0]["body"] = "\n\n".join(paras) + "\n\n" + ch[0]["body"]
    print(f"{SW}: {len(added_later)} characters added by Xu Xuan stay out: {''.join(added_later)}")
    return ch, paras


def preface(o):
    root = lxml.html.fromstring(pages(o)[0])
    ps = [re.sub(r"\s+", " ", p.text_content()).strip() for p in root.iter("p")]
    a = ps.index("নিবেদন।"); z = ps.index("১লা বৈশাখ, সন ১৩২৩ সাল।")
    body = [p for p in ps[a + 1:z + 1] if p and p != "}"]
    assert body[-2:] == ["সৈয়দ সিরাজী।", "১লা বৈশাখ, সন ১৩২৩ সাল।"], body[-3:]
    sign = "বাণীকুঞ্জ,  \nসিরাজগঞ্জ।"
    block = ["### নিবেদন।"] + body[:-2] + [sign, "সৈয়দ সিরাজী।  \n১লা বৈশাখ, সন ১৩২৩ সাল।"]
    ch = [dict(c) for c in o["chapters"]]
    assert ch[0]["title"] == "প্রথম অধ্যায়" and "দরিদ্রতা-নিবন্ধন" not in "".join(c["body"] for c in ch)
    b = ch[0]["body"]; lead = "\ufeff\n\n"; assert b.startswith(lead)
    ch[0]["body"] = lead + "\n\n".join(block) + "\n\n" + b[len(lead):]
    return ch, block


def dedication(o):
    root = lxml.html.fromstring(pages(o)[0])
    t = [t for t in root.iter("table") if "যোৰহাট। ১৮৫৬ শক।" in re.sub(r"\s+", " ", t.text_content())]
    assert len(t) == 1
    cell = [re.sub(r"\s+", " ", x.text_content()).strip() for x in t[0].iter("td")][0]
    assert cell == "যোৰহাট। ১৮৫৬ শক।", cell
    ch = [dict(c) for c in o["chapters"]]
    at = "সৌৰভতো নায়েই।\n\n}\n\nতোৰ—"; b = ch[0]["body"]; assert b.count(at) == 1
    add = "যোৰহাট।  \n১৮৫৬ শক।"
    ch[0]["body"] = b.replace(at, "সৌৰভতো নায়েই।\n\n" + add + "\n\n}\n\nতোৰ—")
    return ch, [add]


def main():
    out_file = sys.argv[1]; L = live([SW, BN, AS]); rows = []
    for rid, fn in ((SW, shuowen), (BN, preface), (AS, dedication)):
        o = L[rid]; assert not o["gone"], rid
        ch, added = fn(o)
        B.check(o, ch, [w for p in added for w in B.tok(p)])
        rows.append(whole(o, ch))
        print(f"{rid}: {len(added)} paragraphs added, {sum(len(p) for p in added)} signs")
        if "--show" in sys.argv:
            for p in added[:6] + (["…"] + added[-3:] if len(added) > 9 else added[6:]): print("   ", p[:160].replace("\n", " / "))
    with gzip.open(out_file, "wt", encoding="utf-8") as fh:
        for r in rows: fh.write(json.dumps(r, ensure_ascii=False) + "\n")
    print(len(rows), "rows")


if __name__ == "__main__":
    main()
