"""Live books whose notes-type chapters (Footnotes, Notes, Index, Contents, Appendix...) hold the book's own text:
long, or more than two parts, and most long paragraphs not starting with a note number or mark. List only."""
import gzip, json, os, re, csv, collections
B = os.path.expanduser("~/Ghemotoc/classics-bulk-dec/content/classics/bulk-2026-11/")
st = {r["classic_id"]: r for r in csv.DictReader(open(os.path.expanduser("~/Ghemotoc/classics-bulk-dec/scripts/classics/status/classics-status.csv"), encoding="utf-8"))}
live = {i for i, r in st.items() if r["status"].startswith("Live")}
order = [l.strip() for l in open(os.path.expanduser("~/Ghemotoc/dec-raw/logs/loaded-packs.txt")) if l.strip()]
order += ["decscanfix", "decmingguo", "decarguments", "decwunderwelten", "dechindustani", "decyearsb", "decpromiseru", "decvolumes", "decsummaries"]
books = {}
for p in dict.fromkeys(order):
    f = f"{B}works-{p}.jsonl.gz"
    if not os.path.exists(f): continue
    for l in gzip.open(f, "rt", encoding="utf-8"):
        if '"chapters": [{' not in l: continue
        try: w = json.loads(l)
        except Exception: continue
        if w.get("id") in live: books[w["id"]] = w
WORD = (r"foot-?notes?|notes?|end-?notes|index|indices|errata|contents|table of contents|appendix|appendices|"
        r"fußnoten|fussnoten|anmerkungen|notas|nota|note|noten|aanteekeningen|aantekeningen|voetnoten|примечания|"
        r"примечание|sisällys|huomautuksia|noter|anmärkningar|fotnoter|índice|indice|inhalt|inhaltsverzeichnis|"
        r"table des matières|table|sommaire|register|glossary|bibliography|notes and illustrations")
TITLE = re.compile(rf"(?i)^(?:volume [ivx\d]+\.?\s*|vol\. [ivx\d]+\.?\s*|tomo [ivx\d]+\.?\s*)?\W*({WORD})\W*(?:[,:(]?\s*(?:part|parte|teil|deel|partie|часть)\s*\d+\)?)?\W*$")
MARK = re.compile(r"^\W{0,3}(\\?\[?\d+\\?\]?|\(\d+\)|[*†‡§¶]|\\\*|[a-z]\)|\d+[a-z]?\.|[ivxlc]+\.|p\.|pp\.|page|vol\.|ib\.|ibid|cf\.|see |id\.|op\. cit)", re.I)
out = []
for i, w in books.items():
    chs = w["chapters"]; total = sum(len(c["body"].split()) for c in chs) or 1
    groups = collections.OrderedDict()
    for n, c in enumerate(chs, 1):
        m = TITLE.match(c["title"].strip())
        if m: groups.setdefault(m.group(1).lower(), []).append((n, c))
    for g, cs in groups.items():
        words = sum(len(c["body"].split()) for _, c in cs)
        paras = [p for _, c in cs for p in c["body"].split("\n\n") if len(p.split()) >= 25]
        if len(paras) < 10: continue
        plain = sum(1 for p in paras if not MARK.match(p.strip())) / len(paras)
        if (len(cs) > 2 or words > 0.25 * total) and plain > 0.5:
            out.append((i, w["title"], w.get("author", ""), w["language"], w.get("source_url", ""), g, len(cs), f"{cs[0][0]}-{cs[-1][0]}", words, total, round(words / total, 2), round(plain, 2), cs[0][1]["title"]))
out.sort(key=lambda r: -r[8])
f = os.path.expanduser("~/Ghemotoc/classics-bulk-dec/scripts/classics/status/notes-chapters-holding-text.tsv")
with open(f, "w", encoding="utf-8") as o:
    o.write("id\ttitle\tauthor\tlanguage\tsource\tnotes word\tchapters\tchapter numbers\twords in them\tbook words\tshare of book\tshare of long paragraphs with no note mark\tfirst title\n")
    for r in out: o.write("\t".join(map(str, r)) + "\n")
print("live books read", len(books), "flagged groups", len(out), "books", len({r[0] for r in out}))
