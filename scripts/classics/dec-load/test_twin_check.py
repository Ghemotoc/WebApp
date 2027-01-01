"""Tests for twin_check's rename rule (made-up rows; no network, no pack files).
Usage: python3 -I test_twin_check.py"""
import io, os, sys, contextlib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import twin_check  # noqa: E402

BODY = "Once upon a time there was a prince with very small feet. " * 20


def book(i, title, author="A. Writer", **extra):
    return dict(id=i, title=title, author=author, language="en", source_url=f"https://example.org/{i}",
                chapters=[{"title": "I", "body": BODY + i}], **extra)


def refused(loaded, checked):
    packs = {"old": loaded, "new": checked}
    twin_check.rows_of = lambda p: packs[p]
    with contextlib.redirect_stdout(io.StringIO()):
        return twin_check.main(["old", "--", "new"]) == 1


renamed = book("b1", "The Whole Volume", was_title="The First Story")
checks = [
    ("a new title without was_title is a twin", refused([book("b1", "The First Story")], [book("b1", "The Whole Volume")])),
    ("was_title naming the one live book passes", not refused([book("b1", "The First Story")], [renamed])),
    ("was_title naming two live books is refused",
     refused([book("b1", "The First Story"), book("b9", "The First Story")], [renamed])),
    ("was_title is refused when a live book already has the new title",
     refused([book("b1", "The First Story"), book("b7", "The Whole Volume")], [renamed])),
    ("was_title naming no live book is refused", refused([book("b1", "Another Story")], [renamed])),
    ("was_title by another author is refused",
     refused([book("b1", "The First Story", author="B. Other")], [renamed])),
    ("the same title still passes", not refused([book("b1", "The First Story")], [book("b1", "The First Story")])),
]
failed = [name for name, ok in checks if not ok]
for name, ok in checks:
    print(("ok   " if ok else "FAIL ") + name)
print(f"{len(checks) - len(failed)} of {len(checks)} passed")
sys.exit(1 if failed else 0)
