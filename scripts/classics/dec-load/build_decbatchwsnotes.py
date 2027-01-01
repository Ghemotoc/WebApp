"""Wikisource notes that the converter dropped (coordinator, 1 Jan 2027): convert_ws.drop_footnote_marks took out
every note mark and its note, and kept the space before the mark. This puts back the notes that are proven to be
the author's or the translator's (the lists the coordinator approved), from the book's Wikisource page.

How: every <sup class="reference"> of the page becomes a token; the words before it (and after it, where the words
before are not unique) find the place in the live text; the mark goes in there as \\[n\\], the space the live text
kept before a comma or full stop closes, and the note follows its paragraph as "\\[n\\] text" (the decnotes
layout). Inside a chapter the marks that go in are numbered 1, 2, 3 ... in order. A note that stays out (not on
the list, or signed by an editor) gets no mark. Only text is added: every live word stays in order (checked),
and no chapter passes 100,000 signs. Rows are whole rows through the move guard.

Files (argv[1]): wsnotesa = Lovinescu and López (both hidden in six countries: waits until 22 January);
wsnotesb and wsnotesc = group 1, the free books whose notes are signed "Note du traducteur", "N. d. T.", "Nota del
traductor", "Примеч. переводчика", "Прим. автора", "(n. a.)" and the like; only the signed notes go in, and only in
books with no note live yet.
Usage: python3 -I build_decbatchwsnotes.py <file name> <out .jsonl.gz> <plan .tsv (laptop)>"""
import csv, glob, gzip, html as H, json, os, re, sys
from collections import Counter
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from live_now import live  # noqa: E402
from build_batchlostlines import whole  # noqa: E402
import notes_checks  # noqa: E402
sys.path.insert(0, os.path.join(HERE, "..", "eu-download", "tools"))
import convert_ws  # noqa: E402
SIGNED = lambda note: bool(convert_ws.AUTHOR_NOTE.search(note))  # group 1: only notes signed as the author's or translator's

R = "/Users/robert-marianstanescu/Ghemotoc/dec-raw/"
DIRS = {"wsindex.tsv": "raw/ws", "wsindex-ws-fetch2.tsv": "raw/ws-fetch2", "wsindex-ws-old-relative.tsv": "raw/ws-old-relative",
        "wsindex-ws-missing.tsv": "raw/ws-missing"}
DE_SIGNED = lambda note: bool(re.search(r"\bD\.\s*(Vf|Verf|Übers|Übrs|Übs|Ü)\.?\s*$", note)) or SIGNED(note)  # author's or translator's
EDITOR = re.compile(r"\(\s*nota lui odobescu|\(\s*n\.\s*(ed|red)\.\s*\)|\(\s*ed\.\s*\)|\bnota (del|a) (editor|editorului|redacției)|\(nota red", re.I)

FILES = {
    "wsnotesa": {
        # Lovinescu (1926-29, his lifetime): "… atât de vastă încât ne mulțumim să enumerăm câteva din lucrările principale"
        "ro-dec-istoria-literaturii-romane-contemporane": {"keep": "all"},
        # López (lecture of 1891, printed 1893): "… y la carta aquí citada fué escrita en Zaragoza en 4 de Diciembre."
        "es-dec-espana-en-1492": {"keep": "all", "page": R + "refetch/es.wikisource.org__1553639.json"},
    },
    "wsnotesb": {i: {"keep": SIGNED} for i in [
        "fr-dec-guerre-et-paix", "fr-dec-polikouchka", "fr-dec-quelques-contes", "fr-dec-souvenirs-de-la-maison-des-morts",
        "fr-dec-les-hauts-de-hurlevent", "fr-dec-autour-du-sofa", "fr-dec-religion-et-morale"]},
    "wsnotesc": {i: {"keep": SIGNED} for i in [
        "ru-dec-f0534f7366", "es-dec-viajes-del-chino-dagar-li-kao", "ru-dec-11972b401c", "ru-dec-c91d44494f",
        "fr-dec-graine-errante", "ro-dec-noaptea-de-noiembrie", "es-dec-vanka"]},
    "wsnotesd": {
        "ro-dec-romanii-supt-mihai-voievod-viteazul-libertatea-nationala": {"keep": "all"},
        "ro-dec-romanii-supt-mihai-voievod-viteazul-servagiu": {"keep": "all", "page": R + "refetch/ro.wikisource.org__135672.json"},
        "ro-dec-romanii-supt-mihai-voievod-viteazul-unitatea-nationala": {"keep": "all", "page": R + "refetch/ro.wikisource.org__130330.json"},
        "ro-dec-romanii-supt-mihai-voievod-viteazul-mirislau": {"keep": "all", "page": R + "refetch/ro.wikisource.org__130331.json"},
    },
    "wsnotesretana": {
        "es-dec-vida-y-escritos-del-dr-jose-rizal": {"keep": "all", "number": "order",  # the text cites notes by these numbers
            "fix": [("{{may|Rizal}", "Rizal")]},
    },
    "wsnotesf": {
        # Nabuco (1883): the author's own notes ("Não sou suspeito falando dessa lei…"); none signed by an editor.
        "pt-abolitionism": {"keep": "all"},
        # Luzel (1887): the collector's own notes; the tales' own pages only (the "Texte entier" pages repeat them).
        # Five notes stand on a tale's title: they go at the start of the chapter (marks 5, 52, 65, 81 and 123 of the
        # page, 0-based below), each beginning with "\\* ".
        "fr-dec-contes-populaires-de-basse-bretagne": {"keep": "all", "page": R + "refetch/fr.wikisource.org__16091849-tales.json",
            "title_notes": {4: "La Femme du Trépas", 51: "Le Magicien Marcou-Braz", 64: "La Vie du Docteur Coathalec",
                            80: "Le Capitaine Lixur ou le Satyre", 122: "Peg-Azé"},
            # Mark 103: after the first of the two same sentences, where the page has it.
            "manual_first": {102: ("Le Lièvre Argenté", "est parti depuis ce matin, comme tous les jours, pour la chasse aux hommes")},
            "fix": [("Côtes- du-Nord", "Côtes-du-Nord"), ("Croix-au- fil", "Croix-au-fil")]},
    },
    "wsnotese": {
        "fr-dec-voyage-dun-naturaliste-autour-du-monde": {"keep": "all"},
        "de-dec-charles-darwin-uber-die-entstehung-der-arten-im-thier-und-pf": {"keep": DE_SIGNED},
        "ro-dec-romanii-supt-mihai-voievod-viteazul-introducere": {"keep": "all", "page": R + "refetch/ro.wikisource.org__130326.json"},
    },
}


def cached(url):
    idx = {}
    for p in glob.glob(R + "spaces/wsindex*.tsv"):
        for l in open(p):
            h, r, f, t = l.rstrip("\n").split("\t", 3); idx.setdefault((h, r), R + DIRS[os.path.basename(p)] + "/" + f)
    m = re.match(r"https://([^/]+)/w/index.php\?oldid=(\d+)", url)
    return idx.get((m.group(1), m.group(2)))


def sub_html(d):
    """The page and its subpages, each on its own: a subpage numbers its notes again from 1."""
    out = [d.get("html") or ""]
    for x in d.get("subpages") or []:
        if isinstance(x, dict): out += sub_html(x)
    return out


def inline(fragment):
    """A note's HTML as our text: italics as *…*, tags out, spaces folded."""
    s = re.sub(r"(?s)<(style|script)[^>]*>.*?</\1>", " ", fragment)
    s = re.sub(r'(?s)<span class="mw-cite-backlink">.*?</span>', " ", s)
    s = re.sub(r'(?s)<sup[^>]*class="[^"]*\breference\b[^>]*>.*?</sup>', "", s)  # a note's own marks; "1<sup>er</sup>" stays
    s = re.sub(r"(?s)<sup[^>]*>(.*?)</sup>", r"\1", s)

    def italic(m):
        t = re.sub(r"\s+", " ", H.unescape(re.sub(r"<[^>]+>", " ", m.group(2)))).strip()
        return f" \ue200{t}\ue201 " if t else " "
    s = re.sub(r"(?s)<(i|em)\b[^>]*>(.*?)</\1>", italic, s)
    s = re.sub(r"<[^>]+>", " ", s)
    s = re.sub(r"\s+", " ", H.unescape(s)).strip()
    # an italic piece joins the signs next to it as the page prints them: no space before , . ; : ) or after (
    s = re.sub(r"\s+([,.)\]])", r"\1", s); s = re.sub(r"([(\[])\s+", r"\1", s)  # French keeps its space before ; : ! ?
    s = s.replace("\ue200", "*").replace("\ue201", "*")
    return re.sub(r"^\W*↑\W*", "", s).strip()


TOK = "\ue100"
WORD = re.compile(r"[^\W_]+")


def source(pages):
    """The pages as plain words with a token where each mark stood, and the notes by (page, anchor)."""
    notes, marks, texts = {}, [], []
    for pi, html in enumerate(pages):
        for m in re.finditer(r'(?s)<li id="(cite(?:_|&#95;)note[^"]*)"[^>]*>(.*?)</li>', html):
            notes[(pi, H.unescape(m.group(1)))] = inline(m.group(2))
        texts.append(one_page(html, pi, marks))
    # Subpages were rendered a few at a time, so a batch's notes stand after its last subpage: a mark's note is
    # the first notes list at or after its page that has the mark's anchor.
    lists = sorted({pi for pi, _ in notes})
    for k, m in enumerate(marks):
        if m is None: continue
        pi, a = m
        pj = next((q for q in lists if q >= pi and (q, a) in notes), None)
        marks[k] = (pj, a) if pj is not None else None
    return " ".join(texts), marks, notes


def one_page(html, pi, marks):
    def mark(m):
        a = re.search(r'href="#([^"]+)"', m.group(0)); marks.append((pi, H.unescape(a.group(1))) if a else None)
        return f" {TOK}{len(marks) - 1}{TOK} "
    body = re.sub(r'(?s)<div[^>]*class="[^"]*\b(reflist|mw-references-wrap)\b.*?</ol>\s*</div>', " ", html)
    body = re.sub(r'(?s)<ol class="references">.*?</ol>', " ", body)
    body = re.sub(r'(?s)<sup[^>]*class="[^"]*\breference\b[^"]*"[^>]*>.*?</sup>', mark, body)
    body = re.sub(r"(?s)<(style|script)[^>]*>.*?</\1>", " ", body)
    return re.sub(r"\s+", " ", H.unescape(re.sub(r"<[^>]+>", " ", body)))


def norm(w): return w.lower()


def places(text, marks, live_words):
    """For each mark: (index in marks, index of the live word it follows) or None."""
    words, where = [], {}
    for m in re.finditer(r"%s(\d+)%s|[^\W_]+" % (TOK, TOK), text):
        if m.group(1) is not None: where[int(m.group(1))] = len(words)
        else: words.append(norm(m.group(0)))
    lw = [norm(w) for w, _, _ in live_words]
    grams = {}
    for n in (6, 9, 14):
        for i in range(len(lw) - n + 1): grams.setdefault((n, tuple(lw[i:i + n])), []).append(i)
    out = {}
    for k, at in where.items():
        found = None
        for n in (6, 9, 14):
            if at < n: continue
            hit = grams.get((n, tuple(words[at - n:at])), [])
            if len(hit) == 1: found = hit[0] + n - 1; break
        if found is None:  # the words after it
            for n in (6, 9, 14):
                hit = grams.get((n, tuple(words[at:at + n])), [])
                if len(hit) == 1 and hit[0] > 0: found = hit[0] - 1; break
        out[k] = found
    return out


def live_words(chapters):
    out = []
    for ci, c in enumerate(chapters):
        for m in WORD.finditer(c["body"]): out.append((m.group(0), ci, m.end()))
    return out


def build(o, pages, spec):
    text, marks, notes = source(pages)
    ch = [dict(c) for c in o["chapters"]]
    lw = live_words(ch)
    pl = places(text, marks, lw)
    keep = []
    for k, anchor in enumerate(marks):
        note = notes.get(anchor)
        if not note or EDITOR.search(note): continue
        if spec["keep"] != "all" and not spec["keep"](note): continue
        keep.append(k)
    for k, snippet in spec.get("manual", {}).items():  # mark k (0-based) right after this text, which must occur once
        hits = [(w, ci) for w, (_, ci, end) in enumerate(lw)
                if ch[ci]["body"].count(snippet) == 1 and ch[ci]["body"].find(snippet) + len(snippet) == end]
        assert len(hits) == 1 and pl.get(k) is None, (k, snippet, len(hits))
        pl[k] = hits[0][0]
    for k, (title, snippet) in spec.get("manual_first", {}).items():  # mark k after the first of several same sentences
        cis = [ci for ci, c in enumerate(ch) if c["title"] == title]; assert len(cis) == 1, title
        end = ch[cis[0]]["body"].find(snippet); assert end >= 0, snippet; end += len(snippet)
        hits = [w for w, (_, ci, e) in enumerate(lw) if ci == cis[0] and e == end]
        assert len(hits) == 1 and pl.get(k) is None, (k, snippet, len(hits))
        pl[k] = hits[0]
    for old, new in spec.get("fix", []):  # source faults in a note's text, the same note only
        hit = [k for k in keep if old in notes[marks[k]]]; assert len(hit) == 1, old
        notes[marks[hit[0]]] = notes[marks[hit[0]]].replace(old, new)
    unplaced = [k for k in keep if pl.get(k) is None]
    byc = {}
    for k in keep:
        if pl.get(k) is None: continue
        w, ci, end = lw[pl[k]]; byc.setdefault(ci, []).append((end, k))
    added = []
    for ci, items in byc.items():
        body = ch[ci]["body"]; items.sort()
        ins, n, notes_at = [], 0, {}
        for end, k in items:
            n = k + 1 if spec.get("number") == "order" else n + 1
            at = end
            while at < len(body) and body[at] in "»”’\")]*_" and body[at] != "\n": at += 1
            j = at
            while j < len(body) and body[j] in " \u00a0": j += 1
            gap = at if j < len(body) and body[j] in ",." and body[j:j + 2] != ".." else None
            ins.append((at, j if gap is not None else at, f"\\[{n}\\]"))
            p_end = body.find("\n\n", at); p_end = len(body) if p_end < 0 else p_end
            notes_at.setdefault(p_end, []).append(f"\\[{n}\\] {notes[marks[k]]}")
            added += [str(n), str(n)] + WORD.findall(notes[marks[k]])
        pieces, last = [], 0
        cuts = sorted([(a, b, t, "mark") for a, b, t in ins] + [(p, p, "\n\n" + "\n\n".join(v), "note") for p, v in notes_at.items()],
                      key=lambda x: (x[0], x[3] == "note"))
        for a, b, t, _ in cuts:
            pieces.append(body[last:a]); pieces.append(t); last = b
        pieces.append(body[last:])
        ch[ci]["body"] = "".join(pieces)
    # A note whose mark stands on a tale's title (the title can't carry a mark): its text goes as a paragraph at the
    # start of that chapter, under the title (after a heading line that ends the title, such as "### OU LE SATYRE").
    for k, title in spec.get("title_notes", {}).items():
        assert k in unplaced, (k, "has a place in the text")
        hit = [ci for ci, c in enumerate(ch) if c["title"] == title]; assert len(hit) == 1, title
        body = ch[hit[0]]["body"]; head = re.match(r"(### [^\n]*\n\n)?", body).group(0)
        ch[hit[0]]["body"] = head + "\\* " + notes[marks[k]] + "\n\n" + body[len(head):]
        added += WORD.findall(notes[marks[k]]); unplaced.remove(k)
    return ch, keep, unplaced, added, len(marks)


def check(o, new, added):
    tok = lambda s: WORD.findall(s)
    a = [w for c in o["chapters"] for w in tok(c["title"]) + tok(c["body"])]
    b = [w for c in new for w in tok(c["title"]) + tok(c["body"])]
    assert Counter(b) - Counter(a) == Counter(added), (o["row"]["id"], (Counter(b) - Counter(a)) - Counter(added), Counter(added) - (Counter(b) - Counter(a)))
    it = iter(b); assert all(w in it for w in a), (o["row"]["id"], "a live word moved")
    for c in new: assert c["body"].strip() and len(c["body"]) <= 100000, (o["row"]["id"], c["title"][:40], len(c["body"]))


def main():
    name, out_file, plan_file = sys.argv[1:4]
    spec = FILES[name]; L = live(list(spec)); rows = []
    plan = csv.writer(open(plan_file, "w"), delimiter="\t")
    for i, s in spec.items():
        o = L[i]; assert not o["gone"] and not o["row"].get("hidden_in_countries"), i
        page = s.get("page") or cached(o["row"]["source_url"])
        d = json.load(open(page, encoding="utf-8"))
        new, keep, unplaced, added, total = build(o, sub_html(d), s)
        check(o, new, added)
        if [c["body"] for c in new] == [c["body"] for c in o["chapters"]]:
            print(f"{i}: nothing placed, no row"); continue
        notes_checks.stop(i, o["chapters"], new, notes_checks.ws_source(sub_html(d)))
        rows.append(whole(o, new))
        print(f"{i}: {total} marks on the page, {len(keep)} notes kept, {len(keep) - len(unplaced)} placed, unplaced {unplaced[:20]}")
        for ci, (a, b) in enumerate(zip(o["chapters"], new), 1):
            if a["body"] != b["body"]: plan.writerow([i, ci, b["title"][:50], len(b["body"]) - len(a["body"])])
    with gzip.open(out_file, "wt", encoding="utf-8") as fh:
        for r in rows: fh.write(json.dumps(r, ensure_ascii=False) + "\n")
    print(len(rows), "rows")


if __name__ == "__main__":
    main()
