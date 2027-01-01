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
segala = "FIN\n\n\n\n\nÍNDICE DE NOMBRES PROPIOS\n\n\n" + "\n\n".join([ "En este índice hallará el lector: 1.º Los nombres propios, así personales como "
                      "geográficos, que figuran en el poema, tal como se escriben en griego; y así distinguirá, por ejemplo, "
                      "á Tetis, hija del Océano y madre de Aquiles, de Tetis, esposa del Océano.",
                      "ZELEA (Ζέλεια): Ciudad de la Tróade, al pie del Ida, II, 824; patria de Pándaro, IV, 103 y 121, "
                      "donde se veneraba á Apolo, II, 827; IV, 101 y 119; V, 105, 173 y 246; XIII, 46; XIV, 2."])
a = chapters(arthur)
s_ = chapters("CANTO I\n\n" + PROSE * 3 + "\n\nCANTO II\n\n" + PROSE * 3 + "\n\n" + segala)
f = chapters(faxian)
gorgon = ("CONTENTS:\n\n  TANGLEWOOD PORCH--Introductory to \u201cThe Gorgon\u2019s Head\u201d\n   THE GORGON\u2019S HEAD\n"
          "  TANGLEWOOD PORCH--After the Story\n\n\n\nThe author has long been of opinion that many of the classical myths\n"
          "were capable of being rendered into very capital reading for children.\n\n" + PROSE)
g = chapters(gorgon)
checks = [
    ("a picture line before a heading does not hide it, and the list ends at the first prose",
     a and a[0][0].rstrip(".") == "Prologue" and a[0][1].startswith("In ancient days")),
    ("the list itself does not come through", not any("Head Piece" in b for _, b in a)),
    ("the part after the prologue stays", any(t.startswith("PART I") for t, _ in a)),
    ("every '(1)' notes block stays, with its own chapter", sum(b.count("(1) This Tartar") for _, b in f) == 9
     and all("(1) This Tartar" in b for _, b in f)),
    ("an index is not a list that ends at running text", not pg_text.LIST_SECTION.match("ÍNDICE DE NOMBRES PROPIOS")
     and not pg_text.is_running_text(["En este índice hallará el lector: 1.º Los nombres propios, así personales como "
                                      "geográficos, que figuran en el poema, tal como se escriben en griego; y así "
                                      "distinguirá á Tetis, hija del Océano, de Tetis, esposa del Océano."])),
    ("a short first paragraph of prose after a contents list stays",
     g and g[0][1].startswith("The author has long been of opinion") and "TANGLEWOOD" not in g[0][1]),
    ("a long chapter heading in capitals is a heading", any(t.startswith("CHAPTER XL.") for t, _ in f)),
    ("no chapter heading is left inside a notes block", not any("CHAPTER XL." in b for _, b in f)),
]
bad = [name for name, ok in checks if not ok]
for name, ok in checks: print("ok  " if ok else "FAIL", name)
print(f"{len(checks) - len(bad)} of {len(checks)} pass")
sys.exit(1 if bad else 0)
