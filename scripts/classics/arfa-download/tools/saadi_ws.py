"""Build Saadi's works from Foroughi's Kolliyat on fa.wikisource, one work per part (extra pass, 1 Dec 2026).

Why: the only edition of Saadi's complete works on fa.wikisource is Mohammad-Ali Foroughi's Kolliyat
(Tehran: Borukhim, 1316-1320 SH / 1937-41). Foroughi died in 1942, so the edition may be used (project
rule, 30 Nov 2026: the author and any named editor died in 1955 or earlier). The Kolliyat repeats works
packed on their own, so it is cut into its parts instead of packed whole:
    Golestan -> fa-golestan-the-rose-garden      Bustan -> fa-bustan-the-orchard
    Ghazals and the rest of that volume -> fa-saadi-ghazals
    Mava'ez (qasidas, elegies and more) -> fa-saadi-admonitions-mava-ez
    The treatises Foroughi lists as Saadi's own or attributed to him -> fa-saadi-treatises
Foroughi's own pages (introductions, variant readings, glossaries, indexes, errata, his life of Saadi)
and the pieces written by others about Saadi (Bistun's preface, the "three accounts") are left out and
listed. Each part goes through build_ws.build_work: the same reading-order rules and the same
word-by-word comparison with the source. It uses only pages already saved in raw/ (no requests).

Who calls it: a person, after tools/build_ws.py fa:
    python3 tools/saadi_ws.py
It rewrites work/built/fa.jsonl.gz and work/built/_report_fa.json in place (Saadi's works replaced or
added, works in build_ws.HELD_BACK removed). What comes next: tools/pack_ws.sh.
"""
import gzip
import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_ws  # noqa: E402

HERE = Path(__file__).resolve().parents[1]
KOLLIYAT = "کلیات سعدی"
EDITION = ("Wikisource, CC BY-SA 4.0; formatting adapted; edition: Kolliyat-e Sa'di, ed. Mohammad-Ali Foroughi "
           "(Tehran: Borukhim, 1316-1320 SH / 1937-41)")
# Foroughi's own pages and pages by others, by their last name part (never Saadi's text).
EDITORS_PAGES = {
    "مقدمه": "Foroughi's introduction", "نسخ بدل": "Foroughi's variant readings",
    "فهرست اسامی": "index of names", "لغات سخت": "Foroughi's glossary",
    "توضیح بعضی ابیات": "Foroughi's notes on some verses", "فهرست باب‌ها": "contents",
    "فهرست حکایت‌ها": "contents", "فهرست غزلیات": "contents", "تجدید نظر": "Foroughi's corrections",
    "شرح بعضی لغات": "Foroughi's glossary", "نام‌های خاص": "index of names", "غلطنامه": "errata",
    "ابیات ساقط": "Foroughi's list of verses missing from manuscripts", "شرح حال سعدی": "Foroughi's life of Saadi",
}
# (id, section page or pages, title, English title, kind)
PARTS = [
    ("fa-golestan-the-rose-garden", ["گلستان"], "گلستان", "The Rose Garden (Golestan)", "short stories"),
    ("fa-bustan-the-orchard", ["بوستان"], "بوستان", "The Orchard (Bustan)", "poetry"),
    ("fa-saadi-ghazals", ["غزلیات"], "غزلیات سعدی", "Ghazals", "poetry"),
    ("fa-saadi-admonitions-mava-ez", ["مواعظ"], "مواعظ سعدی", "Admonitions (Mava'ez)", "poetry"),
    ("fa-saadi-treatises", ["رساله نصیحةالملوک", "رساله عقل و عشق", "رساله انکیانو", "مجالس پنجگانه"],
     "رسائل سعدی", "Treatises (Rasa'il)", "essay"),
]
LEFT_OUT_PARTS = {"تقریرات ثلاثه": "written by others about Saadi (Foroughi's list, part 3)",
                  "مقدمه بیستون": "Bistun's preface to his arrangement of the Kolliyat, not Saadi's",
                  "فهرست رسائل": "contents"}


def section_record(kolliyat, names):
    """A record shaped like fetch_ws.py's for one part of the Kolliyat (its pages and their subpages)."""
    by_title = {page["title"]: page for page in kolliyat["subpages"]}
    if len(names) == 1:
        title = f"{KOLLIYAT}/{names[0]}"
        pages = [page for page in kolliyat["subpages"] if page["title"].startswith(title + "/")]
        # The part's page, then the Kolliyat's own contents: the Mava'ez page lists no parts
        # ("فصل‌ها جداگانه فهرست نشده"), and the Kolliyat's contents gives their order.
        return {"host": kolliyat["host"], "title": title, "revid": kolliyat["revid"],
                "html": by_title[title]["html"] + kolliyat["html"], "subpages": pages}
    # The treatises: separate pages, read in Foroughi's order, joined as one work.
    pages = [dict(by_title[f"{KOLLIYAT}/{name}"], depth=1) for name in names]
    return {"host": kolliyat["host"], "title": KOLLIYAT, "revid": kolliyat["revid"], "html": "",
            "subpages": pages, "treatises": True}


def build_part(work_id, names, title, english, kind, kolliyat, plan_rows, meta, old_pack):
    """Build one part; returns (pack line or None, report entry)."""
    record = section_record(kolliyat, names)
    # Foroughi's pages stay in the record while the reading order is worked out (his contents lists
    # give it), and build_work then leaves them out through EDITOR_PAGE (set in main()); listed here.
    left_out = [[page["title"], reason] for page in record["subpages"]
                for name, reason in EDITORS_PAGES.items() if page["title"].split("/")[-1] == name]
    row = dict(plan_rows.get(work_id, {}).get("row") or plan_rows["fa-collected-works-of-saadi-kolliyat"]["row"])
    row.update(title_original=title, title_english=english, kind=kind)
    work = {"id": work_id, "host": record["host"], "title": record["title"], "row": row, "author": row["author"]}
    if record.get("treatises"):
        # Separate treatises have no contents page of their own: Foroughi's order is the order above.
        result = {"chapters": [], "problems": [], "removed": {}, "dropped_pages": [], "source_words": 0, "out_words": 0}
        for page in record["subpages"]:
            name = page["title"].split("/")[-1]
            chapters, out_count, source_count, removed, difference = build_ws.convert_page(page, name, "بخش")
            result["out_words"] += out_count
            for removed_kind, count in removed.items():
                result["removed"][removed_kind] = result["removed"].get(removed_kind, 0) + count
            if difference:
                result["problems"].append(f"{page['title']}: first difference: {difference}")
            body = "\n\n".join(b if i == 0 else f"### {t}\n\n{b}" for i, (t, b) in enumerate(chapters))
            result["chapters"].append((name, body))
    else:
        result = build_ws.build_work(work, record, "fa")
    # One line per page: this script's reason for Foroughi's pages, build_work's for the rest.
    listed = {entry[0] for entry in left_out}
    result["dropped_pages"] = left_out + [entry for entry in result["dropped_pages"] if entry[0] not in listed]
    entry = {"id": work_id, "problems": result["problems"], "removed": result["removed"],
             "pages_left_out_or_moved": result["dropped_pages"], "words": result["out_words"]}
    if result["problems"]:
        return None, entry
    finished = build_ws.finish_chapters(result["chapters"])
    if not build_ws.grouping_kept_words(result["chapters"], finished):
        entry["problems"].append("joining small chapters changed the text")
        return None, entry
    old = old_pack.get(work_id)
    line = build_ws.work_record(work, "fa", finished, kolliyat["revid"], meta, old)
    line["title"] = title
    line["source_title"] = EDITION
    line["source_url"] = f"https://{record['host']}/w/index.php?oldid={kolliyat['revid']}"
    return line, entry


def main():
    # Foroughi's own pages, by exact name, join the editor pages build_work leaves out.
    names = "|".join(re.escape(name) for name in EDITORS_PAGES)
    build_ws.EDITOR_PAGE = re.compile(r"^(?:" + names + r")$|" + build_ws.EDITOR_PAGE.pattern)
    plan_rows = {w["id"]: w for w in json.load(open(HERE / "work" / "plan.json"))["fa"]}
    kolliyat = json.load(open(HERE / "raw" / "ws" / "fa" / "fa-collected-works-of-saadi-kolliyat.json"))
    meta, old_pack = build_ws.load_meta("fa"), build_ws.load_old("fa")
    built_path, report_path = HERE / "work" / "built" / "fa.jsonl.gz", HERE / "work" / "built" / "_report_fa.json"
    lines = [json.loads(line) for line in gzip.open(built_path, "rt", encoding="utf-8")]
    report = json.load(open(report_path))
    replaced = {part[0] for part in PARTS} | set(build_ws.HELD_BACK) | {"fa-collected-works-of-saadi-kolliyat"}
    # Step 1: take out the works this pass replaces and the works held back after review.
    lines = [line for line in lines if line["id"] not in replaced]
    report["built"] = [entry for entry in report["built"] if entry[0] not in replaced]
    report["short"] = [entry for entry in report["short"] if entry[0] not in replaced]
    for work_id, reason in build_ws.HELD_BACK.items():
        if work_id.startswith("fa-") and work_id not in {part[0] for part in PARTS}:
            report["short"].append([work_id, "held back: " + reason, ""])
    report["short"].append(["fa-collected-works-of-saadi-kolliyat",
                            "packed as its parts instead (Golestan, Bustan, ghazals, Mava'ez, treatises)", ""])
    report.setdefault("kolliyat_parts_left_out", [[f"{KOLLIYAT}/{name}", reason] for name, reason in LEFT_OUT_PARTS.items()])
    # Step 2: each part of the Kolliyat, checked word for word.
    for work_id, names, title, english, kind in PARTS:
        line, entry = build_part(work_id, names, title, english, kind, kolliyat, plan_rows, meta, old_pack)
        report["removed"][work_id] = {**entry["removed"], "pages_left_out_or_moved": entry["pages_left_out_or_moved"]}
        if line is None:
            report["short"].append([work_id, "; ".join(entry["problems"][:3]), f"{KOLLIYAT}/{names[0]}"])
            report["match"][work_id] = {"match": "no", "first_difference": entry["problems"][:1]}
            print(work_id, "SHORT", entry["problems"][:2])
            continue
        lines.append(line)
        report["match"][work_id] = {"match": "yes"}
        report["built"].append([work_id, len(line["chapters"]), sum(len(c["body"]) for c in line["chapters"]),
                                entry["words"], "kolliyat"])
        print(work_id, "built", len(line["chapters"]), "chapters", entry["words"], "words")
    with gzip.open(built_path, "wt", encoding="utf-8") as pack:
        for line in lines:
            pack.write(json.dumps(line, ensure_ascii=False) + "\n")
    json.dump(report, open(report_path, "w"), ensure_ascii=False, indent=1)
    # Step 3: the treatises are a new id: give it the Kolliyat's research row for its country blocks.
    rows = json.load(open(HERE / "work" / "rows.json"))
    kolliyat_row = next(r for r in rows["fa"] if r[0] == "fa-collected-works-of-saadi-kolliyat")
    if not any(r[0] == "fa-saadi-treatises" for r in rows["fa"]):
        rows["fa"].append(["fa-saadi-treatises"] + kolliyat_row[1:])
    json.dump(rows, open(HERE / "work" / "rows.json", "w"), ensure_ascii=False)


if __name__ == "__main__":
    main()
