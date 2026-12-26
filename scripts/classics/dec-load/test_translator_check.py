"""Tests for translator_check (made-up rows and headers; no network).
Usage: python3 -I test_translator_check.py"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from translator_check import catalogue_translators, header_translators, refuse_reason, same_person  # noqa: E402

GREEK = "{{Κεφαλίδα\n | τίτλος = Αμλέτος\n | συγγραφέας = \n | μεταφραστής = [[Συγγραφέας:Ιάκωβος Πολυλάς|Ιάκωβος Πολυλάς]]\n}}"
ENGLISH = "{{header\n | title = Bliss\n | author = Anton Chekhov\n | translator = Marian Fell\n}}"
SWEDISH = "{{Titel|Trygg i min Jesu armar|Fanny Crosby|översättare=Erik Nyström|kommentar=Psalm nr 200}}"
LICENCE_ONLY = "{{Translation license|\n|original ={{PD-old}}\n|translation={{PD-India}}}}"
UNKNOWN = "{{header\n | title = Dotter Sion\n | translator = Okänd\n}}"
NONE = "{{header\n | title = Hamlet\n | author = William Shakespeare\n}}"

checks = [
    ("translator as author is refused",
     refuse_reason({"author": "Ιάκωβος Πολυλάς", "translator_name": ""}, header_translators(GREEK)) is not None),
    ("translator as author is refused even with the translator field filled",
     refuse_reason({"author": "Ιάκωβος Πολυλάς", "translator_name": "Ιάκωβος Πολυλάς"}, header_translators(GREEK)) is not None),
    ("an empty translator field is refused",
     "empty" in (refuse_reason({"author": "Anton Chekhov", "translator_name": ""}, header_translators(ENGLISH)) or "")),
    ("a credited translator passes",
     refuse_reason({"author": "Anton Chekhov", "translator_name": "Marian Fell"}, header_translators(ENGLISH)) is None),
    ("a positional Swedish header gives its translator",
     header_translators(SWEDISH) == ["Erik Nyström"]),
    ("a licence-only translation field names no translator",
     header_translators(LICENCE_ONLY) == []),
    ("an unknown translator names no one",
     header_translators(UNKNOWN) == []),
    ("a header without a translator passes",
     refuse_reason({"author": "William Shakespeare", "translator_name": ""}, header_translators(NONE)) is None),
    ("the Gutenberg catalogue's translator is read",
     catalogue_translators("Cox, Frances Elizabeth, 1812-1897 [Translator]") == ["Frances Elizabeth Cox"]),
    ("a catalogue author is not a translator",
     catalogue_translators("Jefferson, Thomas, 1743-1826") == []),
    ("a shared first name is not the same person", not same_person("Leo Tolstoy", "Leo Wiener")),
    ("a shorter form of the name is the same person", same_person("Yei Theodora Ozaki", "Yei Ozaki")),
    ("a one-word name matches only itself", same_person("魯迅", "魯迅") and not same_person("魯迅", "周作人")),
]
failed = [name for name, ok in checks if not ok]
for name, ok in checks:
    print(("ok   " if ok else "FAIL ") + name)
print(f"{len(checks) - len(failed)} of {len(checks)} passed")
sys.exit(1 if failed else 0)
