"""Web and wiki code left in the text of packed books (19 Dec 2026): italics and bold become the platform's own,
scene-break tags become a scene break, every other tag goes and its words stay. Angle brackets a printed editor
set himself are left alone, so only known tag names count.
A changed book whose pack had already loaded is also copied to decrepair, so staging gets the clean text.
Usage: code_tags.py <bulk folder> <ids that stay out, comma separated, or -> [save]
"""
import glob
import gzip
import html
import json
import re
import sys

from missing_pages import save

NAMES = (r"i|b|em|strong|j|a|sup|sub|sc|small|span|div\w*|p|hr|h\d|lg|pic|onlyinclude|noinclude|references|poem|tb|nowiki|nonwiki|bockquote"
         r"|footer|article|right|bi|up|su|h|cp")
TAG = re.compile(r"\\?<(/?)(" + NAMES + r")((?:[\s=/][^<>]{0,400}?)?)\\?>", re.I)
PRINTED = {"la-dec-ab-urbe-condita", "la-dec-de-officiis-de-re-publica-in-catilinam", "la-dec-epistulae-morales-ad-lucilium",
           "la-dec-satyricon", "la-the-braggart-soldier", "la-the-golden-ass", "la-the-pot-of-gold", "ro-pseudo-kynegetikos",
           "en-dec-the-world-english-bible-web-complete", "en-dec-the-world-english-bible-web-psalms",
           "ro-dec-o-cercetare-critica-asupra-poeziei-romane", "ro-dec-originea-firea-si-destinul-neamului-romanesc",
           "es-dec-amado-nervo-selected-works"}
UNLOADED = set("""decasiag decbrhinos deccaribbean deccarols decfairy decgaiman decgallica dechymns declatam decmythsa decmythsb decnonfictiona
decnonfictionb decnonfictionc decreligiousa decreligiousb decreligiousc decroanth decromanian decrussiana decrussianb decsciencea decscienceb
decscifia decscifib decscific decscripturea decscriptureb decscripturec decspain decwomena decwomenb decpali decscriptured decrufix decsacred
decrepair histdoc decanthems""".split())
WORD = re.compile(r"\w")


def mark(text, names, sign):
    """<i>words</i> to *words*, each paragraph on its own, spaces and clinging punctuation kept outside."""
    def one(m):
        before, after, parts = m.string[m.start() - 1:m.start()], m.string[m.end():m.end() + 1], []
        for part in m[2].split("\n\n"):
            inner = part.strip()
            if not inner or "*" in inner or inner.startswith("#"):
                parts.append(part)
                continue
            lead, tail = part[:len(part) - len(part.lstrip())], part[len(part.rstrip()):]
            while inner and not WORD.match(inner[-1]) and WORD.match(after or " ") and not tail:
                tail, inner = inner[-1] + tail, inner[:-1]
            if not inner or (WORD.match(before or " ") and not WORD.match(inner[0])):
                parts.append(part)
                continue
            parts.append(lead + sign + inner + sign + tail)
        return "\n\n".join(parts)
    return re.sub(r"\\?<(" + names + r")(?:\s[^<>]*?)?\\?>(.*?)\\?</(?:" + names + r")\\?>", one, text, flags=re.S | re.I)


def clean(text, ident):
    text = re.sub(r"\\<Categorie:[^\n<>]*\\>", "", text)
    text = re.sub(r"\\?<A HREF=\"void\(null\);\"[^<>]*?\\?>\d+ ?(?:\\?</A\\?>)?", lambda m: "" if m[0].endswith(">") else " ", text)
    text = re.sub(r"\\?<PIC\\?>\.gif\\?</PIC\\?> ?", "", text).replace("【图】", "") if "PIC" in text else text
    text = re.sub(r"\\<notas\.htm\\>", "", text)
    text = text.replace("\\</noinclude\\> sconosciuta fino a quel punto. I suoi occhi potenti si dilatarono,", "")
    if "\\</noinclude\\>\n\n|-" in text:
        text = re.sub(r"(?m)^\|-?$\n*", "", text)
    text = re.sub(r"\\<lg n=\"(\w+)\"\\> *", r"\1 ", text)
    text = re.sub(r"\\</sup\\>⁄\\<sub\\>", "⁄", text)
    text = re.sub(r"(?<=\d)\\<sup\\>(?=\d)", " ", text)
    text = re.sub(r"\s*\\?<(?:tb|hr)\b[^<>]*?\\?>\s*", "\n\n* * *\n\n", text)
    text = mark(mark(text, "i|em", "*"), "b|strong", "**")
    text = TAG.sub("", text)
    if re.search(r"&(?:mdash|oelig|lt);", text):
        text = re.sub(r"&(?:mdash|oelig);", lambda m: html.unescape(m[0]), text).replace("&lt;", "\\<")
    return re.sub(r"\n{3,}", "\n\n", re.sub(r"(?m)^ (?=\S)", "", text) if "onlyinclude" in ident else text).strip()


def main():
    folder, skip, repair = sys.argv[1], set(sys.argv[2].split(",")), []
    for path in sorted(glob.glob(folder + "/works-*.jsonl.gz")):
        pack, works, hit = path.split("works-")[-1][:-9], [json.loads(line) for line in gzip.open(path, "rt", encoding="utf-8")], 0
        for work in works:
            ident = work.get("id")
            if ident in PRINTED or ident in skip:
                continue
            changed = False
            for c in work.get("chapters") or []:
                if not (TAG.search(c["body"]) or re.search(r"&(?:mdash|oelig|lt);|\\<(?:Categorie|notas)", c["body"])):
                    continue
                new = clean(c["body"], ident + ("onlyinclude" if "onlyinclude" in c["body"] else ""))
                if new != c["body"]:
                    c["body"], changed = new, True
            if changed:
                hit += 1
                empty = [c["title"] for c in work["chapters"] if not c["body"]]
                left = sum(len(TAG.findall(c["body"])) for c in work["chapters"])
                print(pack, ident, "EMPTY" if empty else "", empty or "", f"LEFT {left}" if left else "")
                if pack not in UNLOADED:
                    repair.append(work)
        if hit and "save" in sys.argv:
            save(path, works)
    path = folder + "/works-decrepair.jsonl.gz"
    rows = [json.loads(line) for line in gzip.open(path, "rt", encoding="utf-8")]
    ids = {w["id"] for w in repair}
    print("to decrepair", len(ids), sorted(ids & {w["id"] for w in rows}))
    if "save" in sys.argv:
        save(path, [w for w in rows if w["id"] not in ids] + repair)


if __name__ == "__main__":
    main()
