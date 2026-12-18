"""Word-for-word check of the December classics against their downloads (CLASSICS-BULK-DEC).

Robert's rule (30 Nov 2026, again 16 Dec 2026): a classic's text is its source's text and only
the formatting may change. This reads each source again, independently of the converters
(sources-fix/check_word_for_word.py's reading of a Wikisource page; the catalogue file between
its header and footer; the OCR text; the corpus lines) and checks that every word of the work
appears in the source, in the same order. Words the work has and the source lacks are "added":
any added word fails the work. Words left out (title pages, editors' pages, notes) are counted
but allowed, since leaving those out is the rule.
Normalised on both sides, as formatting: letter case, quote marks, numbers, soft hyphens, a word
broken at a line end, and (Russian) the 1918 spelling reform that build_eu applies.
Usage: python3 check.py <work dir> <pack> [<pack> ...]
Output: <work dir>/works/<pack>/_check.json {id: {"words", "added", "left_out", "sample"}} and a
one-line summary per pack.
"""
import glob
import json
import os
import re
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "..", "sources-fix"))
sys.path.insert(0, os.path.join(HERE, "..", "eu-download", "tools"))
from check_word_for_word import words as base_words, source_text  # noqa: E402


def words(text):
    """check_word_for_word's words, with underscores (the catalogue's italic marks) as spaces."""
    # Apostrophes go too: "Swinburne's" and a source read as "swinburne s" then join below.
    # A superscript ordinal ("1<sup>o</sup>", "4<sup>e</sup>") comes out as "1o" from the builder and as
    # "1 o" from the source reader, whose word list leaves bare numbers out: both become "o".
    out = []
    for word in base_words(text.replace("_", " ").replace("’", "'")):
        word = word.replace("'", "")
        ordinal = re.fullmatch(r"(\d+)(o|e|er|re|me|a|os|as|st|nd|rd|th)", word)
        out.append(ordinal.group(2) if ordinal else word)
    return out
from fetch_ws import page_key  # noqa: E402
import pg_text  # noqa: E402

WINDOW = 4000


CREDIT_LINE = re.compile(r"(?im)^[ \t]*(letra|melodia|m[úu]sica|arranjo|harmoniza[çc][ãa]o|composi[çc][ãa]o|instrumenta[çc][ãa]o)(\s+e\s+m[úu]sica)?\s*(por|de)?\s*[:\-–]?[^\n]{0,90}$")


def page_words(work_dir, host, page, language):
    record = json.load(open(os.path.join(work_dir, "raw", "ws", page_key(host, page) + ".json"), encoding="utf-8"))
    found = []
    for html in [record.get("html", "")] + [sub["html"] for sub in record.get("subpages", [])]:
        if not html:
            continue
        # Licence banners and editors' notice boxes are the site's, not the text: the builder leaves
        # them out, so the source side drops them too (carols and hymns, 17 Dec 2026).
        from bs4 import BeautifulSoup
        if "ambox" in html or "licenseContainer" in html:
            soup = BeautifulSoup(html, "html.parser")
            for box in soup.select(".licenseContainer, table.ambox, table.metadata, .mbox-text"):
                box.decompose()
            html = str(soup)
        if language == "pt" and "Letra" in html:
            # The page header's credits ("Letra por …", "Melodia por …") sit in <i> tags next to
            # the title: they name the authors, so the source side leaves them out (18 Dec 2026).
            from bs4 import BeautifulSoup
            soup = BeautifulSoup(html, "html.parser")
            for tag in soup.find_all("i"):
                if CREDIT_LINE.match(tag.get_text(" ").strip()):
                    tag.decompose()
            html = str(soup)
        with tempfile.NamedTemporaryFile("w", suffix=".html", delete=False, encoding="utf-8") as handle:
            handle.write(html)
        try:
            text = source_text(handle.name)
        finally:
            os.unlink(handle.name)
        if language == "pt":
            # A hymn page opens with its credits ("Letra por …", "Melodia por …"): they name the
            # authors and are not part of the hymn, so the source side drops them too (18 Dec 2026).
            text = CREDIT_LINE.sub("", text)
        if language == "ru":
            import build_eu
            text = build_eu.modern_russian(text)[0]
        found += words(text)
    return found


def source_words(work_dir, work):
    found = []
    for source in work.get("_source", []):
        kind = source[0]
        if kind == "ws":
            found += page_words(work_dir, source[1], source[2], work["language"])
        elif kind == "pg":
            raw = open(os.path.join(work_dir, "raw", "pg", f"{source[1]}.txt"), encoding="utf-8", errors="replace").read()
            text = pg_text.strip_catalogue(raw)
            found += words(text)
        elif kind == "anthem":
            record = json.load(open(os.path.join(work_dir, "raw", "anthem", source[1] + ".json"), encoding="utf-8"))
            found += words("\n\n".join(record["blocks"]))
        elif kind == "bible":
            base = os.path.join(work_dir, "raw", "other", source[1])
            if os.path.exists(base + ".vpl"):
                lines = [re.sub(r"^\S+ \d+:\d+ ", "", line) for line in open(base + ".vpl", encoding="utf-8")]
                found += words(pg_text.repair("".join(lines), source[1]))
            else:
                found += words(pg_text.repair(open(base + ".txt", encoding="utf-8").read(), source[1]))
        else:
            base = os.path.join(work_dir, "raw", "other", source[1])
            if os.path.exists(base + ".html"):
                from bs4 import BeautifulSoup
                text = BeautifulSoup(open(base + ".html", encoding="utf-8").read(), "lxml").get_text(" ")
            else:
                text = open(base + ".txt", encoding="utf-8", errors="replace").read()
            if kind == "runeberg":
                # A clean digital text saved locally (runeberg.org, an assembled Wikisource text): no
                # page numbers or running heads to remove, and a refrain repeated in every chapter stays.
                found += words(text)
            else:
                # The same page-number and running-head removal as the converter (formatting only).
                found += scan_words("\n\n".join(pg_text.ocr_text(text)))
    return found


def compare(pack_words, source):
    """Walk the work's words along the source in order. Returns (added, sample of added words)."""
    positions = {}
    for index, word in enumerate(source):
        positions.setdefault(word, []).append(index)
    import bisect
    cursor, added, sample, skip = 0, 0, [], 0
    for index, word in enumerate(pack_words):
        if skip:
            skip -= 1
            continue
        # Markup can split one word in the source ("cap tured", "travel stained") or the
        # converter can join two: compare the letters across two or three words.
        joined = False
        for start in range(cursor, min(cursor + 3, len(source))):
            for span in (2, 3):
                if "".join(source[start:start + span]) == word:
                    cursor, joined = start + span, True
                    break
            if joined:
                break
            if start < len(source) and index + 1 < len(pack_words) and word + pack_words[index + 1] == source[start]:
                cursor, joined, skip = start + 1, True, 1
                break
        if joined:
            continue
        places = positions.get(word)
        if places:
            at = bisect.bisect_left(places, cursor)
            if at < len(places) and places[at] - cursor <= WINDOW:
                cursor = places[at] + 1
                continue
            # The work may skip a long editor's section: look further on, then before.
            follow = pack_words[index + 1:index + 6]
            ahead = next((p for p in places[at:at + 400] if source[p + 1:p + 1 + len(follow)] == follow), None)
            if ahead is not None:
                cursor = ahead + 1
                continue
            earlier = [p for p in places if p < cursor]
            follow = pack_words[index + 1:index + 6]
            match = next((p for p in reversed(earlier) if source[p + 1:p + 1 + len(follow)] == follow), None)
            if match is not None:
                cursor = match + 1
                continue
        added += 1
        if len(sample) < 12:
            sample.append(" ".join(pack_words[max(0, index - 3):index + 4]))
    return added, sample


LETTER = r"[^\W\d_]"


def scan_words(text):
    """Words of a scanned (OCR) text, read the same way on both sides of the check (18 Dec 2026).
    Two print and scan habits are formatting, not wording: letter-spaced emphasis ("G l e i c h e s"),
    read as one word, and the digit 1 read for the letter l inside a word ("Selbsterha1tung")."""
    text = re.sub(rf"(?<={LETTER})1|1(?={LETTER})", "l", text)
    out, run = [], []
    tokens = re.split(r"\s+", text)
    for at, word in enumerate(tokens):
        bare = re.sub(r"\W", "", word)
        single = len(bare) == 1 and re.match(rf"{LETTER}", word)
        # Inside a spaced run: a lone "1" or "11" is the letter l, and two letters can sit together.
        inside = run and at + 1 < len(tokens) and len(re.sub(r"\W", "", tokens[at + 1])) == 1 and (
            re.fullmatch(r"1{1,2}", bare) or re.fullmatch(rf"{LETTER}{{2}}", bare))
        if single or inside or (run and re.fullmatch(r"1{1,2}", bare)):
            run.append(word.replace("1", "l"))
            continue
        if len(run) >= 3:
            out.append("".join(run))
        else:
            out.extend(run)
        run = []
        out.append(word)
    out.append("".join(run) if len(run) >= 3 else " ".join(run))
    return words(" ".join(out))


UNSPACED = {"zh", "ja", "th", "lo", "my", "km", "bo", "dz", "lzh", "wuu", "yue", "zh-classical"}
UNSPACED_CHAR = re.compile(r"[\u0e00-\u0eff\u0f00-\u0fff\u1000-\u109f\u1780-\u17ff\u3040-\u30ff\u3400-\u4dbf\u4e00-\u9fff\uf900-\ufaff\U00020000-\U0002ffff]")


def by_character(tokens):
    out = []
    for token in tokens:
        if UNSPACED_CHAR.search(token):
            out.extend(token)
        else:
            out.append(token)
    return out


def check_work(work_dir, work):
    # "### " lines are piece and section titles placed inside a chapter, not the text itself.
    bodies = [re.sub(r"(?m)^### .*$", "", chapter["body"]) for chapter in work["chapters"]]
    scanned = any(source[0] in ("ia", "gallica") for source in work.get("_source", []))
    pack_words = (scan_words if scanned else words)(" ".join(bodies))
    source = source_words(work_dir, work)
    if work.get("language") in UNSPACED:
        # Chinese, Japanese, Thai and the like have no spaces: a "word" is a whole clause, and an
        # inline link or note in the source page splits it. Compare them character by character.
        pack_words, source = by_character(pack_words), by_character(source)
    added, sample = compare(pack_words, source)
    return {"words": len(pack_words), "source_words": len(source), "added": added,
            "left_out": max(0, len(source) - len(pack_words) + added), "sample": sample}


def main(work_dir, packs):
    for pack in packs:
        folder = os.path.join(work_dir, "works", pack)
        results = {}
        for path in sorted(glob.glob(os.path.join(folder, "*.json"))):
            if os.path.basename(path).startswith("_"):
                continue
            work = json.load(open(path, encoding="utf-8"))
            try:
                results[work["id"]] = check_work(work_dir, work)
            except Exception as error:
                results[work["id"]] = {"error": repr(error)[:300], "added": -1}
        json.dump(results, open(os.path.join(folder, "_check.json"), "w"), ensure_ascii=False, indent=1)
        failed = [i for i, r in results.items() if r["added"] != 0]
        print(f"{pack}: {len(results)} checked, {len(results) - len(failed)} match, {len(failed)} to fix", flush=True)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2:])
