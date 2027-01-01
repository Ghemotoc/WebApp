"""decplaysc: eight plays that are still protected somewhere get no whole rows, only a patch row and a
chapter-title row each (coordinator, 1 Jan 2027). The cut stays where it is.
The patch (load-classic.sql Step 1b3; changes of at most 30 characters, no chapter text in the pack):
- a speaker line the grouping step had turned into a heading ("### NAME") becomes a plain line again; real
  headings (acts, scenes, lists of persons, a play's title) stay headings;
- a line the source prints that our text lost (a chapter title taken out of the text) goes back at the start of
  the chapter it was taken from. A line longer than one change is put back by several changes next to each other,
  each taking one character of the text after it and giving it back after the line.
  The lines come from the laptop's source copy; for a book with no source copy, only from its old chapter title.
The title row gives each chapter a neutral title: the act (or scene) when the chapter starts with it, otherwise
"Act II, part 2" in the play's language.
Usage: python3 build_decplaysc.py <live rows .jsonl.gz> <source copies dir>"""
import gzip, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT = os.path.join(ROOT, "content", "classics", "bulk-2026-11", "works-decplaysc.jsonl.gz")
sys.path.insert(0, HERE)
from patch_rows import as_stored, md5  # noqa: E402
from build_decplaysb import REAL, W, restore_plan, source_text, word_changes  # noqa: E402

BOOKS = {
    "en-dec-ariadne-in-mantua-a-romance-in-five-acts": {
        "src": 37169, "only": ["PREFACE"], "last_only": True, "fix": {"MDCCCCXII: To": "MDCCCCXII\n\nTO"},
        "titles": ["Dedication and preface", "Act III, part 2", "Act IV, part 2"]},
    "en-dec-fruits-of-culture": {
        "src": 26663, "skip": ["FRUITS OF CULTURE"],
        "titles": ["Characters", "Characters, part 2", "Act I", "Act I, part 2", "Act II", "Act II, part 2", "Act III",
                   "Act III, part 2", "Act IV", "Act IV, part 2"]},
    "en-dec-major-barbara": {
        "src": None, "from_titles": {1: "ACT I", 2: "STEPHEN. I!", 3: "ACT II", 4: "ACT III"},
        "titles": ["Act I", "Act I, part 2", "Act II", "Act III"]},
    "en-dec-the-sorrows-of-belgium-a-play-in-six-scenes": {
        "src": 49596, "titles": ["Characters", "Scene I, part 2", "Scene IV, part 2", "Scene V, part 2"]},
    "en-dec-the-waltz-of-the-dogs": {
        "src": 78902, "titles": ["Characters", "Act II, part 2", "Act III", "Act IV, part 2"]},
    "it-dec-la-gioconda": {
        "src": None, "keep": ["LA GIOCONDA: Tragedia", "DALLE BELLE MANI.", "CONCORDANZA."],
        "titles": ["Dramatis personae", "Atto primo, parte 2", "Atto secondo, parte 2", "Atto secondo, parte 3",
                   "Atto quarto, parte 2"]},
    "it-dec-tutto-per-bene-commedia-in-3-atti": {
        "src": None, "keep": ["COMMEDIA IN 3 ATTI"],
        "titles": ["Personaggi", "Atto primo, parte 2", "Atto secondo, parte 2", "Atto terzo, parte 2"]},
    "en-dec-the-power-of-darkness": {
        "src": 26661, "skip": ["THE POWER OF DARKNESS", "MATRYÓNA GIVES ANÍSYA THE POWDERS.]"],
        "titles": ["Characters", "Characters, part 2", "Act I", "Act I, part 2", "Act II", "Act III", "Act IV",
                   "Act IV, part 2", "Act IV, part 3", "Act V", "Act V, part 2"]},
}
KEEP_ALWAYS = re.compile(r"^(?:DRAMATIS PERSONAE\.?|CHARACTERS|PERSONAGGI)$")


def insert_changes(body, at, text):
    """Changes that put text in front of body[at:], each of at most 30 characters: one change when it fits,
    otherwise k changes on the k characters after it, each giving its character back in order."""
    if len(text) <= 30:
        return [[at, "", text]]
    k = 1
    while len(text) + k > 30 * k: k += 1
    assert at + k <= len(body)
    whole = text + body[at:at + k]
    size = -(-len(whole) // k)
    pieces = [whole[j * size:(j + 1) * size] for j in range(k)]
    assert "".join(pieces) == whole and all(len(p) <= 30 for p in pieces)
    return [[at + j, body[at + j], pieces[j]] for j in range(k)]


def apply(body, changes):
    for position, old, new in sorted(changes, key=lambda c: c[0], reverse=True):
        assert body[position:position + len(old)] == old, (position, old)
        body = body[:position] + new + body[position + len(old):]
    return body


def main():
    live = {json.loads(l)["id"]: json.loads(l) for l in gzip.open(sys.argv[1], "rt", encoding="utf-8")}
    srcdir = sys.argv[2]
    rows, report = [], {}
    for i, rule in BOOKS.items():
        row = live[i]; lang = row.get("language")
        bodies = [as_stored(c["body"], lang) for c in row["chapters"]]
        assert len(rule["titles"]) == len(bodies), i
        starts, p = [], 0
        for b in bodies: starts.append(p); p += len(b) + 2
        # lost lines: (chapter index, offset, [lines])
        lost = []
        if rule["src"]:
            inserts, skipped, unsure = restore_plan("\n\n".join(bodies), source_text(srcdir, rule["src"]), {"skip": []})
            for at, lines in sorted(inserts.items()):
                lines = [l for l in lines if l not in rule.get("skip", [])]
                if "only" in rule:
                    lines = [l for l in lines if l in rule["only"]][-1:] if rule.get("last_only") else [l for l in lines if l in rule["only"]]
                if not lines: continue
                k = max(j for j, s in enumerate(starts) if s <= at)
                lost.append((k, at - starts[k], lines))
        for n, line in rule.get("from_titles", {}).items():
            assert row["chapters"][n - 1]["title"].upper().rstrip() == line.upper(), (i, n)
            lost.append((n - 1, 0, [line]))
        entries, back, plain = [], [], 0
        for k, body in enumerate(bodies):
            changes = []
            for m in re.finditer(r"(?m)^### ([^\n]+)\n", body):
                h = m.group(1)
                if h in rule.get("fix", {}):
                    changes.append([m.start(), "### " + h, rule["fix"][h]]); continue
                if REAL.match(h) or KEEP_ALWAYS.match(h) or h in rule.get("keep", []): continue
                changes.append([m.start(), "### ", ""]); plain += 1
            for kk, at, lines in lost:
                if kk != k: continue
                changes += insert_changes(body, at, "\n\n".join(lines) + "\n\n"); back += lines
            if not changes: continue
            spans = sorted((c[0], c[0] + max(len(c[1]), 1)) for c in changes)
            assert all(a[1] <= b[0] for a, b in zip(spans, spans[1:])), (i, k)
            new = apply(body, changes)
            gone, added = word_changes(body, new)
            assert not gone, (i, k, gone[:10])
            entries.append({"position": k + 1, "before_md5": md5(body), "after_md5": md5(new), "changes": changes})
            assert as_stored(new, lang) == new
            report.setdefault(i, {"added": []})["added"] += added
        want = sorted(w.lower() for _, _, ls in lost for l in ls for w in W.findall(l))
        assert sorted(report.get(i, {"added": []})["added"]) == want, (i, report.get(i))
        finding = {key: row[key] for key in ("id", "title", "author", "language", "source_url", "translator_name") if row.get(key)}
        rows.append(dict(finding, patch=entries, chapters=[]))
        titles = [{"number": n, "from": c["title"], "to": t} for n, (c, t) in enumerate(zip(row["chapters"], rule["titles"]), 1)
                  if c["title"] != t]
        assert len(set(rule["titles"])) == len(rule["titles"]), i
        order = {"author": row["author"], **({"translator_name": row["translator_name"]} if row.get("translator_name") else {})}
        order.update({"title": row["title"], "language": lang, "chapters": titles,
                      "reason": "neutral chapter titles by act (coordinator 1 Jan 2027)"})
        rows.append({"chapter_title_by_address": order})
        print(i, f"{len(entries)} chapters patched, {plain} speaker headings made plain, {len(back)} lines back:", back)
        print("   titles:", " | ".join(rule["titles"]))
    with gzip.open(OUT, "wt", encoding="utf-8") as f:
        for r in rows: f.write(json.dumps(r, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
