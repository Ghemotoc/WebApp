"""decplays: whole rows for plays whose chapters were cut by size, cut again at the acts.
- The old chapters are joined back the way the size split cut them (blank line between), then cut at each
  act heading, or at each scene heading for a play that has no acts. The heading stays the first line of its
  chapter; every sign stays, in order. Where the source prints a heading at the end of another line, the cut
  goes in front of the heading and only the spaces between them go.
- What stands before the first act (title page, list of persons, preface) is the first chapter; a piece too
  small to stand alone goes into the first act.
- A book holding several plays keeps them in order, with the play's name in front of each chapter title.
The before-copy of each row is written to the laptop folder given, not to the repository.
Usage: python3 build_decplays.py <live rows .jsonl.gz> <before-copy dir>"""
import gzip, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
B = os.path.join(ROOT, "content", "classics", "bulk-2026-11")
sys.path.insert(0, HERE)
from patch_rows import as_stored, md5  # noqa: E402

DE_ACT = r"(?:Erste[rn]?|Zweyte[rn]?|Zweite[rn]?|Dritte[rn]?|Vierte[rn]?|Fünfte[rn]?) (?:Aufzug|Akt|Act)"
DE_SCENE = r"(?:\w+ter|\w+ster) Auftritt"
CA_ACT = r"ACTE (?:PRIMER|SEGÓN|SEGON|TERCER)|Acte (?:primer|segon|tercer)"
# per book: the heading pattern to cut at, what to call the part before the first heading (None: it goes into
# the first chapter), headings to cut at besides (a preface, a persons list) and, for a book of several plays,
# the pattern of the line that names each play
BOOKS = {
    "de-emilia-galotti": {"cut": DE_ACT, "front": "Personen"},
    "de-faust-part-two": {"cut": DE_ACT, "front": None},
    "de-goetz-of-berlichingen-with-the-iron-hand": {"cut": DE_ACT, "front": "Personen"},
    "de-the-old-student-or-long-israel": {"cut": DE_ACT, "front": "Personen"},
    "de-the-pastor-of-kirchfeld": {"cut": DE_ACT, "front": "Mit Verlaub, lieber Leser!", "also": {r"Personen": "Personen"}},
    "ca-the-niece": {"cut": CA_ACT, "front": "Repartiment"},
    "ca-the-old-ones": {"cut": CA_ACT, "front": "Personatges"},
    "ca-the-north-wind": {"cut": CA_ACT, "front": "Personatjes"},
    "de-dec-das-goldene-vlie": {"cut": DE_ACT, "front": None, "plays": r"Der Gastfreund|Die Argonauten|Medea",
                                "play_front": "Personen"},
    "de-dec-die-argonauten": {"cut": DE_ACT, "front": "Personen"},
    "de-dec-iphigenie-auf-tauris": {"cut": DE_ACT, "front": "Personen"},
    "de-dec-medea": {"cut": DE_ACT, "front": "Personen"},
    "de-dec-penthesilea": {"cut": DE_SCENE, "front": "Personen"},
}
SMALL = 150       # a front part shorter than this goes into the first act
LIMIT = 100_000


def heading(pattern):
    """A heading on a line of its own (bold or not, with a full stop or not), or at the end of a line after
    two spaces or a closing word of the act before ("FI DEL ACTE PRIMER ACTE SEGÓN")."""
    return re.compile(rf"(?:^|(?<=\n)|(?<=[.)!?] )|(?<=  )|(?<=PRIMER )|(?<=SEGÓN )|(?<=SEGON )|(?<=pausadament )|(?<=ràpid ))"
                      rf"\**({pattern})\.?\**[ \t]*(?=\n|$)", re.M)


def title_of(text):
    t = re.sub(r"[*.:]+", "", text).strip()
    return t[0] + t[1:].lower() if t.isupper() else t


def cuts_for(text, rule):
    """Positions where a chapter starts, with the chapter's title."""
    found = [(m.start(1) - (2 if text[m.start(1) - 2:m.start(1)] == "**" else 0), title_of(m.group(1)))
             for m in heading(rule["cut"]).finditer(text)]
    for pattern, name in rule.get("also", {}).items():
        m = re.search(rf"^\**{pattern}\**[ \t]*$", text, re.M); found.append((m.start(), name))
    if rule.get("plays"):
        # a play starts at a line holding only its name, with the author on the next line and "Trauerspiel" on the one after
        for m in re.finditer(rf"^({rule['plays']})[ \t]*\n\n(?=[^\n]{{1,60}}\n\nTrauerspiel)", text, re.M):
            found.append((m.start(), "PLAY:" + m.group(1)))
    return sorted(found)


def build(row, rule):
    old = [c["body"] for c in row["chapters"]]
    text = "\n\n".join(old)
    cuts = cuts_for(text, rule)
    pieces, play = [], None
    starts = [0] + [p for p, _ in cuts]
    names = [rule["front"]] + [n for _, n in cuts]
    for k, (s, name) in enumerate(zip(starts, names)):
        e = starts[k + 1] if k + 1 < len(starts) else len(text)
        body = text[s:e]
        if name and name.startswith("PLAY:"):
            play = name[5:]; name = rule.get("play_front")
            if play == "Der Gastfreund": name = None   # a play of one act: one chapter
        pieces.append([f"{play}: {name}" if play and name else (play or name), body])
    # the part before the first heading: its own chapter, or into the next one when small or unnamed
    merged = []
    for t, b in pieces:
        if merged and (merged[-1][0] is None or len(merged[-1][1].strip()) < SMALL):
            merged[-1] = [t if merged[-1][0] is None else merged[-1][0], merged[-1][1] + b]
        else:
            merged.append([t, b])
    # cut between the pieces: the blank line, or the spaces in front of a heading printed at the end of a line
    new = []
    for t, b in merged:
        if new:
            gap = re.search(r"[ \t\n]*$", new[-1][1]).group(0)
            new[-1][1] = new[-1][1][:len(new[-1][1]) - len(gap)]
            assert set(gap) <= {" ", "\n"} and len(gap) >= 1, (row["id"], t, repr(gap))
        new.append([t, b])
    # proof: the new chapters hold every sign of the old text, in order; only the space at each cut is gone
    joined = "".join(b for _, b in new)
    assert re.sub(r"\s+", "", joined) == re.sub(r"\s+", "", text), row["id"]
    rebuilt, i = [], 0
    for t, b in new:
        assert text.startswith(b, i), (row["id"], t); i += len(b)
        gap = re.match(r"[ \t\n]*", text[i:]).group(0); i += len(gap)
        assert gap in ("", "\n\n") or set(gap) == {" "}, (row["id"], t, repr(gap))
    assert i == len(text), row["id"]
    assert all(t for t, _ in new), (row["id"], [t for t, _ in new])
    assert max(len(b) for _, b in new) <= LIMIT, (row["id"], max(len(b) for _, b in new))
    return [dict(title=t[:200], body=b) for t, b in new]


def main():
    live = {json.loads(l)["id"]: json.loads(l) for l in gzip.open(sys.argv[1], "rt", encoding="utf-8")}
    os.makedirs(sys.argv[2], exist_ok=True)
    rows, before = [], []
    for i, rule in BOOKS.items():
        row = live[i]; before.append(row)
        chapters = build(row, rule)
        out = dict(row); out.pop("hidden_in_countries", None)  # countries stay as they are: a whole row that repairs the text carries no country list (Quinn, 1 Jan 2027)
        out["chapters"] = chapters
        out["moves_from"] = 1      # the first chapter changes already
        out["moves_md5"] = md5(as_stored(chapters[0]["body"], row.get("language")))
        rows.append(out)
        print(i, len(row["chapters"]), "->", len(chapters), "chapters; longest", max(len(c["body"]) for c in chapters))
    with gzip.open(os.path.join(B, "works-decplays.jsonl.gz"), "wt", encoding="utf-8") as f:
        for r in rows: f.write(json.dumps(r, ensure_ascii=False) + "\n")
    with gzip.open(os.path.join(sys.argv[2], "decplays-before.jsonl.gz"), "wt", encoding="utf-8") as f:
        for r in before: f.write(json.dumps(r, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
