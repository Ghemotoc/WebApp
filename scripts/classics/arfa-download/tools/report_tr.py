"""Write the final translation packs and reports (Job 3, 1 Dec 2026).

What it does: moves work/blocks_tr/tr-<lang>.jsonl.gz to out/, and writes out/_report_tr-<lang>.json from
the build report (work/built_tr), the cleaner's report (work/clean_tr) and the blocks step's left-out list
(work/blocks_tr/_left_out.csv). Works the cleaner held or the blocks step left out move to "short".
Adds every translation left out (rule fails, no research row) to out/_left_out.csv, beside the Arabic
and Persian rows already there.

Who calls it: tools/pack_tr.sh, last. What comes next: the CONTENT thread's read-through and the loader.
"""
import csv
import gzip
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_ws  # noqa: E402  (sets the path to ../eu-download/tools)
LICENCE_LINE = build_ws.build_eu.LICENCE_LINE
# Works checked by hand and held back (1 Dec 2026): what came out is not the whole work.
# Chapters read by hand and found to be the translator's or editor's (1 Dec 2026): taken out of the pack
# after the word check and listed under chapters_left_out_after_review.
DROP_TR_CHAPTERS = {
    "tr-en-joseph-and-zuleika": {"Horne's Introduction": "the editor's (Charles F. Horne's) introduction"},
    "tr-en-rub-iy-t-of-omar-khayy-m-a-paraphrase": {"To the Reader": "the translator's note to the reader"},
    "tr-en-the-luzumiyat-of-abu-l-ala": {"To Abu'l-Ala": "the translator's (Rihani's) own dedicatory poem"},
    "tr-fr-le-livre-de-feridoun-et-de-minoutchehr-from-le-livre-des-roi": {"Vie de Firdousi": "the translator's life of Firdausi"},
    "tr-fr-les-quatrains-de-kh-yam": {"Les Quatrains de Khèyam": "title page and the translator's preface (Nicolas)"},
    "tr-fr-rubaiy-t-d-omar-kh-yy-m-mis-en-rimes-fran-aises": {
        "Rubaiyât d'Omar Kháyyâm mis en rimes françaises": "title page, the translator's dedication and note"},
}
HELD_TR = {
    "tr-en-the-tarjum-n-al-ashw-q-a-collection-of-mystical-odes": "held after CONTENT read-through: Arabic verses and words show only as '(Arabic characters)' placeholders; rebuild on Friday 4 Dec",
    "tr-fr-le-gulistan-ou-le-rosier-du-po-te-sadi": "held after CONTENT read-through: Diderot's version of the opening only, not the whole Gulistan; complete works only (Robert, 1 Dec 2026)",
    "tr-ru-rustem-and-zorab": "held after CONTENT read-through: verse lines run together, wiki markup, lib.ru source line and a 1980 editor's note; rebuild on Friday 4 Dec",
    "tr-pl-kasyda-almotenabbi": "not yet confirmed as the whole poem; not complete for now (Robert, 1 Dec 2026, 18:12 Stockholm); revisit Friday 4 Dec",
    # Selections, abridgements and extracts (Robert, 1 Dec 2026: whole works only).
    "tr-pl-dywan-hafiz": "a selection, not the whole work; whole works only (Robert, 1 Dec 2026)",
    "tr-fr-quelques-odes-de-hafiz": "a selection, not the whole work; whole works only (Robert, 1 Dec 2026)",
    "tr-en-the-luzumiyat-of-abu-l-ala": "a selection, not the whole work; whole works only (Robert, 1 Dec 2026)",
    "tr-en-the-arabian-nights-1909": "a retold selection for children, not the whole work; whole works only (Robert, 1 Dec 2026)",
    "tr-fr-le-livre-de-feridoun-et-de-minoutchehr-from-le-livre-des-roi": "excerpt of a longer work; whole works only (Robert, 1 Dec 2026)",
    "tr-en-masnavi-i-ma-navi-abridged": "an abridgement, not the whole work; whole works only (Robert, 1 Dec 2026)",
    "tr-en-joseph-and-zuleika": "excerpt of a longer work; whole works only (Robert, 1 Dec 2026)",
    # Excerpts of one long poem (coordinator for Robert, 1 Dec 2026).
    "tr-pl-moallaka-imrulkaisa": "excerpt of a longer work; whole works only (Robert, 1 Dec 2026)",
    "tr-pl-moallaka-tarafy": "excerpt of a longer work; whole works only (Robert, 1 Dec 2026)",
    "tr-pl-moallaka-antara": "excerpt of a longer work; whole works only (Robert, 1 Dec 2026)",
    # Excerpts by design (Robert, 1 Dec 2026: "Only whole works, so we leave them out").
    "tr-pl-moallaka-lebida-urywek": "an excerpt (urywek) of Labid's ode, not the whole work; whole works only (Robert, 1 Dec 2026)",
    "tr-pl-gulistan-fragmenty-obraz-literatury-powszechnej": "fragments of the Gulistan, not the whole work; whole works only (Robert, 1 Dec 2026)",
    "tr-pl-gulistan-ogr-d-r-any-fragmenty-dywan-wschodni": "fragments of the Gulistan, not the whole work; whole works only (Robert, 1 Dec 2026)",
    # Taken out at review (commit dcdb9d02, 1 Dec 2026): incomplete on Wikisource.
    "tr-en-poems-from-the-divan-of-hafiz": "incomplete: only 274 words of Gertrude Bell's book came down",
    "tr-fr-les-prol-gom-nes-d-ibn-khaldoun": "incomplete: only a small part of de Slane's three volumes came down",
    "tr-en-kalila-and-dimna-or-the-fables-of-bidpai": "incomplete: only 4 chapters of Knatchbull's translation came down",
    "tr-ru-tysiacha-odna-noch-po-leinu": "the address is a scan index page (Индекс:…djvu): only its contents list came out, the text is not transcribed",
    "tr-en-the-mathnaw-of-jal-lu-dd-n-r-m-vol-2-translation-of-books-i":
        "only 757 characters came out (one short page), not Nicholson's translation of Books I and II",
}


def main():
    clean = json.load(open(HERE / "work" / "clean_tr" / "_report.json"))
    blocks_left = {row["id"]: row["reason"] for row in csv.DictReader(open(HERE / "work" / "blocks_tr" / "_left_out.csv", encoding="utf-8"))}
    left_rows = []
    for built_report in sorted((HERE / "work" / "built_tr").glob("_report_tr-*.json")):
        name = built_report.stem.replace("_report_", "")
        pack = HERE / "work" / "blocks_tr" / f"{name}.jsonl.gz"
        lines = [json.loads(line) for line in gzip.open(pack, "rt", encoding="utf-8")]
        lines = [line for line in lines if line["id"] not in HELD_TR]
        dropped_after_review = []
        # Wikisource's licence line ("Tekst jest własnością publiczną…") is site furniture.
        for line in lines:
            for chapter in line["chapters"]:
                cleaned = LICENCE_LINE.sub("", chapter["body"]).rstrip()
                if cleaned != chapter["body"].rstrip():
                    dropped_after_review.append({"id": line["id"], "chapter": chapter["title"],
                                                 "why": "Wikisource licence line removed"})
                    chapter["body"] = cleaned
        for line in lines:
            drops = DROP_TR_CHAPTERS.get(line["id"], {})
            kept = [c for c in line["chapters"] if c["title"] not in drops]
            dropped_after_review += [{"id": line["id"], "chapter": c["title"], "why": drops[c["title"]]}
                                     for c in line["chapters"] if c["title"] in drops]
            line["chapters"] = kept
        target = HERE / "out" / f"{name}.jsonl.gz"
        if lines:  # a language with no work gets a report but no pack
            with gzip.open(target, "wt", encoding="utf-8") as handle:
                handle.writelines(json.dumps(line, ensure_ascii=False) + "\n" for line in lines)
        elif target.exists():
            target.unlink()
        packed = {line["id"] for line in lines}
        built = json.load(open(built_report))
        report = dict(built, built=[], chapters_left_out_after_review=dropped_after_review)
        for entry in built["built"]:
            work_id = entry[0]
            if clean.get(work_id, {}).get("hold"):
                report["short"].append([work_id, "held by clean_packs.py: " + "; ".join(clean[work_id]["hold"]), ""])
            elif work_id in blocks_left:
                report["short"].append([work_id, "research status: " + blocks_left[work_id], ""])
            elif work_id in HELD_TR:
                report["short"].append([work_id, "held back: " + HELD_TR[work_id], ""])
            elif work_id in packed:
                line = next(l for l in lines if l["id"] == work_id)
                report["built"].append([work_id, len(line["chapters"]), sum(len(c["body"]) for c in line["chapters"]),
                                        entry[3], entry[4]])
            if clean.get(work_id, {}).get("removed"):
                report["removed"].setdefault(work_id, {})["clean_packs"] = clean[work_id]["removed"]
        report["summary"] = {"built": len(report["built"]), "short": len(report["short"]),
                             "missing": len(report["missing"]), "rule_fails": len(report["rule_fails"]),
                             "characters": sum(e[2] for e in report["built"]), "words": sum(e[3] for e in report["built"])}
        json.dump(report, open(HERE / "out" / f"_report_{name}.json", "w"), ensure_ascii=False, indent=1)
        left_rows += [[e[0], "translations rule: " + e[1]] for e in report["rule_fails"]]
        left_rows += [[e[0], e[1]] for e in report["short"] if e[1].startswith(("research status", "held back"))]
        print(name, report["summary"])
    # The left-out list: Arabic and Persian rows as they are, translation rows replaced.
    path = HERE / "out" / "_left_out.csv"
    existing = [row for row in csv.reader(open(path, encoding="utf-8"))][1:] if path.exists() else []
    existing = [row for row in existing if not row[0].startswith("tr-")]
    with open(path, "w", encoding="utf-8", newline="") as handle:
        writer = csv.writer(handle)
        writer.writerow(["id", "reason"])
        writer.writerows(existing + left_rows)


if __name__ == "__main__":
    main()
