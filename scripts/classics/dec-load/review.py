"""The read-through by a reader: what in a built book is not the author's.

  export <work dir> <pack> [ids...]   writes review/<pack>/in-NNN.jsonl, one outline per book: the
                                       chapters with their size, the paragraphs of the opening and
                                       closing chapters, and the start and end of every other chapter.
  apply  <work dir> <pack>            reads review/<pack>/out-*.jsonl and applies the cuts to the
                                       built books in works/<pack>/ (chapters and paragraphs that are
                                       an editor's, a transcriber's or a library's, never the author's),
                                       and records the verdicts in works/<pack>/_review.json.

A reader's line in out-NNN.jsonl:
  {"id": "...", "verdict": "ok" | "cut" | "bad",
   "drop_chapters": [2, 7],                      # chapter numbers from the outline
   "drop_paragraphs": [[0, "first words of the paragraph"], ...],
   "why": "one line"}
"bad" means the book cannot be fixed by cutting (garbled scan, wrong or incomplete work): it waits.
"""
import glob
import json
import os
import sys

EDGE = 40  # paragraphs shown in full (first 200 characters) for the opening and closing chapters


def paragraphs(body):
    return [p for p in body.split("\n\n") if p.strip()]


def outline(work):
    chapters = work["chapters"]
    out = []
    for number, chapter in enumerate(chapters):
        paras = paragraphs(chapter["body"])
        entry = {"n": number, "title": chapter["title"], "words": len(chapter["body"].split()),
                 "paragraphs": len(paras)}
        if number in (0, 1) or number >= len(chapters) - 2:
            shown = paras if len(paras) <= 2 * EDGE else paras[:EDGE] + ["[…]"] + paras[-EDGE:]
            entry["text"] = [p[:160] for p in shown]
        else:
            entry["start"] = chapter["body"][:120]
            entry["end"] = chapter["body"][-80:]
        out.append(entry)
    return {"id": work["id"], "title": work["title"], "author": work["author"],
            "language": work["language"], "source_url": work.get("source_url"), "chapters": out}


def export(work_dir, pack, ids, limit=90000):
    folder = os.path.join(work_dir, "works", pack)
    out_dir = os.path.join(work_dir, "review", pack)
    os.makedirs(out_dir, exist_ok=True)
    names = sorted(n for n in os.listdir(folder) if n.endswith(".json") and not n.startswith("_"))
    works = []
    for name in names:
        work = json.load(open(os.path.join(folder, name), encoding="utf-8"))
        if ids and work["id"] not in ids:
            continue
        works.append(outline(work))
    for old in glob.glob(os.path.join(out_dir, "in-*.jsonl")):
        os.remove(old)
    files, current, size = [], [], 0
    for item in works:
        line = json.dumps(item, ensure_ascii=False) + "\n"
        if current and size + len(line) > limit:
            files.append(current)
            current, size = [], 0
        current.append(line)
        size += len(line)
    if current:
        files.append(current)
    for number, lines in enumerate(files, 1):
        path = os.path.join(out_dir, f"in-{number:03d}.jsonl")
        open(path, "w", encoding="utf-8").write("".join(lines))
        print(path, len(lines), sum(len(l) for l in lines))


def apply(work_dir, pack):
    folder = os.path.join(work_dir, "works", pack)
    verdicts = {}
    for path in sorted(glob.glob(os.path.join(work_dir, "review", pack, "out-*.jsonl"))):
        for line in open(path, encoding="utf-8"):
            if line.strip():
                item = json.loads(line)
                verdicts[item["id"]] = item
    for work_id, item in verdicts.items():
        path = os.path.join(folder, work_id + ".json")
        if not os.path.exists(path):
            continue
        work = json.load(open(path, encoding="utf-8"))
        if work.get("_reviewed"):
            continue  # cuts already applied to this build
        drop_chapters = set(item.get("drop_chapters") or [])
        starts = {}
        for number, start in item.get("drop_paragraphs") or []:
            starts.setdefault(number, []).append(start.strip()[:60])
        kept = []
        for number, chapter in enumerate(work["chapters"]):
            if number in drop_chapters:
                continue
            if number in starts:
                paras = [p for p in paragraphs(chapter["body"])
                         if not any(p.strip().startswith(s) or p.strip()[:200].startswith(s) for s in starts[number])]
                chapter = dict(chapter, body="\n\n".join(paras))
            if chapter["body"].strip():
                kept.append(chapter)
        work["chapters"] = kept
        work["_reviewed"] = item.get("verdict", "ok")
        json.dump(work, open(path, "w", encoding="utf-8"), ensure_ascii=False)
        print(f"{work_id}: {item.get('verdict')} ({len(drop_chapters)} chapters, "
              f"{sum(len(v) for v in starts.values())} paragraphs cut) {item.get('why', '')}")
    json.dump({k: {"verdict": v.get("verdict"), "why": v.get("why", "")} for k, v in verdicts.items()},
              open(os.path.join(folder, "_review.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)




def auto(work_dir, pack, limit=5000):
    """Books that need no reader: a Wikisource or verse-corpus text under <limit> words whose
    automatic read-through is clean (a poem, a story, an anthem). Their verdict is "ok"."""
    folder = os.path.join(work_dir, "works", pack)
    readthrough = json.load(open(os.path.join(folder, "_readthrough.json"), encoding="utf-8"))
    out_dir = os.path.join(work_dir, "review", pack)
    os.makedirs(out_dir, exist_ok=True)
    taken = set()
    for path in glob.glob(os.path.join(out_dir, "out-*.jsonl")):
        taken |= {json.loads(l)["id"] for l in open(path, encoding="utf-8") if l.strip()}
    need, done = [], 0
    with open(os.path.join(out_dir, "out-auto.jsonl"), "a", encoding="utf-8") as handle:
        for work_id, result in sorted(readthrough.items()):
            if work_id in taken:
                continue
            work = json.load(open(os.path.join(folder, work_id + ".json"), encoding="utf-8"))
            kinds = {source[0] for source in work.get("_source", [])}
            if result["ok"] and result["words"] < limit and kinds <= {"ws", "bible"}:
                handle.write(json.dumps({"id": work_id, "verdict": "ok",
                                         "why": "short transcribed text, automatic read-through clean"}) + "\n")
                done += 1
            else:
                need.append(work_id)
    print(f"{pack}: {done} passed automatically, {len(need)} need the reader")
    return need


if __name__ == "__main__":
    if sys.argv[1] == "export":
        export(sys.argv[2], sys.argv[3], set(sys.argv[4:]))
    elif sys.argv[1] == "auto":
        need = auto(sys.argv[2], sys.argv[3])
        if need:
            export(sys.argv[2], sys.argv[3], set(need))
    else:
        apply(sys.argv[2], sys.argv[3])
