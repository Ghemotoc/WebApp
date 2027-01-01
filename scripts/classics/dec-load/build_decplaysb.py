"""decplaysb: whole rows for plays whose chapters were cut by size and titled with a line of the play.
Three repairs, all checked against the source copy the book was made from (a folder on the laptop):
1. Lines the source prints that our text lost go back where the source prints them: chapter titles that were
   taken out of the text (act headings, play titles, speakers), and short lines dropped between two headings.
   Left out on purpose: the title page before the play, pictures, footnotes, and matter after the play's end;
   those are counted for the report.
2. Speaker lines that the grouping step had turned into headings ("### NAME.") become plain lines again, as the
   source prints them. Real headings stay headings: acts, scenes, lists of persons, prefaces, play titles.
   A heading the grouping step invented ("Preface") takes the source's own word.
3. The text is cut again at the acts (at the plays, for a book of plays with no acts), with the play's name in
   front of each chapter title in a book of several plays. An act over 100,000 signs is cut between two scenes.
The before-copy of each row is written to the laptop folder given, not to the repository.
Usage: python3 build_decplaysb.py <live rows .jsonl.gz> <source copies dir> <before-copy dir>"""
import difflib, gzip, json, os, re, subprocess, sys, tempfile
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
B = os.path.join(ROOT, "content", "classics", "bulk-2026-11")
sys.path.insert(0, HERE)
from patch_rows import as_stored, md5  # noqa: E402

LIMIT = 100_000
EN_ACT = r"ACT (?:[IVX]+|ONE|TWO|THREE|FOUR|FIVE)\.?(?::? Scene I\.?)?"
BOOKS = {
    "en-dec-borgia-a-period-play": {"src": 65280, "acts": EN_ACT, "front": "Persons",
                                    "skip": [r"^BORGIA( A PERIOD PLAY)?$", r"^LONDON A\. H\. BULLEN"]},
    "en-dec-deirdre-of-the-sorrows": {"src": 1922, "acts": EN_ACT, "front": "Persons in the Play", "back_lines": 1,
                                      "skip": [r"^Contents$", r"^ACT I\. ACT II\."]},
    "en-dec-in-the-name-of-time": {"src": 72364, "acts": EN_ACT, "front": "Persons",
                                   "skip": [r"^BY MICHAEL FIELD$", r"^THE POETRY BOOKSHOP", r"^A TRAGEDY$", r"^IN THE NAME OF TIME$"]},
    "en-dec-proserpine-and-midas": {"src": 6447, "acts": EN_ACT, "front_lines": 3,
                                    "plays": [("PROSERPINE.", "A DRAMA"), ("MIDAS.", "A DRAMA")], "play_front": "Dramatis Personae"},
    "en-dec-hecuba-and-other-plays": {"src": 77336, "acts": None, "front_lines": 2,
                                      "plays": [(p, "(?:### )?PERSONS OF THE DRAMA") for p in
                                                ["HECUBA.", "HERCULES DISTRACTED.", "THE CHILDREN OF HERCULES.", "RHESUS.",
                                                 "THE TROJAN CAPTIVES.", "THE CYCLOPS.", "HELEN.", "ANDROMACHE."]]},
    "en-dec-plays-by-anton-chekhov-second-series": {"src": 7986, "acts": EN_ACT, "front_lines": 3, "play_front": "Characters",
                                                    "skip": [r"^HIGH ROAD$"],
                                                    "plays": [(p, "A DRAMATIC STUDY|CHARACTERS|A DRAMA IN|A COMEDY IN") for p in
                                                              ["ON THE HIGH ROAD", "THE PROPOSAL", "THE WEDDING", "THE BEAR",
                                                               "A TRAGEDIAN IN SPITE OF HIMSELF", "THE ANNIVERSARY",
                                                               "THE THREE SISTERS", "THE CHERRY ORCHARD"]]},
    "de-dec-verstand-schafft-leiden-schauspiel-in-vier-akten": {"src": 59773, "acts": r"(?:Erster|Zweiter|Dritter|Vierter) Akt\.",
                                                                "front": "Personen", "acts_after": 1300},
    "fr-dec-aldo-le-rimeur": {"src": 12862, "acts": r"ACTE (?:PREMIER|SECOND)\.", "front": "Préface", "case": "sentence"},
    "fr-dec-gabriel": {"src": 13380, "acts": r"PROLOGUE\. Au château de Bramante\.|(?:PREMIÈRE|DEUXIÈME|TROISIÈME|QUATRIÈME|CINQUIÈME) PARTIE\.",
                       "front": "Notice", "case": "sentence",
                       "act_names": {"PROLOGUE. Au château de Bramante.": "Prologue"}},
    "fr-dec-mithridate": {"src": None, "acts": r"ACTE (?:PREMIER|II|III|IV|V)", "front": "Personnages",
                          "also": {r"PRÉFACE": "Préface"}, "case": "sentence"},
}
PICTURE = re.compile(r"^\[?\s*Illustration|^\[ILLUSTRATION\]|^Footnotes$|^\[\d+\]", re.I)
REAL = re.compile(r"^(?:ACT|ACTE|AKT|SCENE|SCÈNE|PERSONS|PERSONNAGES|DRAMATIS|CHARACTERS|PRÉFACE|PREFACE|NOTICE|PROLOGUE|"
                  r"ÉPILOGUE|EPILOGUE|(?:PREMIÈRE|DEUXIÈME|TROISIÈME|QUATRIÈME|CINQUIÈME) PARTIE|ODE|EPODE|STROPHE|ANTISTROPHE|"
                  r"[IVX]+\. \d\.|Personen|Erster|Zweiter|Dritter|Vierter)\b", re.I)
W = re.compile(r"[^\W_]+")


def word_changes(a, b):
    """Words taken away and words added between two texts, with diff over one word per line."""
    d = tempfile.mkdtemp()
    try:
        open(f"{d}/a", "w").write("\n".join(w.lower() for w in W.findall(a)) + "\n")
        open(f"{d}/b", "w").write("\n".join(w.lower() for w in W.findall(b)) + "\n")
        out = subprocess.run(["diff", f"{d}/a", f"{d}/b"], capture_output=True, text=True).stdout
    finally:
        for f in ("a", "b"):
            if os.path.exists(f"{d}/{f}"): os.remove(f"{d}/{f}")
        os.rmdir(d)
    gone = [l[2:] for l in out.splitlines() if l.startswith("< ")]
    added = [l[2:] for l in out.splitlines() if l.startswith("> ")]
    return gone, added


def alnum(s): return "".join(ch.lower() for ch in s if ch.isalnum())


def md_line(s):
    """A source line in the text's own markup: one line, italics with asterisks."""
    s = re.sub(r"\s+", " ", s).strip()
    return re.sub(r"_([^_]+)_", r"*\1*", s)


def source_text(folder, n):
    raw = open(os.path.join(folder, f"{n}.txt"), encoding="utf-8").read()
    a = raw.find("*** START OF"); a = raw.find("\n", a) + 1 if a >= 0 else 0
    b = raw.find("*** END OF"); return raw[a:b if b > 0 else len(raw)]


def paragraphs(text):
    return [(m.start(), m.end()) for m in re.finditer(r"\S(?:.|\n(?!\s*\n))*", text)]


def restore(ours, src, rule):
    """The text with the lost lines put back (see restore_plan), the lines, the lines left out, unsure places."""
    inserts, skipped, unsure = restore_plan(ours, src, rule)
    pieces, prev = [], 0
    for at in sorted(inserts):
        block = "\n\n".join(inserts[at])
        pieces.append(ours[prev:at]); pieces.append(block + "\n\n" if at < len(ours) else "\n\n" + block); prev = at
    pieces.append(ours[prev:])
    return "".join(pieces), [l for at in sorted(inserts) for l in inserts[at]], skipped, unsure


def restore_plan(ours, src, rule):
    """Put back lost source paragraphs: the paragraphs of the source and of our text are lined up in order
    (letters and digits only); a source paragraph with nothing in our text at its place is lost, and goes back
    in front of the paragraph of ours that follows it. Inside the play only, plus the few lines named just
    before or after it; pictures, footnotes and lines the rule names stay out and are reported."""
    sp = paragraphs(src); skeys = [alnum(src[x:y]) for x, y in sp]
    op = [(m.start(), m.end()) for m in re.finditer(r"[^\n](?:.|\n(?!\n))*", ours)]
    okeys = [alnum(re.sub(r"^### ", "", ours[x:y])) for x, y in op]
    sm = difflib.SequenceMatcher(None, skeys, okeys, autojunk=False)
    codes = sm.get_opcodes()
    equal = [k for tag, i1, i2, j1, j2 in codes if tag == "equal" for k in range(i1, i2) if len(skeys[k]) > 20]
    first, last = equal[0], equal[-1]
    inserts, skipped, unsure = {}, [], []
    for tag, i1, i2, j1, j2 in codes:
        if tag == "equal" or tag == "insert": continue
        if tag == "replace":
            src_part = "".join(skeys[i1:i2]); our_part = "".join(okeys[j1:j2])
            if src_part == our_part: continue          # the same words, in other paragraphs
            lost = [k for k in range(i1, i2) if skeys[k] and skeys[k] not in our_part]
            if not lost: continue
            unsure.append([md_line(src[sp[k][0]:sp[k][1]]) for k in range(i1, i2)] + ["<->"] + [ours[x:y][:80] for x, y in op[j1:j2]])
            found = [k for k in range(i1, i2) if k not in lost and skeys[k]]
        else:
            lost, found = list(range(i1, i2)), []
        for k in lost:
            line = md_line(src[sp[k][0]:sp[k][1]])
            if not skeys[k]: continue
            inside = first <= k <= last
            near = (k < first and first - k <= rule.get("front_lines", 0)) or (k > last and k - last <= rule.get("back_lines", 0))
            if (inside or near) and not PICTURE.search(line) and not in_notes(sp, src, k) \
                    and not any(re.search(x, line) for x in rule.get("skip", [])):
                # in a mixed block, a lost line after every kept one goes after the block, otherwise before it
                j = j2 if found and k > max(found) else j1
                at = op[j][0] if j < len(op) else len(ours)
                inserts.setdefault(at, []).append(line)
            else:
                skipped.append(line)
    return inserts, skipped, unsure


def in_notes(paras, src, p):
    """A footnote: the "Footnotes" line itself, or a paragraph starting "[n]" after a "Footnotes" line with only
    notes between them."""
    t = md_line(src[paras[p][0]:paras[p][1]])
    if t == "Footnotes": return True
    if not re.match(r"^\[\d+\]", t): return False
    q = p - 1
    while q >= 0:
        t = md_line(src[paras[q][0]:paras[q][1]])
        if t == "Footnotes": return True
        if not re.match(r"^\[\d+\]", t): return False
        q -= 1
    return False


def plain_speakers(text, src, title):
    """'### NAME.' becomes 'NAME.' as the source prints it; a joined 'A: B' goes back to its two lines."""
    count = {"plain": 0, "kept": 0}
    first = True

    def fix(m):
        nonlocal first
        h = m.group(1); was_first = first; first = False
        if (was_first and alnum(h) == alnum(title)) or REAL.match(h):
            count["kept"] += 1; return m.group(0)
        if h == "Preface" and src is not None:
            return None
        count["plain"] += 1
        if ": " in h:
            a, b = h.rsplit(": ", 1)
            return f"{a}\n\n{b.upper() if b == b.title() else b}\n\n"
        return f"{h}\n\n"
    out = re.sub(r"(?m)^### ([^\n]+)\n\n", lambda m: fix(m) or m.group(0), text)
    return out, count



def preface_word(text, src):
    """The grouping step called the first piece "Preface"; the source prints its own heading there."""
    if not text.startswith("### Preface\n\n") or src is None: return text, None
    rest = text[len("### Preface\n\n"):]
    # the last source line before the paragraph the text starts with
    pos = src_pos(src, rest[:60])
    line = [l.strip() for l in src[:pos].split("\n") if l.strip()][-1]
    return "### " + md_line(line) + "\n\n" + rest, line


def src_pos(src, snippet):
    key = alnum(snippet); chars = [(i, ch.lower()) for i, ch in enumerate(src) if ch.isalnum()]
    flat = "".join(ch for _, ch in chars); k = flat.find(key)
    return chars[k][0]


def cut(text, rule, title):
    """Chapters: what stands before the first act, then one per act (one per play for plays with no acts)."""
    marks = []
    plays = rule.get("plays") or []
    for name, nxt in plays:
        for m in re.finditer(rf"(?m)^(?:### )?{re.escape(name)}\n\n(?={nxt})", text):
            marks.append((m.start(), "play", name))
    if rule.get("acts"):
        for m in re.finditer(rf"(?m)^(?:### |\**)?({rule['acts']})\**[ \t]*\n", text):
            if m.start() >= rule.get("acts_after", 0): marks.append((m.start(), "act", m.group(1)))
    for pattern, name in rule.get("also", {}).items():
        m = re.search(rf"(?m)^{pattern}\n", text); marks.append((m.start(), "also", name))
    marks.sort()
    # in a book of plays, the play's own heading and its list of persons come before the first act
    chapters, play = [], None
    starts = [0] + [p for p, _, _ in marks]
    for k, s in enumerate(starts):
        e = starts[k + 1] if k + 1 < len(starts) else len(text)
        body = text[s:e].strip("\n")
        if k == 0:
            name = rule.get("front")
        else:
            _, kind, word = marks[k - 1]
            if kind == "play":
                play = nice(word.rstrip("."), rule); name = rule.get("play_front") if rule.get("acts") else None
            elif kind == "act":
                name = rule.get("act_names", {}).get(word) or nice(re.split(r":", word)[0].rstrip("."), rule)
            else:
                name = word
        t = f"{play}: {name}" if play and name else (play or name)
        if not body: continue
        if chapters and (t is None or chapters[-1][0] is None):
            chapters[-1] = [chapters[-1][0] or t, chapters[-1][1] + "\n\n" + body]
        else:
            chapters.append([t, body])
    # a play of one act, or a list of persons with no act after it in the same play, stays with its play
    merged = []
    for t, b in chapters:
        if merged and t and merged[-1][0] and rule.get("plays") and t.split(": ")[0] == merged[-1][0].split(": ")[0] \
                and not re.search(r": (?:Act|Acte|Akt)", t) and not re.search(r": (?:Act|Acte|Akt)", merged[-1][0]) \
                and merged[-1][0].endswith(rule.get("play_front") or "\x00"):
            merged[-1] = [merged[-1][0], merged[-1][1] + "\n\n" + b]
        else:
            merged.append([t, b])
    out = merged
    # a play with no acts after its list of persons is one chapter under the play's name
    return [[t.replace(": " + rule["play_front"], "") if rule.get("play_front") and t.endswith(rule["play_front"])
             and not any(x[0] != t and x[0].startswith(t.split(": ")[0] + ": ") for x in out) else t, b] for t, b in out]


def nice(s, rule):
    words = s.split()
    if rule.get("case") == "sentence":
        return " ".join(w if re.fullmatch(r"[IVXLC]+", w) else (w.capitalize() if k == 0 else w.lower()) for k, w in enumerate(words))
    out = []
    for k, w in enumerate(words):
        if re.fullmatch(r"[IVXLC]+", w): out.append(w)
        elif w.isupper(): out.append(w.capitalize() if k == 0 or w not in ("OF", "THE", "IN", "A", "AN", "AND") else w.lower())
        else: out.append(w)
    return " ".join(out)


def split_big(chapters):
    """An act over the limit is cut between two scenes (a line naming who is on stage, or a SCENE line)."""
    out = []
    for t, b in chapters:
        if len(b) <= LIMIT: out.append([t, b]); continue
        cuts = [m.start() for m in re.finditer(r"(?m)^(?:### )?(?:SCENE|SCÈNE)[^\n]*\n|^[A-ZÆ][A-ZÆ’ ]+(?:, [A-ZÆ][A-ZÆ’ ]+)+\.\n", b)]
        parts, s, n = [], 0, 1
        while len(b) - s > LIMIT:
            c = max(x for x in cuts if s < x <= s + LIMIT)
            parts.append(b[s:c].rstrip("\n")); s = c
        parts.append(b[s:])
        out.extend([f"{t}, part {k}", p] for k, p in enumerate(parts, 1))
    return out


def main():
    live = {json.loads(l)["id"]: json.loads(l) for l in gzip.open(sys.argv[1], "rt", encoding="utf-8")}
    srcdir, beforedir = sys.argv[2], sys.argv[3]
    os.makedirs(beforedir, exist_ok=True)
    rows, before, report = [], [], {}
    only = sys.argv[4:] or list(BOOKS)
    for i, rule in BOOKS.items():
        if i not in only: continue
        row = live[i]; before.append(row)
        old = "\n\n".join(c["body"] for c in row["chapters"])
        src = source_text(srcdir, rule["src"]) if rule["src"] else None
        text, pre = preface_word(old, src)
        text, back, skipped, unsure = restore(text, src, rule) if src else (text, [], [], [])
        text, speakers = plain_speakers(text, src, row["title"])
        chapters = split_big(cut(text, rule, row["title"]))
        # proof: compared word by word, the new text only adds the words of the put-back lines and of the
        # source's heading word, and takes away only the invented "Preface"
        new = "\n\n".join(b for _, b in chapters)
        gone, added = word_changes(old, new)
        want = [w.lower() for line in ([pre] if pre else []) + back for w in W.findall(line)]
        assert gone == (["preface"] if pre else []), (i, gone[:20])
        assert sorted(added) == sorted(want), (i, added[:20], want[:20])
        assert max(len(b) for _, b in chapters) <= LIMIT, i
        assert all(t for t, _ in chapters), (i, [t for t, _ in chapters])
        out = dict(row); out["chapters"] = [dict(title=t[:200], body=b) for t, b in chapters]
        out["moves_from"] = 1
        out["moves_md5"] = md5(as_stored(chapters[0][1], row.get("language")))
        rows.append(out)
        report[i] = {"old": [c["title"] for c in row["chapters"]], "new": [t for t, _ in chapters], "back": back,
                     "skipped": skipped, "unsure": unsure, "speakers": speakers, "preface": pre}
        print(i, len(row["chapters"]), "->", len(chapters), "chapters;", len(back), "lines back;", speakers,
              "; not put back:", len(skipped))
    with gzip.open(os.path.join(B, "works-decplaysb.jsonl.gz"), "wt", encoding="utf-8") as f:
        for r in rows: f.write(json.dumps(r, ensure_ascii=False) + "\n")
    with gzip.open(os.path.join(beforedir, "decplaysb-before.jsonl.gz"), "wt", encoding="utf-8") as f:
        for r in before: f.write(json.dumps(r, ensure_ascii=False) + "\n")
    json.dump(report, open(os.path.join(beforedir, "decplaysb-report.json"), "w"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
