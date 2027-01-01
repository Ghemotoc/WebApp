"""Headings the other way round (coordinator, 1 Jan 2027): a free book is cut again at the h1 to h4 headings of its
own source file (the Gutenberg HTML on the laptop), every word of the live text kept in order.
argv: out.jsonl.gz before.jsonl.gz table.json id=pgnumber ...
For each heading with text under it in the source, the live text is cut before the paragraph that starts with the
same words; the heading becomes the chapter title (a heading with no text of its own before the next one, such as
"BOOK I", goes in front of the next title: "BOOK I: CHAPTER I"). A live line that only repeats the heading goes into
the title. A book passes only if the headings are found in order, no chapter is empty, and the live words less those
heading lines are the new words, position by position. Anything else leaves the book out, with the reason."""
import gzip, json, os, re, sys, html
from html.parser import HTMLParser
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from live_now import live  # noqa: E402
from build_batchlostlines import whole  # noqa: E402

PG = os.path.expanduser("~/Ghemotoc/dec-raw/raw/pghtml")
MAX = 95000  # characters in a chapter, as the loader's other builders
tok = lambda s: re.findall(r"\w+", re.sub(r"[#*_\\]", " ", s).lower())
key = lambda s: "".join(tok(s))


class Walk(HTMLParser):
    """The source as a list of ("h", level, text) and ("p", text) in reading order, inside the book's own part."""
    def __init__(self):
        super().__init__(); self.items = []; self.cur = None; self.level = 0; self.skip = 0; self.buf = []
    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        if a.get("id") in ("pg-header", "pg-footer") or "pg-boilerplate" in (a.get("class") or ""): self.skip += 1; self.skipdepth = tag
        if tag in ("script", "style"): self.skip += 1
        if tag == "br": self.buf.append(" ")
        if re.fullmatch(r"h[1-6]", tag): self.flush(); self.cur = "h"; self.level = int(tag[1])
        elif tag in ("p", "div", "br", "tr", "li", "blockquote", "pre") and self.cur != "h": self.flush(); self.cur = "p"
    def handle_endtag(self, tag):
        if re.fullmatch(r"h[1-6]", tag): self.flush(); self.cur = None
        if tag in ("script", "style") and self.skip: self.skip -= 1
    def handle_data(self, d):
        if not self.skip: self.buf.append(d)
    def flush(self):
        t = re.sub(r"\s+", " ", "".join(self.buf)).strip(); self.buf = []
        if not t: return
        if self.cur == "h": self.items.append(("h", self.level, t))
        else: self.items.append(("p", 0, t))


def source_items(n):
    d = os.path.join(PG, str(n)); f = [x for x in os.listdir(d) if x.endswith(".html")][0]
    raw = open(os.path.join(d, f), encoding="utf-8", errors="replace").read()
    a = raw.find("*** START"); b = raw.find("*** END")
    if a >= 0: raw = raw[raw.find(">", a) + 1:] if raw.find(">", a) > 0 else raw[a:]
    if b > 0: raw = raw[:raw.find("*** END")]
    w = Walk(); w.feed(raw); w.flush(); return w.items


def heads_with_text(items):
    """[(title, first words of its text)] for each heading that has text before the next heading."""
    out, pending = [], []
    for k, it in enumerate(items):
        if it[0] != "h": continue
        text = []
        for it2 in items[k + 1:]:
            if it2[0] == "h": break
            text.append(it2[2])
        words = tok(" ".join(text))
        t = it[2]
        if len(words) < 8: pending.append(t); continue
        title = ": ".join(pending + [t]); pending = []
        out.append((title, words[:8], t))
    return out


def build(i, n, o):
    ch = o["chapters"]
    text = "\n\n".join(c["body"].strip() for c in ch)
    paras = [p for p in re.split(r"\n\s*\n", text)]
    ptoks = [tok(p) for p in paras]
    heads = heads_with_text(source_items(n))
    if len(heads) < 2: return None, "fewer than two headings with text in the source"
    # the paragraph where each heading's text starts, in order
    cuts, k, miss = [], 0, []
    for title, w, own in heads:
        j = k
        while j < len(paras):
            flat = [x for p in ptoks[j:j + 3] for x in p]
            if flat[:len(w)] == w: break
            j += 1
        if j == len(paras):
            if cuts: miss.append(title)
            continue
        if not cuts: title = own  # the title page and contents above the first found heading are not part of its title
        cuts.append((j, title, own)); k = j + 1
    if miss and len(miss) > max(2, len(heads) // 20): return None, f"{len(miss)} of {len(heads)} headings not found in the live text, e.g. {miss[0][:60]!r}"
    # heading lines just before each cut that repeat the heading go into the title
    new, dropped, prev = [], [], 0
    bounds = []
    for j, title, own in cuts:
        c = j
        while c > prev and (tok(paras[c - 1]) == [] or paras[c - 1].lstrip().startswith("#") or key(paras[c - 1]) in (key(own), key(title))
                            or (len(key(paras[c - 1])) > 3 and key(paras[c - 1]) in key(title))): c -= 1
        bounds.append((c, j, title)); prev = j
    front = paras[:bounds[0][0]]
    if front and "\n\n".join(front).strip():
        new.append({"title": ch[0]["title"], "body": "\n\n".join(front).strip()})
    for m, (c, j, title) in enumerate(bounds):
        end = bounds[m + 1][0] if m + 1 < len(bounds) else len(paras)
        head_lines = paras[c:j]; body = paras[j:end]
        for l in head_lines:
            if key(l) and key(l) not in key(title): return None, f"a live line before {title[:40]!r} is not its heading: {l[:60]!r}"
            if key(l): dropped.append(l)
        new.append({"title": title[:200].strip(), "body": "\n\n".join(body).strip()})
    # long chapters cut at paragraph breaks
    out = []
    for c in new:
        if len(c["body"]) <= MAX: out.append(c); continue
        pieces, cur = [], []
        for p in c["body"].split("\n\n"):
            if cur and len("\n\n".join(cur + [p])) > MAX: pieces.append("\n\n".join(cur)); cur = []
            cur.append(p)
        pieces.append("\n\n".join(cur))
        out += [{"title": f"{c['title']} (part {q})"[:200].strip(), "body": b} for q, b in enumerate(pieces, 1)]
    if any(not c["body"].strip() for c in out): return None, "an empty chapter"
    if len(out) > 400: return None, f"{len(out)} chapters (more than 400)"
    A = tok(text); B = [x for c in out for x in tok(c["body"])]
    if len(A) != len(B) + sum(len(tok(l)) for l in dropped): return None, "words differ"
    # position by position: the live words, with the dropped heading lines taken out where they stood
    keep = [x for p in paras if not (p in dropped) for x in tok(p)]
    if keep != B: return None, "words differ in order"
    if len(out) <= len(ch): return None, f"no more chapters than now ({len(ch)} to {len(out)})"
    return out, None


def main():
    out_file, before_file, table_file = sys.argv[1:4]
    want = dict(a.split("=") for a in sys.argv[4:])
    L = live(list(want)); rows, before, table = [], [], []
    for i, n in want.items():
        o = L[i]
        if o["gone"] or not o["chapters"]: table.append({"id": i, "left": "not live"}); continue
        if o["row"].get("hidden_in_countries"): table.append({"id": i, "left": "hidden somewhere"}); continue
        try: new, why = build(i, n, o)
        except Exception as e: new, why = None, f"error {e!r}"[:200]
        if not new: table.append({"id": i, "pg": n, "left": why}); print(i, "LEFT", why); continue
        r = whole(o, new); rows.append(r); before.append(dict(o["row"], chapters=o["chapters"]))
        table.append({"id": i, "pg": n, "chapters": [len(o["chapters"]), len(new)], "titles": [c["title"] for c in new][:12], "moves_from": r["moves_from"]})
        print(i, len(o["chapters"]), "->", len(new), [c["title"][:30] for c in new][:5])
    with gzip.open(out_file, "wt", encoding="utf-8") as fh:
        for r in rows: fh.write(json.dumps(r, ensure_ascii=False) + "\n")
    with gzip.open(before_file, "wt", encoding="utf-8") as fh:
        for r in before: fh.write(json.dumps(r, ensure_ascii=False) + "\n")
    json.dump(table, open(table_file, "w"), ensure_ascii=False, indent=1)
    print(len(rows), "of", len(want), "pass")


if __name__ == "__main__":
    main()
