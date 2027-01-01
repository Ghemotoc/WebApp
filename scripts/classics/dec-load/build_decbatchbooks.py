"""decbatchbooks: the Nina and George books that are free in every country (coordinator, 1 Jan 2027: only books with
no closed country go into the repository now; the pack is named decbatchbooks after Robert's yes).
Built from the downloaded catalogue text. Each book lists its parts: the line that starts the part in the source,
how many heading lines the part starts with (they make its title), and the title, in the source's words. The text
between parts is kept whole and in order: formatting only (pg_text.block_markdown; a line "I." alone becomes a
heading line; the "/*" and "*/" lines that fence a table go, the table's lines stay). A heading line that carries a
note mark ("...[11].") stays as the part's first line, so the mark keeps its note. The contents page goes. A part
longer than the database's 100,000 characters is cut at a paragraph break. Checked word by word against the source.
argv: out.jsonl.gz <dir with <number>.txt>"""
import gzip, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); sys.path.insert(0, os.path.join(HERE, "..", "eu-download", "tools"))
import pg_text  # noqa: E402

MAX = 95000
tok = lambda s: re.findall(r"\w+", re.sub(r"[#*_\\]", " ", s).lower())
BOOKS = [
    dict(number=6435, id="en-dec-the-principles-of-scientific-management", title="The Principles of Scientific Management",
         author="Frederick Winslow Taylor", author_died=1915, language="en", kind="essay", first_published=1911,
         category="nonfiction_essays", rating="13_plus",
         blurb="Taylor's short book of 1911 arguing that work can be studied, measured and taught, with the pig-iron, "
               "shovelling and bricklaying studies that made his method famous and much argued over.",
         parts=[("INTRODUCTION", 1, "Introduction"),
                ("CHAPTER I", 2, "Chapter I. Fundamentals of Scientific Management"),
                ("CHAPTER II", 2, "Chapter II. The Principles of Scientific Management")],
         omit=[]),
    dict(number=40489, id="fr-dec-le-suicide", title="Le Suicide : étude de sociologie", author="Émile Durkheim", author_died=1917,
         language="fr", kind="essay", first_published=1897, category="nonfiction_essays", rating="16_plus",
         blurb="L'étude de 1897 où Durkheim montre, chiffres à l'appui, que le taux des suicides d'une société dépend "
               "de ses liens et de ses règles, et distingue le suicide égoïste, altruiste et anomique.",
         parts=[("PRÉFACE", 1, "Préface"), ("INTRODUCTION", 1, "Introduction"),
                ("LIVRE PREMIER", 4, "Livre premier : Les facteurs extra-sociaux. Chapitre I : Le suicide et les états psychopathiques"),
                ("CHAPITRE II", 2, "Chapitre II : Le suicide et les états psychologiques normaux. La race. L'hérédité"),
                ("CHAPITRE III", 2, "Chapitre III : Le suicide et les facteurs cosmiques"),
                ("CHAPITRE IV", 2, "Chapitre IV : L'imitation"),
                ("LIVRE II", 4, "Livre II : Causes sociales et types sociaux. Chapitre premier : Méthode pour les déterminer"),
                ("CHAPITRE II", 2, "Chapitre II : Le suicide égoïste"),
                ("CHAPITRE III", 2, "Chapitre III : Le suicide égoïste (suite)"),
                ("CHAPITRE IV", 2, "Chapitre IV : Le suicide altruiste"),
                ("CHAPITRE V", 2, "Chapitre V : Le suicide anomique"),
                ("CHAPITRE VI", 2, "Chapitre VI : Formes individuelles des différents types de suicides"),
                ("LIVRE III", 4, "Livre III : Du suicide comme phénomène social en général. Chapitre I : L'élément social du suicide"),
                ("CHAPITRE II", 2, "Chapitre II : Rapports du suicide avec les autres phénomènes sociaux"),
                ("CHAPITRE III", 2, "Chapitre III : Conséquences pratiques"),
                ("NOTES:", 1, "Notes")],
         omit=[("TABLE DES MATIÈRES", "NOTES:")]),  # the contents page, up to the line before the notes
]


# Small tables set out with spaces: one line for each row, the row's name first, then "column: value" pairs split by
# a middle dot (the coordinator, 1 Jan 2027). Every number is checked against the source, in order.
TABLES = {6435: ("Old Plan           New Plan Task Work  \n",
                 "The number of yard laborers was reduced from between · Old Plan: 400 & 600 · New Plan Task Work: down to about 140  \n"
                 "Average number of tons per man per day · Old Plan: 16 · New Plan Task Work: 59  \n"
                 "Average earnings per man per day · Old Plan: $1.15 · New Plan Task Work: $1.88  \n"
                 "Average cost of handling a ton of 2240 lbs · Old Plan: $0.072 · New Plan Task Work: $0.033")}


def table_lines(number, chapters):
    if number not in TABLES: return chapters
    start, new = TABLES[number]
    out, done = [], 0
    for c in chapters:
        paras = c["body"].split("\n\n")
        for k, q in enumerate(paras):
            if q.startswith(start):
                num = lambda t: re.findall(r"\d[\d.,]*", t)
                assert num(q) == num(new), (num(q), num(new))
                from collections import Counter
                head = Counter(tok(q.split("\n")[0]))  # the column names, once in the source, once a row now
                rows = len(new.split("\n"))
                assert Counter(tok(new)) == Counter(tok(q)) + Counter({w: n * (rows - 1) for w, n in head.items()}), "table words"
                paras[k] = new; done += 1
        out.append(dict(c, body="\n\n".join(paras)))
    assert done == 1, done
    return out


def body_of(lines):
    paras, cur = [], []
    for l in lines + [""]:
        if l.strip() in ("/*", "*/"): continue
        if l.strip(): cur.append(l)
        elif cur: paras.append(cur); cur = []
    out = []
    for p in paras:
        if len(p) == 1 and re.fullmatch(r"[IVXL]+\.?", p[0].strip()): out.append("### " + p[0].strip())
        else: out.append(pg_text.block_markdown(p))
    return "\n\n".join(out).strip()


def cut(title, body):
    if len(body) <= MAX: return [{"title": title, "body": body}]
    pieces, cur = [], []
    for p in body.split("\n\n"):
        if cur and len("\n\n".join(cur + [p])) > MAX: pieces.append("\n\n".join(cur)); cur = []
        cur.append(p)
    pieces.append("\n\n".join(cur))
    return [{"title": f"{title} ({'partie' if title[:1] and False else 'part'} {q})", "body": x} for q, x in enumerate(pieces, 1)]


def main():
    out_file, src_dir = sys.argv[1:3]; rows = []
    for b in BOOKS:
        raw = open(os.path.join(src_dir, f"{b['number']}.txt"), encoding="utf-8-sig").read().replace("\r", "")
        lines = raw[raw.index("*** START"):raw.index("*** END")].split("\n")[1:]
        for a, z in b["omit"]:
            i = lines.index(a); j = next(k for k in range(i + 1, len(lines)) if lines[k].strip() == z)
            lines = lines[:i] + lines[j:]
        idx, last = [], -1
        for head, n, _ in b["parts"]:
            k = next(k for k, l in enumerate(lines) if k > last and l.strip() == head); idx.append(k); last = k
        chapters, kept, heads = [], [], []
        part_word = "partie" if b["language"] == "fr" else "part"
        for p, (k, (head, n, title)) in enumerate(zip(idx, b["parts"])):
            end = idx[p + 1] if p + 1 < len(idx) else len(lines)
            seg = lines[k:end]; h, j = [], 0
            while len(h) < n: 
                if seg[j].strip(): h.append(seg[j].strip())
                j += 1
            rest = seg[j:]
            if re.search(r"\[\d+\]", h[-1]): rest = [h[-1], ""] + rest; h = h[:-1]
            heads += h; kept += rest
            body = body_of(rest)
            pieces = cut(title, body)
            if len(pieces) > 1:
                for q, c in enumerate(pieces, 1): c["title"] = f"{title} ({part_word} {q})"
            chapters += pieces
        chapters = table_lines(b["number"], chapters)
        for c in chapters: assert c["title"] == c["title"].strip() and len(c["title"]) <= 200 and c["body"].strip() and len(c["body"]) <= 100000
        src = [w for l in lines[idx[0]:] if l.strip() not in ("/*", "*/") for w in tok(l)]
        got = [w for c in chapters for w in tok(c["body"])]
        if b["number"] in TABLES:  # the table's column names now stand in each row: count the source's words once
            got = [w for l in kept if l.strip() not in ("/*", "*/") for w in tok(l)]
        hw = [w for l in heads for w in tok(l)]
        assert [w for l in kept if l.strip() not in ("/*", "*/") for w in tok(l)] == got and len(src) == len(got) + len(hw), b["id"]
        row = {k: b[k] for k in ("id", "title", "author", "author_died", "language", "kind", "first_published", "category", "rating", "blurb")}
        row.update(source_title=f"Source edition: {b['first_published']}", source_url=f"https://www.gutenberg.org/ebooks/{b['number']}", chapters=chapters)
        rows.append(row)
        print(b["id"], len(chapters), [(c["title"][:50], len(c["body"].split())) for c in chapters])
        print("   front left out:", [l.strip() for l in lines[:idx[0]] if l.strip()][:12])
    with gzip.open(out_file, "wt", encoding="utf-8") as fh:
        for r in rows: fh.write(json.dumps(r, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
