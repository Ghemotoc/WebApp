"""Write the briefs the blurb writers work from, one file per batch of works (CLASSICS-BULK-DEC).

Each built work needs what the earlier packs had: an SEO blurb in the work's own language, a
rating, its form (novel, short story, fairy tale, poem, play, essay), 1 to 3 genres and 1 to 6
tags from the tag vocabulary (content/classics/tags/vocabulary.txt and the seeded genres), and
the chapters that aren't the author's (title pages, an editor's introduction or notes, a
publisher's list) to leave out. This writes what a writer needs to decide: the row's details,
the chapter titles and the opening of the first chapters.
Usage: python3 meta_export.py <work dir> <pack> [<batch size>]
Output: <work dir>/meta/<pack>/in-<n>.jsonl (works that have no meta yet).
"""
import glob
import json
import os
import sys


def main(work_dir, pack, size=200):
    folder = os.path.join(work_dir, "works", pack)
    out_dir = os.path.join(work_dir, "meta", pack)
    os.makedirs(out_dir, exist_ok=True)
    done = set()
    for path in glob.glob(os.path.join(out_dir, "out-*.jsonl")):
        for line in open(path, encoding="utf-8"):
            try:
                done.add(json.loads(line)["id"])
            except (ValueError, KeyError):
                pass
    for old in glob.glob(os.path.join(out_dir, "in-*.jsonl")):
        os.remove(old)
    briefs = []
    for path in sorted(glob.glob(os.path.join(folder, "*.json"))):
        if os.path.basename(path).startswith("_"):
            continue
        work = json.load(open(path, encoding="utf-8"))
        if work["id"] in done:
            continue
        chapters = work["chapters"]
        briefs.append(dict(
            id=work["id"], title=work["title"], author=work["author"], author_died=work["author_died"],
            language=work["language"], group=work["group"], kind_from_list=work.get("kind") or "",
            first_published=work.get("first_published"), anthology=bool(work.get("anthology")),
            characters=sum(len(c["body"]) for c in chapters),
            chapters=[c["title"] for c in chapters[:60]] + ([f"... {len(chapters) - 60} more"] if len(chapters) > 60 else []),
            opening=[{"title": c["title"], "text": c["body"][:300]} for c in chapters[:4]]))
    for number, start in enumerate(range(0, len(briefs), size), 1):
        with open(os.path.join(out_dir, f"in-{number:03d}.jsonl"), "w", encoding="utf-8") as out:
            for brief in briefs[start:start + size]:
                out.write(json.dumps(brief, ensure_ascii=False) + "\n")
    print(f"{pack}: {len(briefs)} works need meta, in {-(-len(briefs) // size)} files")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2], int(sys.argv[3]) if len(sys.argv) > 3 else 200)
