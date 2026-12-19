"""Second clean-up of packed books (19 Dec 2026): bold written =like this= in the plain-text editions, wiki headings
written ==like this==, quotation marks typed ``like this'', and single wiki leftovers listed in ONE.
Books whose pack had loaded are copied to decrepair. Usage: leftovers.py <bulk folder> [save]
"""
import glob
import gzip
import json
import re
import sys

from code_tags import UNLOADED
from missing_pages import save

BOLD = re.compile(r"(?:^|(?<=[\s(\[“”\"'—–\-«„‘.,;/]))(?<!\[)=(?![=\s.,;:)\]])([^=|+{}<>]{1,600}?)(?<![\s=\[(])=(?=$|[\s)\].,;:!?“”\"'’—–\-»/])(?!\s*=)", re.M)
LONG = dict(zip("aeiouyAEIOUY", "āēīōūȳĀĒĪŌŪȲ")) | {"æ": "ǣ", "oo": "o͞o"}
SHORT = dict(zip("aeiouAEIOU", "ăĕĭŏŭĂĔĬŎŬ"))
HEAD = re.compile(r"(?m)^(={2,4}) ?\**([^=\n]{1,90}?)\**\s*={2,4}\s*$")
QUOTE = re.compile(r"\\?`\\?`((?:(?!\\?`\\?`|'')[^\n]|\n(?!\n)){1,3000}?)''")
SKIP = {"en-dec-native-life-in-south-africa", "en-dec-kants-prolegomena-to-any-future-metaphysics", "en-dec-st-pauls-epistles-to-the-colossians-and-philemon"}
ONE = {
    "de-fantasy-pieces-in-callot-s-manner": [("\\[\\[Bild:|220px\\]\\]\n\n", "")],
    "ja-dec-30c898e1cb": [("← \\[\\[../上|上\\]\\]\n\n", "")], "ja-dec-8f2089eab1": [("\\[\\[../下|下\\]\\] →\n\n", "")],
    "ca-the-piper-of-the-llobregat": [("{{gap}", "")], "es-the-angel-of-the-shadow": [("{{np}", "")],
    "fr-monsieur-lecoq": [("{{corr}dépite|dépité", "dépité")], "pt-leisure-hours": [("{{no ", "")],
    "pt-tales-and-fancies": [("{{espaço vertical}\n\n", "")], "nl-the-duke-of-alba-in-spain": [("{{nowiki /\\>\n\n", "")],
    "pt-the-crime-of-father-amaro": [("\\[\\[wikt:inefável|inefável\\]", "inefável")],
    "it-the-diary-of-one-of-garibaldi-s-thousand": [("\\[\\[w:Lajos Tüköry|Tuköry\\]", "Tuköry")],
    "uk-notes-of-a-snub-nosed-mephistopheles": [("\\[\\[ Автор:Гі де Мопассан|Мопасана\\]\\]", "Мопасана")],
    "zh-dec-ae1a0b84cd": [("\\[\\[w:|梅咯棱不爾厄", "梅咯棱不爾厄")],
}
for ident in ("ar-the-epistle-of-forgiveness", "ar-daughter-of-thought", "be-the-zhaleika", "el-kodros", "es-don-alvaro-or-the-force-of-fate"):
    ONE[ident] = [("\n\n|}", "")]


def tidy(text, ident, count):
    for old, new in ONE.get(ident, []):
        count["one"] += text.count(old)
        text = text.replace(old, new)
    text = re.sub(r"\x7f'\"\\?`UNIQ--ref-\w+-QINU\\?`\"'\x7f", "", text)
    text = re.sub(r"\\\[\\\[\.\./[^|\n]*?\|([^\]\n]*?)\\\]\\\]", r"\1", text)
    if ident in SKIP:
        return text
    text, n = HEAD.subn(lambda m: "\n### " + m[2].strip() + "\n", text)
    count["head"] += n
    text = re.sub(r"\n{3,}", "\n\n", text).strip() if n else text
    if "-dec-" in ident and not count["asia"]:
        def vowel(table):
            def one(m):
                count["vowel"] += m[1] in table
                return table.get(m[1], m[0])
            return one
        text = re.sub(r"\\\[=([^\]\\\n]{1,2})\\\]", vowel(LONG), text)
        text = re.sub(r"\\\[\)([^\]\\\n])\\\]", vowel(SHORT), text)
        found = [m for m in BOLD.finditer(text)]
        whole = sum(text[m.start() - 1:m.start()] in ("", "\n") and text[m.end():m.end() + 1] in ("", "\n", " ") for m in found)

        def bold(m):
            if (m[1].count("(") != m[1].count(")") or m[1].count("[") != m[1].count("]")) or count["all"] < 4 and not whole:
                return m[0]
            if not re.search(r"[^\W\d_]", m[1]) or "\n\n" in m[1] or "*" in m[1]:
                return m[0]
            count["bold"] += 1
            return "**" + m[1] + "**"
        text = BOLD.sub(bold, text)
    if len(re.findall(r"\\?`\\?`", text)):
        text, n = QUOTE.subn("“\\1”", text)
        count["quote"] += n
    return text


def main():
    folder, repair, show = sys.argv[1], [], "save" not in sys.argv
    for path in sorted(glob.glob(folder + "/works-*.jsonl.gz")):
        pack, works, hit = path.split("works-")[-1][:-9], [json.loads(line) for line in gzip.open(path, "rt", encoding="utf-8")], 0
        for work in works:
            ident, count, changed, seen = work.get("id") or "", {"one": 0, "head": 0, "bold": 0, "quote": 0, "vowel": 0, "asia": pack.startswith("decasia"), "all": 0 if pack.startswith("decasia") else sum(len(BOLD.findall(c["body"])) for c in work.get("chapters") or [])}, False, []
            for c in work.get("chapters") or []:
                new = tidy(c["body"], ident, count)
                if new != c["body"]:
                    if len(seen) < 3:
                        seen += [m[0][:70] for m in list(BOLD.finditer(c["body"]))[:2]] if "-dec-" in ident else [m[0].strip()[:60] for m in list(HEAD.finditer(c["body"]))[:2]]
                    c["body"], changed = new, True
            if changed:
                hit += 1
                print(pack, ident, {k: v for k, v in count.items() if v and k != 'all'}, seen[:3] if show else "")
                if pack not in UNLOADED:
                    repair.append(work)
        if hit and not show:
            save(path, works)
    path = folder + "/works-decrepair.jsonl.gz"
    rows = [json.loads(line) for line in gzip.open(path, "rt", encoding="utf-8")]
    ids = {w["id"] for w in repair}
    print("to decrepair", len(ids))
    if not show:
        save(path, [w for w in rows if w["id"] not in ids] + repair)


if __name__ == "__main__":
    main()
