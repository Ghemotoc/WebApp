"""decsegur: whole rows for four novels told mostly in dialogue (Comtesse de Ségur and Vicomtesse de Pitray), cut
again by the book's own chapters. The chapter list and the chapter titles come from the table of contents in the
source copy the book was made from, so nothing is guessed.
- The text is the live text with decspeakers applied. Speaker lines that are still headings become plain lines, as
  the source prints them; the chapter headings stay headings.
- Lines the source prints that our text lost go back where the source prints them (build_decplaysd.restored).
- The grouping step's invented "### Preface" takes the source's own heading line.
- A chapter starts at its number line when the source prints one, else at its heading; the title is "<number>. <title
  from the table of contents>", with the table's own letters.
The before-copy of each row goes to the laptop folder given, not to the repository.
Usage: python3 build_decsegur.py <live rows with decspeakers .jsonl.gz> <before rows .jsonl.gz> <source copies dir>
       <before-copy dir> [ids]"""
import difflib, gzip, json, os, re, sys
from collections import Counter
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
B = os.path.join(ROOT, "content", "classics", "bulk-2026-11")
sys.path.insert(0, HERE)
from patch_rows import as_stored, md5  # noqa: E402
from build_decplaysd import restored, in_order, split_joined, piece, LIMIT  # noqa: E402
from build_decplaysb import source_text, alnum, W  # noqa: E402

TOC_LINE = re.compile(r"^\s*(?:CHAPITRE )?([IVXL]+)\.(?:--|\s+)\s*(.+?)\s*$")
BOOKS = {
    "fr-dec-francois-le-bossu": {"src": 13013, "start": r"^COMMENCEMENT D'AMITIÉ$"},
    "fr-dec-jean-qui-grogne-et-jean-qui-rit": {"src": 18090, "start": r"^LE DÉPART$",
                                               "preface": "A MA PETITE-FILLE MARIE-THERÈSE DE SÉGUR",
                                               "skip": [r"^_{10,}", r"^991-20\.--Corbeil"]},  # the printer's line
    "fr-dec-pauvre-blaise": {"src": 11434, "start": r"^LES NOUVEAUX MAITRES$"},
    "fr-dec-les-enfants-des-tuileries": {"src": 26091, "start": r"^L'ÉLÉGANTE ET L'ÉLÉGANT\.$", "front": "Dédicace",
                                         "titles": {"XXIII": "La fête de Madame de Morville"},  # as the chapter prints it
                                         "end": ("Conclusion", r"^(?:### )?CONCLUSION\.?$")},
}


def toc(src):
    """The table of contents at the end of the source: [(number, title)]."""
    at = [m.start() for m in re.finditer(r"(?m)^TABLE DES MATIÈRES\.?$", src)][-1]
    out = []
    for line in src[at:].split("\n")[1:]:
        m = TOC_LINE.match(line)
        if m: out.append((m.group(1), m.group(2).rstrip(".").strip()))
    return out


def title_case(t, text):
    """A title the table prints in capitals, in the case the book uses: first word capitalised, a word that the text
    writes with a capital in mid-sentence keeps it (a name), other words small."""
    if t != t.upper(): return t
    words = t.split(" "); out = []
    for k, w in enumerate(words):
        low = w.lower(); cap = low[:1].upper() + low[1:]
        named = len(re.findall(rf"[a-zéèêàç,;] {re.escape(cap)}\b", text)) > len(re.findall(rf"[a-zéèêàç,;] {re.escape(low)}\b", text))
        out.append(cap if k == 0 or named else low)
    return " ".join(out)


def heading_key(line):
    line = re.sub(r"^### ", "", line)
    line = re.sub(r"^(?:CHAPITRE )?[IVXL]+\.?(?::\s*|\s+)", "", line)
    return alnum(line)


differ = []  # chapters whose printed title is not the table's


def marks(text, chapters):
    """Where each chapter starts: the heading line whose words best match the table's title, in order; a number line
    just before it is the chapter's start."""
    lines = [(m.start(), m.group(0)) for m in re.finditer(r"(?m)^[^\n]{1,120}$", text)]
    found, k0 = [], 0
    differ.clear()
    for num, title in chapters:
        want = alnum(title); best = None
        for k in range(k0, len(lines)):
            at, line = lines[k]
            if not (line.startswith("### ") or line == line.upper()): continue
            r = difflib.SequenceMatcher(None, heading_key(line), want).ratio()
            if r >= 0.8: best = (k, at, r); break
        if not best:  # the table's title is not the one the chapter prints: the chapter's own number line
            for k in range(k0, len(lines)):
                at, line = lines[k]
                if re.fullmatch(rf"(?:### )?CHAPITRE {num}\.?(?::.*)?", line): best = (k, at, 0); break
            assert best, (num, title)
            differ.append((num, title))
        k, at, _ = best; k0 = k + 1
        prev = text.rfind("\n\n", 0, at - 2)
        before = text[prev + 2:at].strip("\n") if prev >= 0 else ""
        # (any number: the book prints XVIII for XXVIII once)
        if re.fullmatch(r"(?:### )?(?:CHAPITRE )?[IVXL]+\.?", before): at = prev + 2
        found.append(at)
    return found


def plain_rest(text, starts, end_at):
    """A heading that is not a chapter's is a speaker line (these novels print dialogue as in a play): plain."""
    keep = set(starts)
    count = 0

    def fix(m):
        nonlocal count
        if m.start() in keep or m.start() == 0 or (end_at is not None and m.start() == end_at): return m.group(0)
        # the heading right after a number line is the chapter's own
        if any(0 < m.start() - s < 30 for s in keep): return m.group(0)
        count += 1
        return m.group(1) + "\n\n"
    return re.sub(r"(?m)^### ([^\n]+)\n\n", fix, text), count


def main():
    after = {json.loads(l)["id"]: json.loads(l) for l in gzip.open(sys.argv[1], "rt", encoding="utf-8")}
    live = {json.loads(l)["id"]: json.loads(l) for l in gzip.open(sys.argv[2], "rt", encoding="utf-8")}
    srcdir, beforedir = sys.argv[3], sys.argv[4]; only = sys.argv[5:] or list(BOOKS)
    os.makedirs(beforedir, exist_ok=True)
    rows, before, report = [], [], {}
    for i, rule in BOOKS.items():
        if i not in only: continue
        row, old_row = after[i], live[i]; lang = row["language"]
        full = source_text(srcdir, rule["src"]); src = piece(full, rule["start"])
        chapters = toc(full)
        ours = "\n\n".join(c["body"] for c in row["chapters"])
        pre = None
        if rule.get("preface"):  # the grouping step's "### Preface" takes the heading the source prints there
            assert ours.startswith("### Preface\n\n"); pre = rule["preface"]
            ours = f"### {pre}\n\n" + ours[len("### Preface\n\n"):]
        assert "### Preface" not in ours, i
        ours, joined = split_joined(ours, src, [])
        # the table of contents itself stays out
        toc_skip = [r"^(?:CHAPITRE )?[IVXL]+\.(?:--|\s)[^\n]*(?:\n|$)[^\n]*[IVXL]+\.", r"^CHAPITRE [IVXL]+\.--",
                    r"^Dédicace\. A ma fille\.", r"^FIN DE LA TABLE"]
        text, back, skipped, unsure = restored(ours, src, dict(rule, plays=[], skip=rule.get("skip", []) + toc_skip))
        starts = marks(text, chapters)
        end_at = None
        if rule.get("end"):
            end_at = re.search(rule["end"][1], text[starts[-1]:], re.M).start() + starts[-1]
        text2, plain = plain_rest(text, starts, end_at)
        # positions move when "### " goes: find the chapters again in the new text
        starts = marks(text2, chapters); text = text2
        if rule.get("end"): end_at = re.search(rule["end"][1], text[starts[-1]:], re.M).start() + starts[-1]
        cuts = starts + ([end_at] if end_at else [])
        names = [f"{n}. {rule.get('titles', {}).get(n) or title_case(t, text)}" for n, t in chapters] + ([rule["end"][0]] if end_at else [])
        out = []
        front = text[:cuts[0]].strip("\n")
        if len(front) > 2000: out.append([rule.get("front", "Préface"), front])
        else: cuts[0] = 0
        for k, at in enumerate(cuts):
            e = cuts[k + 1] if k + 1 < len(cuts) else len(text)
            out.append([names[k], text[at:e].strip("\n")])
        new = "\n\n".join(b for _, b in out)
        old = "\n\n".join(c["body"] for c in old_row["chapters"])
        cold, cnew = Counter(w.lower() for w in W.findall(old)), Counter(w.lower() for w in W.findall(new))
        want = Counter(w.lower() for line in back + ([pre] if pre else []) for w in W.findall(line))
        assert cnew - cold == want, (i, list((cnew - cold - want).items())[:20], list((want - (cnew - cold)).items())[:20])
        assert set(cold - cnew) <= {"parte", "1", "preface"}, (i, list((cold - cnew).items())[:20])
        assert in_order(re.sub(r"(?m)^### ", "", ours.replace("### Preface\n\n", "")), re.sub(r"(?m)^### ", "", new)), i
        assert max(len(b) for _, b in out) <= LIMIT, (i, max(len(b) for _, b in out))
        o = dict(old_row); o.pop("hidden_in_countries", None)  # countries stay as they are: a whole row that repairs the text carries no country list (Quinn, 1 Jan 2027)
        o["chapters"] = [dict(title=t, body=b) for t, b in out]
        o["moves_from"] = 1; o["moves_md5"] = md5(as_stored(out[0][1], lang))
        rows.append(o); before.append(old_row)
        report[i] = {"old": [c["title"] for c in old_row["chapters"]], "new": [(t, len(b)) for t, b in out],
                     "back": back, "skipped": skipped, "unsure": unsure, "plain": plain, "joined": joined, "preface": pre,
                     "toc_differs": list(differ)}
        print(i, len(old_row["chapters"]), "->", len(out), "chapters;", len(back), "paragraphs back,", sum(want.values()),
              "words;", plain, "speaker headings plain,", joined, "joined split; left out:", len(skipped))
    with gzip.open(os.path.join(B, "works-decsegur.jsonl.gz"), "wt", encoding="utf-8") as f:
        for r in rows: f.write(json.dumps(r, ensure_ascii=False) + "\n")
    with gzip.open(os.path.join(beforedir, "decsegur-before.jsonl.gz"), "wt", encoding="utf-8") as f:
        for r in before: f.write(json.dumps(r, ensure_ascii=False) + "\n")
    json.dump(report, open(os.path.join(beforedir, "decsegur-report.json"), "w"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
