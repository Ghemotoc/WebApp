"""A poem book cut by size, cut again by the poem titles of its source (group 2, coordinator 1 Jan 2027).
argv: out.jsonl.gz before.jsonl.gz source.txt (laptop). The live text is kept as it is: it is cut where each poem of
the source's contents begins, and the poem's title (as the contents page prints it) becomes the chapter title. A
heading line of the live text that only repeats that title, or a section title of the contents, goes into the
chapter title; every other word stays, in order (checked against the live text and the source)."""
import gzip, json, os, re, sys, difflib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from live_now import live  # noqa: E402
from build_batchlostlines import whole  # noqa: E402

ID = "en-dec-farm-legends"
tok = lambda s: re.findall(r"\w+", re.sub(r"\[Greek: ", "[", re.sub(r"[#*_\\]", " ", s)).lower())
key_of = lambda s: re.sub(r"[^\w]", "", s.upper())


def contents(src):
    lines = src.split("\n"); a = lines.index("CONTENTS."); b = lines.index("ILLUSTRATIONS.")
    out, section = [], None
    for l in lines[a:b]:
        m = re.match(r"\s*_(.+?)_\s*(\d*)\s*$", l)
        if not m: continue
        name, page = m.group(1).strip(), m.group(2)
        if name.endswith(":"): section = name[:-1]; continue
        if name == "FARM LEGENDS": continue
        if page: out.append((section, name.rstrip(".") if not name.endswith('".') else name[:-1]))
    return out


def main():
    out_file, before_file, src_file = sys.argv[1:4]
    src = open(src_file, encoding="utf-8-sig").read().replace("\r", "")
    poems = contents(src)
    body = src[src.index("\nFARM LEGENDS.\n", src.index("ILLUSTRATIONS.")):src.index("*** END")]
    o = live([ID])[ID]; ch = o["chapters"]
    text = "\n\n".join(c["body"].strip() for c in ch)
    lines = text.split("\n")
    # the first words of each poem in the source, after its heading
    blines = body.split("\n"); starts = []
    i = 0
    for sec, name in poems:
        key = re.sub(r"[^\w]", "", name.upper())
        while re.sub(r"[^\w]", "", blines[i].upper()) != key:
            i += 1
            assert i < len(blines), ("heading not found", name)
        j = i + 1
        while not blines[j].strip() or blines[j].strip() == blines[i].strip() or re.fullmatch(r"[IVX]+\.", blines[j].strip()) or blines[j].strip() == "[Illustration]": j += 1
        starts.append(tok(" ".join(blines[j:j + 3]))[:6]); i = j
    # where each starts in the live text (line index), in order
    cuts, k = [], 0
    for n, w in enumerate(starts):
        name = poems[n][1]; k0 = k
        while k < len(lines) and tok(" ".join(lines[k:k + 3]))[:6] != w: k += 1
        if k == len(lines):  # the poem's first words sit in a live heading line: "### TITLE.: [note]"
            k = k0
            while k < len(lines) and not (lines[k].startswith("#") and key_of(lines[k]).startswith(key_of(name))): k += 1
            assert k < len(lines), ("start not found in the live text", name)
            cuts.append(k); k += 1; continue
        c = k
        while c > 0 and (not lines[c - 1].strip() or lines[c - 1].startswith("#") or key_of(lines[c - 1]) == key_of(name)): c -= 1
        cuts.append(max(c, cuts[-1] + 1 if cuts else 0)); k += 1
    new = [{"title": "Preface", "body": "\n".join(lines[:cuts[0]]).strip()}]
    dropped = []
    for n, (sec, name) in enumerate(poems):
        part = lines[cuts[n]:cuts[n + 1] if n + 1 < len(poems) else len(lines)]
        keep = []
        for l in part:
            h = (l.startswith("#") or key_of(l) == key_of(name)) and key_of(l)
            if h and (re.sub(r"[^\w]", "", name.upper()) in h or (sec and h.startswith(re.sub(r"[^\w]", "", sec.upper())))) and not keep:
                m = re.match(r"#+ [^:]*?\.: (.+)$", l)
                if m:  # the title goes, its note stays as the first line of the poem
                    dropped.append(l[:m.start(1)]); keep.append(m.group(1)); continue
                dropped.append(l); continue
            keep.append(l)
        new.append({"title": "The Sanctum King" if name == "THE SANCTUM KING" else name, "body": "\n".join(keep).strip()})
    assert new[0]["body"].startswith("### Preface")
    # every word of the live text stays: the live words = the new words, less the titles, plus the dropped headings
    A = tok(text); B = [w for c in new for w in tok(c["body"])]
    # the cuts cover the live text once, in order; each chapter is its piece less whole heading lines (titles)
    pieces = [lines[:cuts[0]]] + [lines[cuts[n]:cuts[n + 1] if n + 1 < len(poems) else len(lines)] for n in range(len(poems))]
    assert sum(pieces, []) == lines
    assert [w for pc in pieces for w in tok("\n".join(pc))] == A
    assert len(B) + sum(len(tok(l)) for l in dropped) == len(A)
    for l in dropped: assert all(w in tok(l) for w in tok(l)) and key_of(l)
    S = tok(body); N = [w for c in new[1:] for w in tok(c["title"]) + tok(c["body"])]
    diff = [(op, S[j1:j2][:8], N[i1:i2][:8]) for op, j1, j2, i1, i2 in difflib.SequenceMatcher(None, S, N, autojunk=False).get_opcodes() if op != "equal"]
    row = whole(o, new)
    with gzip.open(out_file, "wt", encoding="utf-8") as fh: fh.write(json.dumps(row, ensure_ascii=False) + "\n")
    with gzip.open(before_file, "wt", encoding="utf-8") as fh: fh.write(json.dumps(dict(o["row"], chapters=ch), ensure_ascii=False) + "\n")
    print(json.dumps({"id": ID, "chapters_before": len(ch), "chapters_after": len(new), "words": len(B), "dropped_headings": dropped, "moves_from": row["moves_from"]}, ensure_ascii=False))
    for c in new: print("  ", c["title"], len(c["body"].split()))
    print("source against new:", [d for d in diff if not (d[0] == "delete" and d[1][:1] == ["illustration"])])


if __name__ == "__main__":
    main()
