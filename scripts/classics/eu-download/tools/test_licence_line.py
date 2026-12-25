"""LICENCE_LINE removes a site's licence notice, never an author's sentence (25 Dec 2026).

The rule before took any line with "public domain" in one of its languages in its first 80
characters, and with it these sentences of the authors' own text, found in the packs.
Run: python3 -m unittest scripts/classics/eu-download/tools/test_licence_line.py
"""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_eu import LICENCE_LINE  # noqa: E402

AUTHORS_LINES = [
    "Siendo del dominio público la razón que asistía al autor, el juez lo absolvió por el primero de los motivos invocados.",
    "Nas imediações dessa cidade, um lugar apropriado de domínio público era reservado aos indigentes que se sentiam morrer.",
    "— Qual! O fato está no domínio público, não há por aí quem não o saiba.",
    "Nadie sabe como él sucesos interesantes que no pertenecen al dominio público, ni ninguno tiene en más estupendo grado la manía de preguntar.",
    "-Todo será del dominio público.",
]

NOTICES = [
    "*Tekst jest **własnością publiczną** (**public domain**). Szczegóły licencji na stronie autora: Jan Kochanowski.*",
    "*Tekst lub tłumaczenie polskie jest **własnością publiczną** (**public domain**), ponieważ prawa autorskie wygasły.*",
    "*Ten tekst nie podlega pod prawa autorskie. Jest zatem **własnością publiczną**.*",
    "Ця робота перебуває в суспільному надбанні в Україні, де авторське право діє протягом життя автора плюс 70 років.",
    "Робота перебуває в суспільному надбанні в Сполучених Штатах, тому що вона опублікована до 1 січня 1931 року.",
    "Автор помер у 1937 році, тому ця робота є в суспільному надбанні в тих країнах, де авторське право діє протягом *життя автора плюс 80 років чи менше*.",
    "*Овај текст је у јавном власништву у Србији, Сједињеним државама и свим осталим земљама.*",
    "This work is in the **public domain** in countries where the copyright term is the author's life plus 70 years or less.",
    "This work was published before January 1, 1931, and is in the **public domain** worldwide because the author died at least 100 years ago.",
    "This work is in the public domain in Russia according to article 1281 of Book IV of the Civil Code of the Russian Federation.",
    "*Tódalas obras orixinais deste autor atópanse no **dominio público**. Isto é aplicábel en **todo o mundo**.",
    "As traducións poden **non** estar en dominio público.*",
    "*La teksto estas **publika havaĵo** (**public domain**). Detaloj pri la licenco troviĝas ĉe la paĝo de la aŭtoro.*",
    "**Universal (CC0 1.0) Public Domain Dedication**",
    "Publiek domein",
    "Public domainPublic domainfalsefalse",
    "*Muzyka jest **własnością publiczną** (**public domain**). Szczegóły licencji na stronie kompozytora.*",
]


class LicenceLine(unittest.TestCase):
    def test_authors_sentences_stay(self):
        for line in AUTHORS_LINES:
            with self.subTest(line=line):
                text = "Before.\n\n" + line + "\n\nAfter."
                self.assertEqual(LICENCE_LINE.sub("", text), text)

    def test_site_notices_go(self):
        for line in NOTICES:
            with self.subTest(line=line):
                self.assertEqual(LICENCE_LINE.sub("", "Before.\n\n" + line + "\n\nAfter."), "Before.\n\n\nAfter.")


if __name__ == "__main__":
    unittest.main()
