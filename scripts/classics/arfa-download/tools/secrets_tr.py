"""Rebuild Nicholson's The Secrets of the Self (Iqbal's Asrar-i Khudi) without scan line numbers (3 Dec 2026).

Why: the CONTENT read-through found the printed book's verse line numbers run into the text ("545Conquest",
"810 Build") and "Part 8" placed at the end. This script:
  1. builds the work with the same tools and word-for-word check as tools/build_tr.py; "Part 8", which the
     contents list leaves out, now goes between Part 7 and Part 9 (build_ws.order_pages, by number);
  2. then removes the line numbers: a number at the start of a verse line that is a multiple of 5 and
     within 60 of the last one removed (the scan's running count, 5, 10, 15 ..., misprints included).
     Any other number stays;
  3. sets each section's Roman numeral on its own line ("VI*A tale ...*" -> "VI" then the argument);
  4. checks that the text is the source's, word for word, apart from the numbers it removed;
  5. replaces the work in work/built_tr/tr-en.jsonl.gz and its report entry.
Who calls it: a person: python3 tools/secrets_tr.py, then bash tools/pack_tr.sh.
"""
import gzip
import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_ws  # noqa: E402
import build_tr  # noqa: E402

HERE = Path(__file__).resolve().parents[1]
WORK_ID = "tr-en-the-secrets-of-the-self"
LINE_NUMBER = re.compile(r"^(\d{1,4}) ?(?=\S)")


def strip_line_numbers(chapters):
    """Remove the scan's running line count from the start of verse lines; returns (chapters, numbers removed)."""
    last, removed, out = 0, [], []
    for title, body in chapters:
        lines = []
        for line in body.split("\n"):
            match = LINE_NUMBER.match(line)
            if match:
                number = int(match.group(1))
                # The scan's count, with its own misprints ("245" where 235 belongs, a "590" twice):
                # a multiple of 5 within 60 of the last number removed.
                if number % 5 == 0 and abs(number - last) <= 60:
                    last = number
                    removed.append(number)
                    line = line[match.end():]
            lines.append(line)
        text = "\n".join(lines)
        # A section's Roman numeral and its italic argument share a line in the source.
        text = re.sub(r"(?m)^([IVXLC]+)\*", r"\1\n\n*", text)
        out.append((title, text))
    return out, removed


def main():
    # The same set-up as build_tr.main(): the translator's pages are left out by name.
    build_ws.EDITOR_PAGE = re.compile(build_tr.TRANSLATORS_MATTER.pattern + "|" + build_ws.EDITOR_PAGE.pattern, re.I)
    build_ws.convert_ws.EDITOR_PAGES = re.compile(r"(?!)")
    plan = {w["id"]: w for w in json.load(open(HERE / "work" / "plan_tr.json"))}
    work = plan[WORK_ID]
    work = dict(work, row=dict(work["row"], title_original=work["row"]["translated_title"]))
    record = json.load(open(HERE / "raw" / "ws" / "tr-en" / f"{WORK_ID}.json"))
    result = build_ws.build_work(work, record, "en")
    if result["problems"]:
        raise SystemExit("; ".join(result["problems"][:3]))
    chapters, dropped = build_tr.drop_translators_chapters(result["chapters"])
    source_words = [w for _, body in chapters for w in build_ws.words(body)]
    chapters, numbers = strip_line_numbers(chapters)
    # Word check: the text after the clean-up is the checked text minus the removed numbers, in order.
    # A number run into a word ("545Conquest") is one token, so the check works on the letters: the
    # source's letters with each removed number taken out, in order, must equal the cleaned text's.
    after = [w for _, body in chapters for w in build_ws.words(body)]
    letters, position, kept = "".join(source_words), 0, []
    for number in numbers:
        at = letters.index(str(number), position)
        kept.append(letters[position:at])
        position = at + len(str(number))
    kept.append(letters[position:])
    if "".join(kept) != "".join(after):
        raise SystemExit("word check failed after removing the line numbers")
    finished = build_ws.finish_chapters(chapters)
    if not build_ws.grouping_kept_words(chapters, finished):
        raise SystemExit("joining changed the text")
    row = work["row"]
    year = int(re.search(r"\d{4}", row["translation_published_year"]).group())
    line = {"id": WORK_ID, "title": row["translated_title"].strip(), "author": row["author"].strip(),
            "author_died": int(re.search(r"\d{4}", row["author_death_year"]).group()), "language": "en",
            "kind": "poem", "category": "poetry", "rating": None, "first_published": year, "blurb": "",
            "translator": row["translator"].strip(),
            "source_title": f"Wikisource, CC BY-SA 4.0; formatting adapted; translated by {row['translator'].strip()} ({year})",
            "source_url": f"https://{work['host']}/w/index.php?oldid={record['revid']}", "chapters": finished}
    pack = HERE / "work" / "built_tr" / "tr-en.jsonl.gz"
    lines = [json.loads(x) for x in gzip.open(pack, "rt", encoding="utf-8")]
    lines = [l for l in lines if l["id"] != WORK_ID] + [line]
    with gzip.open(pack, "wt", encoding="utf-8") as handle:
        handle.writelines(json.dumps(l, ensure_ascii=False) + "\n" for l in lines)
    report_path = HERE / "work" / "built_tr" / "_report_tr-en.json"
    report = json.load(open(report_path))
    report["built"] = [b for b in report["built"] if b[0] != WORK_ID] + [
        [WORK_ID, len(finished), sum(len(c["body"]) for c in finished), len(after), "linked"]]
    report["short"] = [s for s in report["short"] if s[0] != WORK_ID]
    report["removed"][WORK_ID] = dict(result["removed"], pages_left_out_or_moved=result["dropped_pages"],
                                      chapters_left_out=dropped,
                                      scan_line_numbers=f"{len(numbers)} removed ({numbers[0]} to {numbers[-1]})" if numbers else "none")
    report["match"][WORK_ID] = {"match": "yes"}
    json.dump(report, open(report_path, "w"), ensure_ascii=False, indent=1)
    print(len(finished), "chapters;", len(numbers), "line numbers removed;", [c["title"] for c in finished])


if __name__ == "__main__":
    main()
