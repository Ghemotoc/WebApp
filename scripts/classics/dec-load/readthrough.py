"""Read-through of built books, one at a time, after the word-for-word check.

For each book it looks at the title, author, language, completeness and editor notes,
and writes works/<pack>/_readthrough.json: {id: {"ok": bool, "flags": [...], "head": ..., "tail": ...}}.
Books with flags wait (pack.py skips them) until they are fixed or dropped.

Usage: python3 readthrough.py <work dir> <pack> [<pack> ...]
"""
import check as check_mod
import json
import os
import re
import sys
import unicodedata

EDITOR_WORDS = re.compile(
    r"(?im)^\s*(?:#+\s*)?(?:editor'?s? (?:note|preface|introduction)|introduction by|edited by|"
    r"transcriber'?s? note|note de l'éditeur|nota del editor|anmerkung des herausgebers|"
    r"notă asupra ediției|notes? on the text|bibliography|bibliographie|index)\b"
)
FOOTNOTE_LEFT = re.compile(r"\[\d{1,3}\]|\[note \d+\]|↑")
WIKI_LEFT = re.compile(r"\{\{|\}\}|\[\[|\]\]|<ref|</?(?:div|span|table|br)\b", re.I)
CATALOGUE = re.compile(r"gutenberg|this e-?book|\be-?text\b|ebooksgratuits|books\.google|google books|transcriber", re.I)
OCR_NOISE = re.compile(r"(?!\\[\d#*_.-])\w*[\^{}\\|]\w*|\b[a-zà-ÿ]+\d+[a-zà-ÿ]+\b", re.I)

# Main script expected per language code (first letters of the Unicode name).
SCRIPTS = {
    "ru": "CYRILLIC", "uk": "CYRILLIC", "be": "CYRILLIC", "bg": "CYRILLIC", "sr": "CYRILLIC|LATIN", "mk": "CYRILLIC",
    "el": "GREEK", "ar": "ARABIC", "fa": "ARABIC", "ur": "ARABIC", "he": "HEBREW", "yi": "HEBREW", "arc": "HEBREW",
    "hi": "DEVANAGARI", "mr": "DEVANAGARI", "sa": "DEVANAGARI", "ne": "DEVANAGARI", "bn": "BENGALI",
    "ta": "TAMIL", "te": "TELUGU", "kn": "KANNADA", "ml": "MALAYALAM", "gu": "GUJARATI", "pa": "GURMUKHI",
    "th": "THAI", "ka": "GEORGIAN", "hy": "ARMENIAN", "zh": "CJK", "ja": "CJK|HIRAGANA|KATAKANA",
    "ko": "HANGUL|CJK", "mya": "MYANMAR", "my": "MYANMAR", "am": "ETHIOPIC", "km": "KHMER", "lo": "LAO",
    "si": "SINHALA", "bo": "TIBETAN",
}

THREE = {"rus": "ru", "ukr": "uk", "bel": "be", "bul": "bg", "srp": "sr", "mkd": "mk", "ell": "el", "grc": "el",
         "arb": "ar", "ara": "ar", "pes": "fa", "fas": "fa", "urd": "ur", "heb": "he", "hbo": "he", "hin": "hi",
         "ben": "bn", "tam": "ta", "tel": "te", "tha": "th", "kat": "ka", "hye": "hy", "zho": "zh", "cmn": "zh",
         "jpn": "ja", "kor": "ko", "amh": "am", "khm": "km", "lao": "lo", "sin": "si", "bod": "bo", "mar": "mr",
         "npi": "ne", "guj": "gu", "pan": "pa", "kan": "kn", "mal": "ml"}
SCRIPTS["cop"] = "COPTIC|GREEK"
# Assamese is written in the Bengali script, Odia in its own, Malay and Javanese in Latin or Jawi (18 Dec 2026).
SCRIPTS.update({"as": "BENGALI", "or": "ORIYA", "ms": "LATIN|ARABIC", "jv": "LATIN|JAVANESE|ARABIC"})
SCRIPTS["ron"] = SCRIPTS["ro"] = "LATIN|CYRILLIC"  # Romanian and Moldovan were printed in Cyrillic too
SCRIPTS["syc"] = "SYRIAC"
SCRIPTS["got"] = "GOTHIC"
SCRIPTS.update({"dz": "TIBETAN", "dv": "THAANA", "ti": "ETHIOPIC", "tg": "CYRILLIC", "mn": "CYRILLIC",
                "kk": "CYRILLIC", "ky": "CYRILLIC"})

SHORT_KINDS = {"poem", "fairy_tale", "short_story", ""}


def script_share(text, pattern):
    letters = [c for c in text[:20000] if c.isalpha()]
    if not letters:
        return 0.0
    hit = sum(1 for c in letters if re.match(pattern, unicodedata.name(c, "")))
    return hit / len(letters)


def latin_share(text):
    return script_share(text, "LATIN")


def look(work, check):
    flags = []
    body = "\n\n".join(c["body"] for c in work["chapters"])
    words = len(body.split())
    if (work.get("language") or "") in check_mod.UNSPACED:
        # No spaces between words: count characters, two to a word (a classical Chinese quatrain
        # of 20 characters is a whole poem, not "one word").
        words = len(check_mod.by_character(body.split())) // 2
    title = (work.get("title") or "").strip()
    author = (work.get("author") or "").strip()
    lang = work.get("language") or ""

    if not title:
        flags.append("no title")
    if not author:
        flags.append("no author")
    if title and author and title.lower() == author.lower():
        flags.append("title is the author's name")

    # Language: the text's script must match the language.
    expected = SCRIPTS.get(lang) or SCRIPTS.get(THREE.get(lang, ""))
    if expected:
        if script_share(body, expected) < 0.6:
            flags.append(f"text is not in the {lang} script")
    elif latin_share(body) < 0.6:
        flags.append(f"text is not in Latin script for {lang}")

    # Completeness.
    kind = work.get("kind") or ""
    anthem = any(source[0] == "anthem" for source in work.get("_source", []))
    unspaced = (work.get("language") or "") in check_mod.UNSPACED
    # A Tang quatrain is 20 characters, a memorial to the throne a few dozen: complete, not a stub.
    # Without spaces the floor is the builder's own 16 characters (8 "words").
    if words < (8 if unspaced else 40) and not anthem:  # an anthem is short by nature; the build already refuses an empty one
        flags.append(f"only {words} words")
    elif words < 400 and kind not in SHORT_KINDS:
        flags.append(f"only {words} words for a {kind}")
    if check:
        src = check.get("source_words") or 0
        if check.get("added"):
            flags.append(f"{check['added']} words not in the source")
        # An anthem's source is a whole page (notes, translations, other versions) from which the
        # official stanzas were picked, so words left out of it are expected.
        if src and check.get("left_out", 0) / src > 0.10 and not anthem:
            flags.append(f"{check['left_out']} of {src} source words left out")
    last = body.rstrip()[-200:]
    if re.search(r"(?i)(to be continued|continua|à suivre|fortsetzung folgt|va urma)\W*$", last):
        flags.append("ends with 'to be continued'")

    # Editor material and leftovers.
    if EDITOR_WORDS.search(body):
        flags.append("editor heading: " + EDITOR_WORDS.search(body).group(0).strip()[:60])
    if len(FOOTNOTE_LEFT.findall(body)) > 3:
        flags.append("footnote marks left in the text")
    if WIKI_LEFT.search(body):
        flags.append("wiki or HTML markup left in the text")
    if CATALOGUE.search(body):
        flags.append("catalogue wording in the text")
    tokens = body[:200000].split()
    noisy = sum(1 for t in tokens if OCR_NOISE.fullmatch(t.strip(".,;:!?«»“”\"'()")))
    if tokens and noisy / len(tokens) > 0.01:
        flags.append(f"scan errors: {noisy} odd words in the first {len(tokens)}")
    if re.search(r"https?://", body):
        flags.append("web address in the text")

    return {
        "ok": not flags,
        "flags": flags,
        "words": words,
        "title": title,
        "author": author,
        "language": lang,
        "head": body[:240],
        "tail": body[-240:],
    }


def main(work_dir, packs):
    for pack in packs:
        folder = os.path.join(work_dir, "works", pack)
        check_path = os.path.join(folder, "_check.json")
        checks = json.load(open(check_path, encoding="utf-8")) if os.path.exists(check_path) else {}
        out = {}
        for name in sorted(os.listdir(folder)):
            if name.startswith("_") or not name.endswith(".json"):
                continue
            work = json.load(open(os.path.join(folder, name), encoding="utf-8"))
            result = look(work, checks.get(work["id"]))
            out[work["id"]] = result
            mark = "ok" if result["ok"] else "WAIT " + "; ".join(result["flags"])
            print(f"{pack} {work['id']}: {mark}", flush=True)
        json.dump(out, open(os.path.join(folder, "_readthrough.json"), "w", encoding="utf-8"),
                  ensure_ascii=False, indent=1)
        bad = sum(1 for r in out.values() if not r["ok"])
        print(f"{pack}: {len(out) - bad} of {len(out)} read through clean, {bad} waiting", flush=True)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2:])
