"""Layout checks on a packed book (Robert, 18 Dec 2026: "is every book logical and in order?").

Each check looks for one way text gets broken on its way from a scan or a Wikisource page:
  split      a prose paragraph that ends mid-sentence and goes on in the next paragraph
             (a scan page break or a Wikisource subpage break)
  hyphen     a word broken at a line end and left as "exam- ple" or "exam-\\nple"
  linebreak  single line breaks left inside a prose paragraph
  order      numbered chapters that go backwards or skip
  mojibake   quotes and dashes mangled by a wrong text encoding (â€™, Ã©, &quot;)
fix_body() repairs the mechanical ones (hyphen, linebreak, split, mojibake); order is only reported.
"""
import re
import sys
import json
import gzip
import glob
import os
import collections

VERSE_KINDS = {"poem", "poetry", "poems", "verse", "anthem", "hymn", "hymns", "carol", "carols", "song",
               "songs", "play", "drama", "scripture", "anthology"}
LOWER = r"a-zà-öø-ÿāăąćčďđēėęěğīįıķļłńņňōőœŕřśşšţťūůűųźżžа-яёєіїґ"
HYPHEN = re.compile(rf"(?<=[{LOWER}])-(?: |\n)(?=[{LOWER}]{{2,}})")
MOJIBAKE = re.compile(r"â€[™œ\x9d˜“”¦\"]|Ã[©¨ª«¢£§¡³º¼¶±]|&(?:quot|amp|#39|nbsp);")
MOJI_FIX = {"â€™": "’", "â€˜": "‘", "â€œ": "“", "â€\x9d": "”", "â€\"": "–", "â€”": "—", "â€¦": "…",
            "&quot;": '"', "&amp;": "&", "&#39;": "'", "&nbsp;": " "}
END = re.compile(r"[.!?…:;\"'”’»)\]—–*_]\s*$")
NUM = re.compile(r"^(?:chapter|chapitre|capítulo|capitolo|kapitel|глава|cap\.?|capitolul|book|livre|libro|part|partie)?\s*([ivxlcdm]+|\d+)\b[.:)]?", re.I)
ROMAN = {"i": 1, "v": 5, "x": 10, "l": 50, "c": 100, "d": 500, "m": 1000}


def roman(s):
    s = s.lower(); total = 0
    for a, b in zip(s, s[1:] + " "):
        v = ROMAN[a]; total += -v if b != " " and ROMAN.get(b, 0) > v else v
    return total


def stray_breaks(para):
    """A prose paragraph hard-wrapped like a printed page: three or more long lines joined by plain
    line breaks. Verse quoted inside prose keeps its breaks as Markdown hard breaks ("  " at the line
    end) and is left alone."""
    lines = para.split("\n")
    if len(lines) < 3 or any(l.endswith("  ") for l in lines[:-1]):
        return False
    return sum(len(l) for l in lines) / len(lines) > 55 and not any(l.lstrip().startswith(("|", "#", "-", "*", ">")) for l in lines)


def is_prose(work):
    return (work.get("kind") or "") not in VERSE_KINDS and work.get("category") != "poetry"


def checks(work):
    found = collections.Counter()
    prose = is_prose(work)
    numbers = []
    vocab = vocabulary(work)
    for chapter in work["chapters"]:
        body = chapter["body"]
        found["hyphen"] += len(broken_words(body, vocab))
        found["mojibake"] += len(MOJIBAKE.findall(body))
        if prose:
            paras = body.split("\n\n")
            for para in paras:
                if stray_breaks(para):
                    found["linebreak"] += 1
            for a, b in zip(paras, paras[1:]):
                if len(a) > 200 and not END.search(a) and re.match(rf"[{LOWER}]", b.lstrip()):
                    found["split"] += 1
        m = NUM.match(chapter["title"].strip())
        if m and len(work["chapters"]) > 3:
            numbers.append(int(m[1]) if m[1].isdigit() else roman(m[1]))
    for a, b in zip(numbers, numbers[1:]):
        if b < a and b != 1:
            found["order"] += 1
    return found


WORD = re.compile(rf"[{LOWER}]+", re.I)


def vocabulary(work):
    return set(w.lower() for c in work["chapters"] for w in WORD.findall(c["body"]))


def broken_words(body, vocab):
    """Line-end hyphens whose two halves make a word the book uses elsewhere ("vesti- dos" when
    "vestidos" is in the book). A dash between words ("-dijo don Quijote- esos") or a shared
    compound ("berg- och lågland") does not make such a word and is left alone."""
    hits = []
    for m in re.finditer(rf"([{LOWER}]+)-(?: |\n)([{LOWER}]{{2,}})", body, re.I):
        if (m[1] + m[2]).lower() in vocab:
            hits.append(m)
    return hits


def fix_body(body, prose, vocab=None):
    for bad, good in MOJI_FIX.items():
        body = body.replace(bad, good)
    if vocab is not None:
        for m in reversed(broken_words(body, vocab)):
            body = body[:m.start()] + m[1] + m[2] + body[m.end():]
    if not prose:
        return body
    paras = body.split("\n\n")
    out = []
    for para in paras:
        if stray_breaks(para):
            para = " ".join(l.strip() for l in para.split("\n"))
        if out and len(out[-1]) > 200 and not END.search(out[-1]) and re.match(rf"[{LOWER}]", para.lstrip()):
            out[-1] = out[-1].rstrip() + " " + para.lstrip()
        else:
            out.append(para)
    return "\n\n".join(out)


if __name__ == "__main__":
    total = collections.Counter(); books = collections.Counter(); examples = collections.defaultdict(list)
    for path in sys.argv[1:]:
        for line in gzip.open(path, "rt", encoding="utf-8"):
            work = json.loads(line)
            if "chapters" not in work:
                continue
            found = checks(work)
            total.update(found)
            for k, v in found.items():
                if v:
                    books[k] += 1
                    if len(examples[k]) < 4:
                        examples[k].append(work["id"])
    print(json.dumps({"instances": total, "books": books, "examples": examples}, ensure_ascii=False, indent=1))


def fix_work(work):
    """Repair a packed book in place; returns the counts of what was found before the repair."""
    found = checks(work)
    found["running_head"] = remove_running_heads(work)
    vocab = vocabulary(work)
    prose = is_prose(work)
    for chapter in work["chapters"]:
        chapter["body"] = fix_body(chapter["body"], prose, vocab)
    return found


# Running heads and folios left inside the text of a book made from scans ("de sa couverLE MAITRE DE
# FORGES 319 sation"): a run of capitals that repeats the book's or a chapter's title, with or without
# a page number, sitting between two lowercase letters in the middle of a sentence (18 Dec 2026).
UPPER = r"A-ZÀ-ÖØ-ÞĀĂĄĆČĎĐĒĖĘĚĞĪĮİĶĻŁŃŅŇŌŐŒŔŘŚŞŠŢŤŪŮŰŲŹŻŽА-ЯЁЄІЇҐ"
HEAD = re.compile(rf"(?<=[{LOWER},;:])[ \t]*(\d{{1,4}}[ \t]+)?([{UPPER}][{UPPER}'’.,\- \t]{{4,90}}?[{UPPER}.])([ \t]+\d{{1,4}})?[ \t]*(?=[ \t]?[{LOWER}])")


def plain(text):
    import unicodedata
    text = unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode().upper()
    return re.sub(r"[^A-Z]+", " ", text).strip()


def running_heads(work):
    titles = {plain(work.get("title") or "")} | {plain(c["title"]) for c in work["chapters"]}
    titles = {t for t in titles if len(t) >= 5}
    hits = []
    for index, chapter in enumerate(work["chapters"]):
        for m in HEAD.finditer(chapter["body"]):
            head = plain(m[2])
            # Only a head with a page number, or one glued to the word before it ("couverLE"): a
            # word printed in capitals for emphasis ("the HOLY SPIRIT") has neither.
            glued = m.start() == m.start(2) or chapter["body"][m.start(2) - 1] not in " \t"
            if not (m[1] or m[3] or glued):
                continue
            if len(head.replace(" ", "")) < 8:  # "B. C.", "A. M.", "B.M." are not heads
                continue
            words = set(head.split())
            if len(words) >= 2 and any(len(words & set(t.split())) >= max(2, 0.6 * len(t.split())) for t in titles):
                hits.append((index, m))
    return hits


def remove_running_heads(work):
    hits = running_heads(work)
    for index, m in reversed(hits):
        body = work["chapters"][index]["body"]
        work["chapters"][index]["body"] = body[:m.start()] + body[m.end():]
    return len(hits)
