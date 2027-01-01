"""block_start_escape keeps a line from starting a heading, list or quote by accident, and puts a
numbered line's backslash after its digits ("1\\. "), since "\\1." shows its backslash (1 Jan 2027).
Run: python3 -m unittest scripts/classics/eu-download/tools/test_block_start_escape.py
"""
import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "..", "..", "dec-load"))
from mdtools import block_start_escape, tidy_paragraph  # noqa: E402


class BlockStartEscape(unittest.TestCase):
    def test_numbered_line_keeps_its_number_visible(self):
        self.assertEqual(block_start_escape("1. One", "#-+"), "1\\. One")
        self.assertEqual(block_start_escape("1848. Then it came", "#-+"), "1848\\. Then it came")
        self.assertEqual(block_start_escape("x  \n12. Twelve", "#-+"), "x  \n12\\. Twelve")
        self.assertNotIn("\\1", block_start_escape("1. One", "#-+>"))

    def test_other_signs_keep_the_backslash_in_front(self):
        self.assertEqual(block_start_escape("# Not a heading", "#-+"), "\\# Not a heading")
        self.assertEqual(block_start_escape("- not a list", "#-+"), "\\- not a list")
        self.assertEqual(block_start_escape("> not a quote", "#-+>"), "\\> not a quote")
        self.assertEqual(block_start_escape("> stays", "#-+"), "> stays")

    def test_text_elsewhere_is_left(self):
        self.assertEqual(block_start_escape("In 1848. Then", "#-+"), "In 1848. Then")
        self.assertEqual(block_start_escape("1.5 metres", "#-+"), "1.5 metres")

    def test_tidy_paragraph_uses_it(self):
        self.assertEqual(tidy_paragraph("3. Three"), "3\\. Three")

    def test_pg_text_prose_uses_it(self):
        import pg_text
        lines = ["2. It was a long while before anyone in the house spoke of it again, for the winter had come early",
                 "and the roads were closed from the first week of November until the thaw in the spring."]
        self.assertTrue(pg_text.block_markdown(lines).startswith("2\\. It was"))


if __name__ == "__main__":
    unittest.main()
