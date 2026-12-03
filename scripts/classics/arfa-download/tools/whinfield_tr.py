"""Take Whinfield's notes out of his abridged Masnavi (tr-en, 3 Dec 2026).

Why: the CONTENT read-through found Whinfield's footnotes ("\\6. ..."), their markers in the text
("God willing,1 we", "Pure One! 2") and his "Note on Apocryphal Supplements to the Masnavi" in the work.
They are the translator's matter. Starting from the work as tools/build_tr.py built and checked it
(work/built_tr/tr-en.jsonl.gz), this script:
  1. cuts each chapter's notes block, from its "NOTES:" line to the chapter's end (the last chapter's block
     ends with the note on the apocryphal supplements, which goes with it);
  2. removes the markers of those notes: a number of 1 to 3 digits that is one of the chapter's note numbers,
     written straight after a word or a mark ("willing,1") or after a space at the end of a line ("near; 15");
  3. checks that nothing else changed: the text before and after differ only by the notes and the markers,
     taken out in order;
  4. replaces the work in work/built_tr/tr-en.jsonl.gz and lists the removals in its report entry.
Who calls it: a person: python3 tools/whinfield_tr.py, then bash tools/pack_tr.sh and tools/contents_ws.py.
"""
import difflib
import gzip
import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_ws  # noqa: E402

HERE = Path(__file__).resolve().parents[1]
WORK_ID = "tr-en-masnavi-i-ma-navi-abridged"
NOTE_LINE = re.compile(r"(?m)^\\?(\d{1,3})\. ")


def clean_chapter(body):
    """Returns (body without notes and markers, notes removed, markers removed)."""
    at = body.find("NOTES:")
    if at < 0:
        return body, 0, 0
    notes_block = body[at:]
    numbers = {int(n) for n in NOTE_LINE.findall(notes_block)}
    text = body[:at].rstrip()
    markers = 0

    def inline(match):
        nonlocal markers
        if int(match.group(2)) in numbers:
            markers += 1
            return match.group(1)
        return match.group(0)
    # A marker right after a word or a mark ("willing,1 we"), never inside a number ("1610").
    text = re.sub(r"([^\s\d\\])(\d{1,3})(?=[\s,;:.!?\"')\]]|$)", inline, text)
    # A marker after a space at the end of a verse line ("draws near; 15").
    text = re.sub(r"(?m)(\S) (\d{1,3})(?=  $|$)", inline, text)
    return text, len(numbers), markers


def main():
    pack = HERE / "work" / "built_tr" / "tr-en.jsonl.gz"
    lines = [json.loads(x) for x in gzip.open(pack, "rt", encoding="utf-8")]
    work = next(l for l in lines if l["id"] == WORK_ID)
    before = [w for c in work["chapters"] for w in build_ws.words(c["body"])]
    notes = markers = 0
    for chapter in work["chapters"]:
        chapter["body"], n, m = clean_chapter(chapter["body"])
        notes += n; markers += m
    after = [w for c in work["chapters"] for w in build_ws.words(c["body"])]
    # Step 3: only deletions, and every deleted word is a note's or a marker's.
    matcher = difflib.SequenceMatcher(None, before, after, autojunk=False)
    for tag, i1, i2, j1, j2 in matcher.get_opcodes():
        # A marker run into its word ("willing1" as one token) leaves the word: the same word minus digits.
        if tag == "replace" and i2 - i1 == j2 - j1 and all(
                re.fullmatch(re.escape(b) + r"\d{1,3}", a) for a, b in zip(before[i1:i2], after[j1:j2])):
            continue
        if tag not in ("equal", "delete"):
            raise SystemExit(f"the clean-up changed the text: {tag} {before[i1:i2][:10]} -> {after[j1:j2][:10]}")
    print(f"{notes} notes and {markers} markers removed; {len(before)} -> {len(after)} words")
    with gzip.open(pack, "wt", encoding="utf-8") as handle:
        handle.writelines(json.dumps(l, ensure_ascii=False) + "\n" for l in lines)
    report_path = HERE / "work" / "built_tr" / "_report_tr-en.json"
    report = json.load(open(report_path))
    report["removed"].setdefault(WORK_ID, {})["translator_notes"] = (
        f"{notes} footnotes and their {markers} markers in the text; the 'Note on Apocryphal Supplements to the "
        "Masnavi' at the end (Whinfield's)")
    for entry in report["built"]:
        if entry[0] == WORK_ID:
            entry[2] = sum(len(c["body"]) for c in work["chapters"]); entry[3] = len(after)
    json.dump(report, open(report_path, "w"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
