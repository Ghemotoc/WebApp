"""decbatchnotesc (the coordinator, 1 Jan 2027): lost notes of the author or the translator, built like
decbatchnotes; each book's file says whose notes they are:
- Herschel, Preliminary Discourse (54897): the author's own book, no editor or translator on its title page.
- Verne, Sukelluslaivalla maapallon ympäri (48255): the translator's notes, signed "Suom. huom.", and Verne's own.
- The Nicomachean Ethics (8438), tr. Chase: note 20, "I have therefore retained the Greek term".
- Xenophon's Sportsman (1180) and Symposium (1181), tr. Dakyns: his notes, as in decbatchnotes.
Livy's notes whose Greek the file gives as question marks ("?e?? t??? t???") are left out.
Left for later: Goethe's Theory of Colours (its notes are numbered again in nearly every paragraph) and
Sallust (a chapter would pass 100,000 signs).
- Livy, books 1 to 8 (19725): "LITERALLY TRANSLATED, WITH NOTES AND ILLUSTRATIONS, BY D. SPILLAN, A.M. M.D."
argv: out.jsonl.gz [--dry] [--show id]"""
import gzip, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import build_decbatchnotes as B  # noqa: E402
from build_batchlostlines import whole  # noqa: E402
import notes_checks  # noqa: E402
from live_now import live  # noqa: E402

BOOKS = [
    ("en-dec-preliminary-discourse-on-the-study-of-natural-philosophy", [54897], "Herschel", "plain"),
    ("fi-dec-sukelluslaivalla-maapallon-ympari", [48255], "Verne and Joutsen", "plain"),
    ("en-dec-the-nicomachean-ethics-of-aristotle", [8438], "Chase", "plain"),
    ("en-dec-the-sportsman-on-hunting-a-sportsmans-manual-commonly-called", [1180], "Dakyns", "paren"),
    ("en-dec-the-symposium", [1181], "Dakyns", "paren"),
    ("en-dec-the-history-of-rome-books-01-to-08", [19725], "Spillan", "bracket"),
]
ONLY = {"en-dec-the-history-of-rome-books-01-to-08": lambda t: "??" not in t}  # the file's Greek came through as "?e?? t???"
NOT_NUMBERS = {}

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
