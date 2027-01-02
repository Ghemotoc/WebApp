"""decbatchkulliyat (the coordinator, 2 Jan 2027): کلیات سعدی (fa-dec-942318eed8), the editor's matter out and the
Mava'iz poems in. The page (کلیات سعدی, oldid 295951) lists the Mava'iz poems on section pages, as subpages (some
linked under a wrong path); the import read only the section pages, so the book has the section headings and no
poems under them. The editor's introductions, life of Saadi, variants, revisions, errata, glossaries, indexes and
descriptions go; everything else of the live book stays character for character. So that every part keeps its
address, the Persian qasidas take the place of part 19 (the Bustan's glossary and contents and the Ghazaliyat
introduction, all of them the editor's), and the other sections follow as new parts at the end, each under its
heading as on the page. Each poem has its page title as a heading, as in fa-saadi-ghazals; a couplet is one paragraph,
its halves on two lines. The editor's source marks and his notes stay out. The Arabic qasida the book already has
among «ابیات ساقط» stays there only. argv: out.jsonl.gz [show.txt]; the poem pages fetched on 2 Jan 2027 are read
from ~/Ghemotoc/dec-raw/golestan."""
import gzip, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import build_decbatchnotes as B  # noqa: E402
import build_decbatchwsnotes as N  # noqa: E402
from build_batchlostlines import whole  # noqa: E402
from live_now import live  # noqa: E402
import lxml.html  # noqa: E402

RID = "fa-dec-942318eed8"
RAW = os.path.expanduser("~/Ghemotoc/dec-raw/golestan")
LIMIT = 99000
CUT = {  # part: the headings whose blocks go (each block runs to the next heading)
    4: ["### گلستان, مقدمه"],
    10: ["### نسخ بدل", "### فهرست اسامی"],
    11: ["### بوستان, مقدمه"],
    21: ["### غزلیات, تجدید نظر", "### شرح بعضی لغات", "### غزلیات, نام‌های خاص"],
    22: ["### غزلیات, غلطنامه", "### مواعظ, مقدمه", "### شرح حال سعدی", "### قصاید فارسی", "### مراثی",
         "### مواعظ, غزلیات"],
    24: ["### مثنویات", "### مواعظ, تجدید نظر", "### معنی بعضی از لغات", "### مواعظ, نام‌های خاص", "### مواعظ, غلطنامه"],
}
CUT_LINES = {24: ["\\*\\*\\* جای این ابیات در قصاید و قطعات عربیست:"]}
TITLES = {
    4: "گلستان, دیباچه", 10: "گلستان, باب هشتم", 11: "بنام خداوند جان آفرین – شنیدم که در وقت نزع روان",
    19: "مواعظ, قصاید فارسی", 21: "غزلیات, رباعیات – غزلیات, مفردات", 22: "مثلثات",
    24: "مواعظ, رباعیات – مواعظ, ابیات ساقط",
}
OLD_TITLES = {
    4: "گلستان, مقدمه – گلستان, دیباچه", 10: "گلستان, باب هشتم – فهرست اسامی",
    11: "بوستان, مقدمه – شنیدم که در وقت نزع روان", 19: "لغات سخت – غزلیات, مقدمه",
    21: "غزلیات, رباعیات – غزلیات, نام‌های خاص", 22: "غزلیات, غلطنامه – مثلثات", 24: "مواعظ, رباعیات – مواعظ, غلطنامه",
}
# the new parts: (part, title, [(section heading, section page, [line under the heading])])
NEW = [
    (19, "مواعظ, قصاید فارسی", [("مواعظ, قصاید فارسی", "قصاید فارسی", [])]),
    (25, "مواعظ, مراثی – مواعظ, قصاید عربی", [("مواعظ, مراثی", "مراثی", []), ("مواعظ, قصاید عربی", "قصاید عربی", [])]),
    (26, "مواعظ, غزلیات", [("مواعظ, غزلیات", "غزلیات", [])]),
    (27, "مواعظ, مثنویات – مواعظ, ملحقات", [("مواعظ, مثنویات", "مثنویات", ["در پند و اخلاق"]), ("مواعظ, ملحقات", "ملحقات", [])]),
]
TWICE = "کلیات سعدی/مواعظ/الحمدالله رب العالمین علی"  # stands in part 24 among «ابیات ساقط»
BLURB = ("مقدمه‌های مصحح، شرح حال سعدی به قلم او، نسخه‌بدل‌ها، تجدید نظرها، غلط‌نامه‌ها، شرح لغات و فهرست نام‌ها "
         "در این کتاب نیامده است.")
MARK = re.compile(r"^[\s۰-۹0-9–\-،,.]*$")
# a source mark as a line of its own: the editor's number, a dash and one-letter sigla («۳۴ – ط، ق»)
SIGLA = re.compile(r"^[۰-۹0-9]*\s*[–\-]?\s*[\u0600-\u06FF](\s*[،,]\s*[\u0600-\u06FF])*$")
EDITOR_LINES = ["این غزل در تذکرهٔ «مرآت الخیال» امیر علیخان سودی بنام شیخ سعدی است:"]  # the editor's, in ملحقات


def clean(t):
    return re.sub(r"\s+", " ", t.replace("\u00a0", " ")).strip()


JOINED, ALONE = [], []


def poem(html):
    """A poem page's own text in order: [("p", line)] and [("v", couplet)], with the source marks it drops."""
    root = lxml.html.fromstring(html)
    for bad in root.xpath('//style|//*[contains(@class,"ws-noexport")]|//*[contains(@class,"mw-references")]'
                          '|//ol[contains(@class,"references")]|//sup[contains(@class,"reference")]|//*[contains(@class,"pagenum")]'):
        bad.drop_tree()
    out, marks = [], []
    for box in root.xpath('//*[contains(@class,"prp-pages-output")]'):
        for el in box.iter("p", "table", "h2", "h3", "h4", "dd"):
            if any(a.tag in ("table", "li") for a in el.iterancestors()): continue
            if el.tag == "table":
                run = []  # the page sets a couplet's halves on two centred rows (a poem's last couplet, a refrain)

                def flush():
                    for j in range(0, len(run) - 1, 2): out.append(("v", run[j] + "  \n" + run[j + 1])); JOINED.append(run[j])
                    if len(run) % 2: out.append(("v", run[-1])); ALONE.append(run[-1])
                    run.clear()
                for tr in el.iter("tr"):
                    beyt = [clean(x.text_content()) for x in tr.xpath('.//span[contains(@class,"beyt")]')]
                    centred = not beyt and [x for x in tr if x.tag == "td" and x.get("colspan") == "3" and "b" in (x.get("class") or "").split()]
                    if not beyt: beyt = [clean(x.text_content()) for x in tr if x.tag in ("td", "th")]
                    beyt = [x for x in beyt if x]
                    if centred and len(beyt) == 1: run.append(beyt[0]); continue
                    flush()
                    if beyt: out.append(("v", "  \n".join(beyt)))
                flush()
                continue
            t = clean(el.text_content())
            if not t: continue
            tips = "".join(x.text_content() for x in el.xpath('.//*[contains(@class,"wst-tooltip")]'))
            if tips and MARK.match(t.replace(clean(tips), "")) or MARK.match(t) or SIGLA.match(t) or t in EDITOR_LINES:
                marks.append(t); continue
            out.append(("p", t))
    return out, marks


def blocks(body):
    """The body's paragraphs, each with the heading block it stands in."""
    cur, out = None, []
    for p in body.split("\n\n"):
        if p.startswith("### "): cur = p
        out.append((cur, p))
    return out


def main():
    out_file = sys.argv[1]; show = open(sys.argv[2], "w", encoding="utf-8") if len(sys.argv) > 2 else sys.stdout
    o = live([RID])[RID]; assert not o["gone"] and not o["row"].get("hidden_in_countries"), RID
    old = o["chapters"]; assert len(old) == 24, len(old)
    for n, t in OLD_TITLES.items(): assert old[n - 1]["title"] == t, (n, old[n - 1]["title"])
    blurb = (o["row"].get("blurb") or "").strip(); assert blurb and BLURB not in blurb, blurb
    d = json.load(open(N.cached(o["row"]["source_url"]), encoding="utf-8"))
    subs = {}

    def walk(x):
        for s in x.get("subpages") or []:
            if isinstance(s, dict): subs[s["title"]] = s; walk(s)
    walk(d)
    pages = {}
    for f in ("raw/mavaez.json", "raw/mavaez2.json"): pages.update(json.load(open(os.path.join(RAW, f), encoding="utf-8")))
    order = {}  # section page: its poems in the page's order
    for f in ("kulliyat-missing.tsv", "kulliyat-missing2.tsv"):
        for line in open(os.path.join(RAW, f), encoding="utf-8"):
            parent, t = line.rstrip("\n").split("\t"); order.setdefault(parent.split("/")[-1], []).append(t)
    # the appendix's three groups, as its section page sets them
    groups, g = {}, None
    import urllib.parse
    root = lxml.html.fromstring(subs["کلیات سعدی/مواعظ/ملحقات"]["html"])
    for bad in root.xpath('//*[contains(@class,"ws-noexport")]'): bad.drop_tree()
    for el in root.iter("p", "a"):
        t = clean(el.text_content())
        if el.tag == "p" and re.match(r"^[۱-۹] – ", t): g = t
        elif el.tag == "a":
            href = el.get("href") or ""
            tt = urllib.parse.unquote(href).replace("/wiki/", "").replace("_", " ")
            if tt in order["ملحقات"]: groups[tt] = g
    assert len(groups) == len(order["ملحقات"]) and all(groups.values()), groups

    # 1. the cut: whole heading blocks and the lines named, nothing else
    new = [dict(c) for c in old]; gone = {}
    for n, heads in CUT.items():
        bl = blocks(old[n - 1]["body"]); hs = [h for h, _ in bl]
        for h in heads: assert hs.count(h) and h in [p for _, p in bl], (n, h)
        keep = [p for h, p in bl if h not in heads and p not in CUT_LINES.get(n, [])]
        for x in CUT_LINES.get(n, []): assert [p for _, p in bl].count(x) == 1, (n, x)
        gone[n] = len(old[n - 1]["body"]) - len("\n\n".join(keep))
        new[n - 1]["body"] = "\n\n".join(keep)
    for n, t in TITLES.items(): new[n - 1]["title"] = t
    gone[19] = len(old[18]["body"])
    for h, _ in blocks(old[18]["body"]):
        assert h in ("### لغات سخت", "### توضیح بعضی ابیات", "### فهرست باب‌ها", "### فهرست حکایت‌ها", "### غزلیات, مقدمه"), h

    # 2. the poems
    added, count, allmarks = [], {}, []
    parts = {}
    for n, title, secs in NEW:
        paras = []
        for head, sec, lines in secs:
            paras.append("### " + head); paras += lines; g = None
            for t in order[sec]:
                if t == TWICE: continue
                if sec == "ملحقات" and groups[t] != g: g = groups[t]; paras.append(g)
                x = pages[t]; assert "error" not in x and x["title"] == t, t
                units, marks = poem(x["html"]); allmarks += [(t, m) for m in marks]
                assert any(k == "v" for k, _ in units), t
                name = t.split("/")[-1]
                paras.append("### " + name); paras += [v for _, v in units]
                c = count.setdefault(sec, [0, 0, 0])
                c[0] += 1; c[1] += sum(1 for k, _ in units if k == "v")
        body = "\n\n".join(paras); added += paras
        assert len(body) <= LIMIT, (n, len(body))
        parts[n] = {"title": title, "body": body}
    new[18] = parts[19]
    new += [parts[25], parts[26], parts[27]]
    for c in new: assert c["body"].strip() and len(c["body"]) <= LIMIT, (c["title"], len(c["body"]))

    # 3. everything else stays character for character
    for n in range(1, 25):
        if n in CUT or n == 19: continue
        assert new[n - 1] == old[n - 1], n
    for n in CUT:
        kept = new[n - 1]["body"].split("\n\n"); it = iter(old[n - 1]["body"].split("\n\n"))
        assert all(any(p == q for q in it) for p in kept), n  # a subsequence of the live paragraphs
    # the words: the new book is the live book less the cut and the old titles, plus the poems and the new titles
    from collections import Counter
    tok = lambda t: B.tok(t)
    a = Counter(w for c in old for w in tok(c["title"]) + tok(c["body"]))
    b = Counter(w for c in new for w in tok(c["title"]) + tok(c["body"]))
    out_w = Counter(w for n in CUT for h, p in blocks(old[n - 1]["body"])
                    if h in CUT[n] or p in CUT_LINES.get(n, []) for w in tok(p))
    out_w += Counter(w for w in tok(old[18]["body"]))
    out_w += Counter(w for n in set(TITLES) | {19} for w in tok(old[n - 1]["title"]))
    in_w = Counter(w for p in added for w in tok(p)) + Counter(w for c in new[18:19] + new[24:] for w in tok(c["title"]))
    in_w += Counter(w for n in TITLES if n != 19 for w in tok(new[n - 1]["title"]))
    assert b == a - out_w + in_w and not (out_w - a), "words"

    # 4. the count: poems and couplets on the page against the book
    text = "\n\n".join(c["body"] for c in new)
    for sec, (np, nv, _) in count.items():
        inb = sum(1 for t in order[sec] if t != TWICE and ("### " + t.split("/")[-1]) in text)
        vb = 0
        for t in order[sec]:
            if t == TWICE: continue
            for k, v in poem(pages[t]["html"])[0]:
                if k == "v" and v in text: vb += 1
        print(f"COUNT {sec}: poems on the page {len(order[sec])}, in the book {inb}"
              f"{' (+1 in ابیات ساقط)' if TWICE in order[sec] else ''}; couplets on the page {nv}, in the book {vb}", file=sys.stderr)
    print(f"JOINED couplets set on two centred rows: {len(set(JOINED))}; a centred half line alone: {len(set(ALONE))}",
          file=sys.stderr)
    for x in sorted(set(ALONE)): print("  ALONE", x, file=sys.stderr)
    row = whole(o, new); # the main ghazals stand in their own book (fa-saadi-ghazals); here only the Mava'iz ghazals and the Ghazaliyat's
    # tarji'at, qit'as and quatrains
    assert blurb.count("گلستان و بوستان و غزلیات و قصاید") == 1, blurb
    assert not any(c["body"].startswith("### اول دفتر به نام ایزد دانا") for c in new)
    row["blurb"] = (blurb.replace("گلستان و بوستان و غزلیات و قصاید", "گلستان و بوستان و غزلیات مواعظ و قصاید") + " "
                    + "غزلیات اصلی سعدی در کتابی جداگانه آمده است." + " " + BLURB)
    with gzip.open(out_file, "wt", encoding="utf-8") as fh: fh.write(json.dumps(row, ensure_ascii=False) + "\n")
    for n, c in enumerate(new, 1):
        show.write(f"===== part {n} «{c['title']}» {len(c['body']):,} chars (was {len(old[n - 1]['body']):,})\n" if n <= 24 else
                   f"===== part {n} «{c['title']}» {len(c['body']):,} chars (new)\n")
        ps = c["body"].split("\n\n"); show.write("START: " + " ¶ ".join(ps[:4]).replace("  \n", " / ") + "\n")
        show.write("END:   " + " ¶ ".join(ps[-3:]).replace("  \n", " / ") + "\n\n")
    show.write("CUT per part: " + ", ".join(f"{n}: {v:,}" for n, v in sorted(gone.items())) + f"; in all {sum(gone.values()):,}\n")
    show.write(f"SOURCE MARKS left out: {len(allmarks)}\n" + "\n".join(f"  {t.split('/')[-1]}: {m}" for t, m in allmarks[:400]) + "\n")
    print(RID, "parts", len(new), "moves_from", row.get("moves_from"), file=sys.stderr)


if __name__ == "__main__":
    main()
