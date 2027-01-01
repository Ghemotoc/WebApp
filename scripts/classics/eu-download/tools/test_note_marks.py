"""Wikisource note marks (coordinator, 1 Jan 2027): a piece of España en 1492 (es.wikisource, oldid 1338147).

convert_ws.drop_footnote_marks (since 4 Dec 2026) drops every raised mark that links to a note, and the
note with it; keep_author_footnotes (since 27 Dec 2026) keeps a note only when its text or mark says it is
the author's. España en 1492's notes carry no such sign, so both its marks and its notes went, and the space
the page set before each mark stayed: "pasadas» ." and "Cortes ,". Since 1 Jan 2027 close_space_before takes
that space out when a comma or a full stop follows; other signs keep theirs (French spacing).
Run: python3 -m unittest scripts/classics/eu-download/tools/test_note_marks.py
"""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import convert_ws  # noqa: E402

PAGE = ('<div class="mw-parser-output"><p>todo tan bien mirado y ordenado que parescia obra divina para remedio y '
        'ordenación de las desórdenes pasadas» <sup id="cite_ref-1" class="reference"><a href="#cite_note-1">'
        '<span class="cite-bracket">&#91;</span>1<span class="cite-bracket">&#93;</span></a></sup>. No parecerá '
        'exagerado este elogio después de leer el Ordenamiento de estas famosas Cortes <sup id="cite_ref-2" '
        'class="reference"><a href="#cite_note-2"><span class="cite-bracket">&#91;</span>2<span class="cite-bracket">'
        '&#93;</span></a></sup>, antes habrá que reconocer.</p><div class="mw-references-wrap"><ol class="references">'
        '<li id="cite_note-1"><span class="reference-text">Pulgar, Crónica, parte II, cap. XCV.</span></li>'
        '<li id="cite_note-2"><span class="reference-text">Cortes de Toledo de 1480.</span></li></ol></div></div>')


def text(author_notes):
    return " ".join(t for kind, t in convert_ws.page_items(PAGE, author_notes=author_notes) if kind == "block")


class NoteMarks(unittest.TestCase):
    def test_unsigned_notes_and_their_marks_go(self):
        for notes in (False, True):
            t = text(notes)
            self.assertNotIn("[1]", t); self.assertNotIn("Pulgar", t); self.assertNotIn("Toledo de 1480", t)

    def test_no_space_is_left_where_a_mark_went(self):
        t = text(False)
        self.assertIn("pasadas». No", t); self.assertIn("Cortes, antes", t)


    def test_french_spacing_stays(self):
        page = '<div class="mw-parser-output"><p>Il dit<sup class="reference"><a href="#cite_note-1">[1]</a></sup> ; puis partit.</p></div>'
        self.assertIn("dit ; puis", " ".join(t for k, t in convert_ws.page_items(page) if k == "block"))


if __name__ == "__main__":
    unittest.main()
