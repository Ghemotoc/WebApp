"""Write the final reports of the Arabic and Persian packs (Job 2, 1 Dec 2026).

What it does: joins three reports into out/_report_<lang>.json, one per language:
  - work/built/_report_<lang>.json (tools/build_ws.py): built, short (with the reason), missing,
    the furniture removed per work (in words, by kind) and the pages left out;
  - work/clean/_report.json (../eu-download/tools/clean_packs.py): furniture clean_packs removed,
    and works it held back (moved from built to short);
  - out/_left_out.csv (add_country_blocks.py): works with no loadable research row (moved to short).
It also lists the old works (in ../eu-download/out/<lang>.jsonl.gz) that are not in the new pack.

Who calls it: tools/pack_ws.sh, last.
What comes next: the CONTENT thread's word-for-word read-through and the loader.
"""
import csv
import gzip
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parents[1]
EU = HERE.parent / "eu-download"


def main(languages):
    clean = json.load(open(HERE / "work" / "clean" / "_report.json"))
    left_out = {}
    left_path = HERE / "out" / "_left_out.csv"
    if left_path.exists():
        for row in csv.DictReader(open(left_path, encoding="utf-8")):
            left_out[row["id"]] = row["reason"]
    # Works held back by hand (build_ws.HELD_BACK: removed after review, edition reasons) join the
    # left-out list beside the works with no loadable research row.
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    import build_ws
    with open(left_path, "a", encoding="utf-8", newline="") as handle:
        writer = csv.writer(handle)
        for work_id, reason in build_ws.HELD_BACK.items():
            if work_id not in left_out:
                writer.writerow([work_id, reason])
    for language in languages:
        built = json.load(open(HERE / "work" / "built" / f"_report_{language}.json"))
        packed = {json.loads(line)["id"] for line in gzip.open(HERE / "out" / f"{language}.jsonl.gz", "rt", encoding="utf-8")}
        report = {"built": [], "short": list(built["short"]), "missing": list(built["missing"]),
                  "removed": built["removed"], "reused_old_text": built["reused_old_text"],
                  "no_rating": built["no_rating"], "match": built.get("match", {})}
        # Step 1: works the cleaner or the blocks step held back move to "short" with the reason.
        for entry in built["built"]:
            work_id = entry[0]
            held = clean.get(work_id, {}).get("hold")
            if held:
                report["short"].append([work_id, "held by clean_packs.py: " + "; ".join(held), ""])
            elif work_id in left_out:
                report["short"].append([work_id, "research status: " + left_out[work_id], ""])
            elif work_id in packed:
                report["built"].append(entry)
            # Step 2: what clean_packs.py removed, beside build_ws.py's own list.
            if clean.get(work_id, {}).get("removed"):
                report["removed"].setdefault(work_id, {})["clean_packs"] = clean[work_id]["removed"]
        # Step 3: old works that are not in the new pack, so the loader knows what changes.
        old_ids = {json.loads(line)["id"] for line in gzip.open(EU / "out" / f"{language}.jsonl.gz", "rt", encoding="utf-8")}
        report["old_works_dropped"] = sorted(old_ids - packed)
        report["summary"] = {"built": len(report["built"]), "short": len(report["short"]),
                             "missing": len(report["missing"]),
                             "characters": sum(entry[2] for entry in report["built"]),
                             "words": sum(entry[3] for entry in report["built"])}
        json.dump(report, open(HERE / "out" / f"_report_{language}.json", "w"), ensure_ascii=False, indent=1)
        print(language, report["summary"], "old works dropped:", len(report["old_works_dropped"]))


if __name__ == "__main__":
    main(sys.argv[1:])
