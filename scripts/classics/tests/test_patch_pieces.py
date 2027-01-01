"""Tests for check_patch in build-load-sql.py: changes that touch count as one piece of at most 30 characters
(made-up rows; no network). Usage: python3 -I test_patch_pieces.py"""
import importlib.util
import os

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location("build_load_sql", os.path.join(HERE, "..", "build-load-sql.py"))
bls = importlib.util.module_from_spec(spec); spec.loader.exec_module(bls)
A, B = "0" * 32, "1" * 32


def refused(changes, **extra):
    work = dict({"id": "x", "title": "X", "patch": [{"position": 1, "before_md5": A, "after_md5": B, "changes": changes}]}, **extra)
    try:
        bls.check_patch(work)
    except ValueError:
        return True
    return False


checks = [
    ("one change of 30 passes", not refused([[0, "", "x" * 30]])),
    ("one change of 31 is refused", refused([[0, "", "x" * 31]])),
    ("two separate changes of 30 pass", not refused([[0, "", "x" * 30], [5, "a", "y" * 30]])),
    ("two touching changes over 30 are refused", refused([[0, "a", "a" + "x" * 20], [1, "b", "y" * 20 + "b"]])),
    ("two inserts at one place over 30 are refused", refused([[4, "", "x" * 20], [4, "", "y" * 20]])),
    ("touching changes within 30 pass", not refused([[0, "a", "ab"], [1, "c", "cd"]])),
    ("three touching changes over 30 in old text are refused", refused([[0, "a" * 11, "b"], [11, "c" * 11, "d"], [22, "e" * 11, "f"]])),
    ("line ends a space apart pass", not refused([[3, "  \n", " "], [8, "  \n", " "]], no_revision="line_ends")),
    ("overlapping changes are still refused", refused([[0, "ab", "x"], [1, "b", "y"]])),
]
failed = [name for name, ok in checks if not ok]
for name, ok in checks:
    print("ok  " if ok else "FAIL", name)
raise SystemExit(1 if failed else 0)
