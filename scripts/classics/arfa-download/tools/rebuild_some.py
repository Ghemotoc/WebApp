"""Rebuild chosen Arabic or Persian works and add them to the final packs (restart, 3 Dec 2026).

What it does: for the works named on the command line, runs the same build and word-for-word check as
tools/build_ws.py (build_work, finish_chapters, the grouping check, DROP_CHAPTERS), then the clean-up
the CONTENT thread made by hand on other works (scripts/classics/eu-download/editorial-fixes.csv on
claude/project-thread-ydoedu), done here by rule and listed per work:
  - Wikisource's licence lines (ar "نص هذا العمل في الملكية العامة", fa "این اثر در ایران، کشوری که");
  - the editors' errata tables ("### غلطنامه" to the next heading);
  - printed page numbers at the end of headings ("ص ۱۲").
The works that pass go through clean_packs.py and add_country_blocks.py on their own and are then
added to out/<lang>.jsonl.gz; every work already there stays byte for byte as it is. Works that fail
are listed with the reason and change nothing.

Who calls it: a person: python3 tools/rebuild_some.py <lang> <id> [<id> ...]
What comes next: commit; the CONTENT thread loads.
"""
import csv
import gzip
import json
import re
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_ws  # noqa: E402

HERE = Path(__file__).resolve().parents[1]
TOOLS = HERE.parent / "eu-download" / "tools"
LICENCE = {"ar": re.compile(r"(?s)\n*[^\n]*نص هذا العمل في \**الملكية العامة.*\Z"),
           "fa": re.compile(r"(?s)\n*[^\n]*این اثر در ایران، کشوری که.*\Z")}
ERRATA = re.compile(r"(?s)### غلط\s*‌?نامه\n.*?(?=\n### |\Z)")
PAGE_IN_HEADING = re.compile(r"(?m)^(### .*?) ?ص ?[۰-۹0-9]+$")


def editorial(language, chapters):
    """CONTENT's clean-up by rule; returns (chapters, [what was removed])."""
    removed = []
    for chapter in chapters:
        body = chapter["body"]
        new = LICENCE[language].sub("", body)
        if new != body:
            removed.append([chapter["title"], "Wikisource's licence line"])
        body, errata = ERRATA.subn("", new)
        if errata:
            removed.append([chapter["title"], "the editors' errata table"])
        body, pages = PAGE_IN_HEADING.subn(r"\1", body)
        if pages:
            removed.append([chapter["title"], f"{pages} printed page numbers in headings"])
        chapter["body"] = body.strip()
    return [c for c in chapters if c["body"]], removed


def build_one(language, work, meta, old_pack):
    """Build and check one work; returns (pack line, report entry) or (None, reason)."""
    raw = HERE / "raw" / "ws" / language / (work["id"] + ".json")
    if not raw.exists():
        return None, "not downloaded"
    record = json.load(open(raw))
    if record.get("missing"):
        return None, record.get("reason", "page not found")
    result = build_ws.build_work(work, record, language)
    if result["problems"]:
        return None, "; ".join(result["problems"][:3])
    for title, why in build_ws.DROP_CHAPTERS.get(work["id"], {}).items():
        result["chapters"] = [(t, b) for t, b in result["chapters"] if t != title]
    finished = build_ws.finish_chapters(result["chapters"])
    if not build_ws.grouping_kept_words(result["chapters"], finished):
        return None, "joining small chapters changed the text"
    finished, cleaned = editorial(language, finished)
    line = build_ws.work_record(work, language, finished, record["revid"], meta, old_pack.get(work["id"]))
    removed = dict(result["removed"])
    if result["dropped_pages"]:
        removed["pages_left_out_or_moved"] = result["dropped_pages"]
    if cleaned:
        removed["editorial_clean_up"] = cleaned
    if record.get("added_by_hand"):
        removed["parts_added_by_hand"] = record["added_by_hand"]
    entry = [work["id"], len(finished), sum(len(c["body"]) for c in finished), result["out_words"], work["origin"]]
    return line, (entry, removed)


def main(language, ids):
    plan = {w["id"]: w for w in json.load(open(HERE / "work" / "plan.json"))[language]}
    meta, old_pack = build_ws.load_meta(language), build_ws.load_old(language)
    temp = HERE / "work" / "rebuilt"
    temp.mkdir(parents=True, exist_ok=True)
    built, entries, failed = [], {}, []
    for work_id in ids:
        line, outcome = build_one(language, plan[work_id], meta, old_pack)
        if line is None:
            failed.append([work_id, outcome]); print(work_id, "FAILED:", outcome); continue
        built.append(line); entries[work_id] = outcome
        print(work_id, "built:", outcome[0][1], "chapters,", outcome[0][3], "words")
    if not built:
        return failed
    # Step 2: the cleaner and the country blocks, on the new works alone.
    pack = temp / f"{language}.jsonl.gz"
    with gzip.open(pack, "wt", encoding="utf-8") as handle:
        handle.writelines(json.dumps(l, ensure_ascii=False) + "\n" for l in built)
    subprocess.run([sys.executable, str(TOOLS / "clean_packs.py"), str(pack), "--out", str(temp / "clean"),
                    "--report", str(temp / "clean" / "_report.json")], check=True)
    subprocess.run([sys.executable, str(TOOLS / "add_country_blocks.py"), str(temp / "clean" / pack.name),
                    "--worldwide", str(HERE / "work" / "worldwide"), "--rows", str(HERE / "work" / "rows.json"),
                    "--rename", str(temp / "clean" / "_report.json"), "--out", str(temp / "blocks"),
                    "--free-from", str(HERE / "out" / "free-from_arfa.csv")], check=True)
    new_lines = [json.loads(x) for x in gzip.open(temp / "blocks" / pack.name, "rt", encoding="utf-8")]
    # Step 3: add them to the final pack; everything already there stays as it is.
    out_path = HERE / "out" / f"{language}.jsonl.gz"
    existing = [x for x in gzip.open(out_path, "rt", encoding="utf-8")]
    new_ids = {l["id"] for l in new_lines}
    kept = [x for x in existing if json.loads(x)["id"] not in new_ids]
    with gzip.open(out_path, "wt", encoding="utf-8") as handle:
        handle.writelines(kept + [json.dumps(l, ensure_ascii=False) + "\n" for l in new_lines])
    # Step 4: the report, the hold lists and the left-out list.
    report_path = HERE / "out" / f"_report_{language}.json"
    report = json.load(open(report_path))
    report["built"] = [b for b in report["built"] if b[0] not in new_ids] + [entries[i][0] for i in new_ids]
    report["short"] = [s for s in report["short"] if s[0] not in new_ids]
    for work_id in new_ids:
        report["removed"][work_id] = entries[work_id][1]
        report.setdefault("match", {})[work_id] = {"match": "yes"}
    report.setdefault("rebuilt_3_dec", []).extend(sorted(new_ids))
    lines_now = [json.loads(x) for x in gzip.open(out_path, "rt", encoding="utf-8")]
    report["summary"].update(built=len(lines_now), short=len(report["short"]),
                             characters=sum(len(c["body"]) for w in lines_now for c in w["chapters"]))
    json.dump(report, open(report_path, "w"), ensure_ascii=False, indent=1)
    left_path = HERE / "out" / "_left_out.csv"
    rows = [r for r in csv.reader(open(left_path, encoding="utf-8")) if r and r[0] not in new_ids]
    with open(left_path, "w", encoding="utf-8", newline="") as handle:
        csv.writer(handle).writerows(rows)
    print(language, "added", sorted(new_ids), "pack now", len(lines_now))
    return failed


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2:])
