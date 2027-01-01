"""decbatchnotesb (the coordinator, 1 Jan 2027): the second notes file, built like decbatchnotes.
Cary's Apology, Crito and Phaedo: Cary's notes to the three dialogues ("  [7] text" under each FOOTNOTES
heading); the notes to the editor's (Brooks's) introduction to the Phaedo are not added.
Melmoth's Letters of Pliny: the notes signed "M." (Melmoth's own); the unsigned notes wait for the
coordinator's word on who wrote them (the book is "revised by F. C. T. Bosanquet").
Each lost note goes in the live layout "\\[7\\] text", among the chapter's live notes in number order, or at
the chapter's end when it has none. argv: out.jsonl.gz [--dry] [--show id]"""
import gzip, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import build_decbatchnotes as B  # noqa: E402
from build_batchlostlines import whole  # noqa: E402
import notes_checks  # noqa: E402
from live_now import live  # noqa: E402

BOOKS = [
    ("en-dec-apology-crito-and-phaedo-of-socrates", [13726], "Cary", "list"),
    ("en-dec-letters-of-pliny", [2811], "Melmoth", "return"),
]
ONLY = {"en-dec-letters-of-pliny": lambda t: re.search(r"(?:^|\s)M\.$", t.strip()) is not None}
NOT_NUMBERS = {"en-dec-apology-crito-and-phaedo-of-socrates": {str(n) for n in range(12, 25)}}  # the introduction's

_read = B.file_notes


def main():
    dry = "--dry" in sys.argv; show = sys.argv[sys.argv.index("--show") + 1] if "--show" in sys.argv else None
    L = live([b[0] for b in BOOKS]); out = []
    for rid, nums, who, style in BOOKS:
        assert not L[rid]["gone"], rid
        def reader(n, kind, rid=rid):
            f = _read(n, kind)
            keep = {k: [x for x in v if ONLY.get(rid, lambda t: True)(x[0])] for k, v in f.items()
                    if k not in NOT_NUMBERS.get(rid, set())}
            return {k: v for k, v in keep.items() if v}
        B.file_notes = reader
        o, new, plan, added, skipped = B.book(rid, nums, L, style)
        B.check(o, new, added)
        print(f"{rid}: {len(added)} words of {who}'s notes in {sum(len(b) for _, _, b in plan)} paragraphs, "
              f"{len(plan)} places; marks left without a note: {len(skipped)} {skipped[:12]}")
        if show == rid:
            for ci, pi, block in plan:
                ps = o["chapters"][ci]["body"].split("\n\n")
                print(f"  -- ch {ci + 1} '{o['chapters'][ci]['title'][:40]}' after: {ps[pi - 1][-80:]!r}")
                for p in block: print("     +", repr(p[:160]))
        notes_checks.stop(rid, o["chapters"], new, notes_checks.pg_source(nums))
        out.append(whole(o, new))
    B.file_notes = _read
    if not dry:
        with gzip.open(sys.argv[1], "wt", encoding="utf-8") as fh:
            for r in out: fh.write(json.dumps(r, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
