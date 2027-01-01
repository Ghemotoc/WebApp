"""Tests for pg_text's heading and list rules (made-up texts; no network, no pack files).
Usage: python3 -I test_pg_text.py"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pg_text  # noqa: E402

PROSE = ("In ancient days there lived a very noble King, and he became Overlord of all of Britain, and he was "
         "aided by two men who rendered him great assistance in all that he did. ") * 3
NOTE = "(1) This Tartar is called a man of the Tao, or faith of Buddha; it occurs several times in the sequel. " * 3


def chapters(text):
    return pg_text.one_book(text, "Text")


arthur = "\n\n".join([
    "LIST OF ILLUSTRATIONS", "_Head Piece--Foreword_                 151\n_The Enchanter Merlin_                154\n"
    "_Head Piece--Prologue_                155\n_Tail Piece--Prologue_                160",
    "[Illustration]", "[Illustration: The BOOK of KING ARTHUR]", "[Illustration] Prologue.", PROSE,
    "PART I", "The Winning of Kinghood", PROSE])
faxian = "\n\n".join(["CHAPTER I. FROM CH'ANG-GAN TO THE SANDY DESERT.", PROSE, "NOTES", NOTE,
                      "CHAPTER II. ON TO SHEN-SHEN AND THENCE TO KHOTEN.", PROSE, "NOTES", NOTE,
                      "CHAPTER XL.\nAFTER TWO YEARS TAKES SHIP FOR CHINA. DISASTROUS PASSAGE TO JAVA; AND\nTHENCE TO "
                      "CHINA; ARRIVES AT SHAN-TUNG; AND GOES TO NANKING. CONCLUSION\nOR L'ENVOI BY ANOTHER WRITER.",
                      PROSE, "NOTES", NOTE])
a = chapters(arthur)
f = chapters(faxian)
checks = [
    ("a picture line before a heading does not hide it, and the list ends at the first prose",
     a and a[0][0].rstrip(".") == "Prologue" and a[0][1].startswith("In ancient days")),
    ("the list itself does not come through", not any("Head Piece" in b for _, b in a)),
    ("the part after the prologue stays", any(t.startswith("PART I") for t, _ in a)),
    ("every '(1)' notes block stays, with its own chapter", sum(b.count("(1) This Tartar") for _, b in f) == 9
     and all("(1) This Tartar" in b for _, b in f)),
    ("a long chapter heading in capitals is a heading", any(t.startswith("CHAPTER XL.") for t, _ in f)),
    ("no chapter heading is left inside a notes block", not any("CHAPTER XL." in b for _, b in f)),
]
bad = [name for name, ok in checks if not ok]
for name, ok in checks: print("ok  " if ok else "FAIL", name)
print(f"{len(checks) - len(bad)} of {len(checks)} pass")
sys.exit(1 if bad else 0)
