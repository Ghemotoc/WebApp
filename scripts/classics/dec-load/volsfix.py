"""decvolumes (coordinator 28 Dec 2026, 18:27 UTC): books in several volumes.
1. Lecky's History of European Morals and Frazer's Golden Bough (1890) already hold volume 2, but its chapters sit
   inside the "Footnotes" chapters of volume 1 because their headings were lost. The chapters are cut again at the
   source's headings; every paragraph stays letter for letter and in order, only the chapter titles are new.
2. Aristophanes' Comedias (Baráibar): tomos 2 and 3 of the same edition come in after tomo 1.
3. Le May's Le Pèlerin de Sainte-Anne: tome II (Wikisource) comes in after tome I.
Old chapters stay letter for letter. Titles are changed by address in a separate pack."""
import json, os, re, sys, gzip, glob, urllib.parse
REPO = os.path.expanduser("~/Ghemotoc/classics-bulk-dec")
sys.path.insert(0, f"{REPO}/scripts/classics/eu-download/tools"); sys.path.insert(0, f"{REPO}/scripts/classics/dec-load")
sys.path.insert(0, os.path.expanduser("~/Ghemotoc/dec-raw/ddrun"))
import merged, vols_build, build_eu
from build import finish
R = os.path.expanduser("~/Ghemotoc/dec-raw/repairs/")
CUTS = {
    "en-dec-history-of-european-morals-from-augustus-to-charlemagne": [
        ("Having in the last chapter given a brief", "Chapter IV. From Constantine To Charlemagne."),
        ("In the long series of moral revolutions", "Chapter V. The Position Of Women."),
        ("1 There is a remarkable passage of Celsus", "Volume II. Footnotes")],
    "en-dec-the-golden-bough-a-study-in-comparative-religion": [
        ("§ 10.—The corn-spirit as an animal.", "§ 10.—The corn-spirit as an animal."),
        ("§ 11.—Eating the god.", "§ 11.—Eating the god."),
        ("§ 12.—Killing the divine animal.", "§ 12.—Killing the divine animal."),
        ("§ 13.—Transference of evil.", "§ 13.—Transference of evil."),
        ("§ 14.—Expulsion of evils", "§ 14.—Expulsion of evils."),
        ("§ 15.—Scapegoats.", "§ 15.—Scapegoats."),
        ("§ 16.—Killing the god in Mexico.", "§ 16.—Killing the god in Mexico."),
        ("“Und grün des Lebens goldner Baum.”", "Chapter IV. The Golden Bough: § 1.—Between heaven and earth."),
        ("§ 2.—Balder.", "§ 2.—Balder."),
        ("§ 3.—The external soul in folk-tales.", "§ 3.—The external soul in folk-tales."),
        ("§ 4.—The external soul in folk-custom.", "§ 4.—The external soul in folk-custom."),
        ("§ 5.—Conclusion.", "§ 5.—Conclusion."),
        ("We have seen (vol. ii. p. 68", "Note. Offerings of first-fruits."),
        ("1 W. Mannhardt, *Die Korndämonen*", "Volume II. Footnotes")],
}
def recut(oldc, cuts):
    paras = [(n, p) for n, c in enumerate(oldc) for p in c["body"].split("\n\n")]
    pos, at = [], 0
    for needle, title in cuts:
        k = next((j for j in range(at, len(paras)) if paras[j][1].lstrip("#\\ *_").startswith(needle.lstrip("*"))), None)
        if k is None: raise SystemExit(f"not found: {needle}")
        pos.append((k, title)); at = k + 1
    first = pos[0][0]
    out = [dict(c) for c in oldc[:paras[first][0]]]
    # the part of the first cut chapter before the cut keeps its old title
    head = [p for j, (n, p) in enumerate(paras) if n == paras[first][0] and j < first]
    if head: out.append({**oldc[paras[first][0]], "body": "\n\n".join(head)})
    bounds = [k for k, _ in pos] + [len(paras)]
    for (k, title), end in zip(pos, bounds[1:]):
        pieces = []
        for j in range(k, end):
            if not pieces or paras[j][0] != pieces[-1][0]: pieces.append((paras[j][0], []))
            pieces[-1][1].append(paras[j][1])
        for m_, (n, ps) in enumerate(pieces, 1):
            t = title if len(pieces) == 1 else f"{title} (part {m_})"
            out.append({**{x: v for x, v in oldc[n].items() if x not in ("title", "body")}, "title": t[:120], "body": "\n\n".join(ps)})
    return out
def flat(chs): return [p for c in chs for p in c["body"].split("\n\n")]
rows, origs, log = [], [], {}
m = merged.merged(list(CUTS) + ["es-dec-comedias-tomo-1-de-3", "fr-the-pilgrim-of-saint-anne"])
for i, cuts in CUTS.items():
    oldc = m[i]["chapters"]; new = recut(oldc, cuts)
    ok = flat(new) == flat(oldc)
    log[i] = {"chapters": [len(oldc), len(new)], "paragraphs equal and in order": ok, "new titles": [c["title"] for c in new[len(oldc) - 13:]] if False else None}
    rows.append({**m[i]["row"], "chapters": new, "chapter_total": len(new)}); origs.append({**m[i]["row"], "chapters": oldc})
    print(i, len(oldc), "->", len(new), "letters kept:", ok)
# Comedias: tomos 2 and 3
i = "es-dec-comedias-tomo-1-de-3"; row, oldc, added = vols_build.build([i])[i]
new = [dict(c) for c in oldc] + [{"title": t, "body": b} for _, ch in added for t, b in ch]
log[i] = {"chapters": [len(oldc), len(new)], "added": [(n, len(ch), sum(len(b.split()) for _, b in ch)) for n, ch in added]}
rows.append({**m[i]["row"], "chapters": new, "chapter_total": len(new)}); origs.append({**m[i]["row"], "chapters": oldc})
print(i, len(oldc), "->", len(new), "old kept:", new[:len(oldc)] == oldc)
# Le May: tome II
i = "fr-the-pilgrim-of-saint-anne"; D = os.path.expanduser("~/Ghemotoc/dec-raw/lemay/")
top = json.load(open(D + "contents.json")); order = json.load(open(D + "order.json"))
subs = []
for n, t in enumerate(order):
    d = json.load(open(f"{D}{n:03d}.json")); assert d["asked"] == t
    h = d["parse"]["text"]; h = h if h.lstrip().startswith('<div class="mw-parser-output"') else '<div class="mw-parser-output">' + h + "</div>"
    subs.append({"title": t, "revid": d["parse"]["revid"], "html": h, "depth": 1})
rec = {"host": "fr.wikisource.org", "title": "Le Pèlerin de Sainte Anne/Tome II", "revid": top["parse"]["revid"], "html": "", "subpages": subs, "work_id": i}
ch, _ = build_eu.chapters_of(rec, m[i]["row"]["title"], "fr")
ch = [(t, build_eu.FOOTNOTE_MARK.sub("", x).replace("\u2060", "")) for t, x in ch]
ch = finish([(t[:120], build_eu.safe_text(x)) for t, x in ch if x.strip()], "fr")
oldc = m[i]["chapters"]
new = [dict(c) for c in oldc] + [{"title": t, "body": x, "kind": "chapter"} for t, x in ch]
log[i] = {"chapters": [len(oldc), len(new)], "added": [t for t, _ in ch], "words added": sum(len(x.split()) for _, x in ch), "revids": [s["revid"] for s in subs]}
rows.append({**m[i]["row"], "chapters": new, "chapter_total": len(new)}); origs.append({**m[i]["row"], "chapters": oldc})
print(i, len(oldc), "->", len(new), [t for t, _ in ch][:5], "...")
for n, rs in (("volumes", rows), ("volumes-orig", origs)):
    with gzip.open(R + f"works-{n}.jsonl.gz", "wt", encoding="utf-8") as f:
        for r in rs: f.write(json.dumps(r, ensure_ascii=False) + "\n")
json.dump(log, open(R + "volumes-log.json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)
