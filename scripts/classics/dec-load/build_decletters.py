"""Letter repairs as patch packs (load-classic.sql Step 1b3), one pack per group, built from the
chapter text as stored. Packs: declettersro (ǎ in Romanian), decletterscyr (letters of another alphabet
inside a word), declettersfa (Persian letters and print shapes), declettersmarks (Windows quote codes
in German, µ in Greek), declettersnfc (accents stored apart, Latin/Cyrillic/Greek words only).
Usage: python3 build_decletters.py <group> <ids file> <rows .jsonl.gz> <table dir>
  rows: the live rows (id, finding fields, chapters), earlier patch packs already applied.
  table dir: a table per book of the words changed and the words left in doubt (kept off the repository)."""
import gzip, json, os, re, sys, unicodedata
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, HERE)
from patch_rows import as_stored, md5  # noqa: E402

PACK = {"ro": "declettersro", "cyr": "decletterscyr", "fa": "declettersfa", "marks": "declettersmarks", "nfc": "declettersnfc", "hu": "declettershu", "num": "declettersnum"}
WORD = re.compile(r"[^\W\d_]+(?:[\u0300-\u036f\u0483-\u0487][^\W\d_]*)*", re.U)

# Latin letters that look exactly like a Cyrillic one, and the reverse.
TO_CYR = dict(zip("aceopxyABCEHKMOPTX", "асеорхуАВСЕНКМОРТХ"))
TO_CYR_SR = dict(TO_CYR, j="ј", J="Ј")           # Serbian and Macedonian
TO_CYR_UK = dict(TO_CYR, i="і", I="І", ï="ї", Ï="Ї")   # Ukrainian and Belarusian
TO_CYR_RU = dict(TO_CYR, i="і", I="І", ï="ї", Ï="Ї")   # Russian (old spelling і, Ukrainian quotes ї)
TO_LAT = {c: l for l, c in TO_CYR.items()}
TO_LAT.update({"ә": "ə", "Ә": "Ə", "і": "i", "І": "I", "ј": "j", "Ј": "J"})
def alphabet(ch):
    n = unicodedata.name(ch, "")
    return "L" if n.startswith("LATIN") else "C" if n.startswith("CYRILLIC") else "G" if n.startswith("GREEK") else None


def fix_cyr(word, lang):
    """A word that mixes Latin and Cyrillic: the letters of the other alphabet turned to lookalikes of the
    word's own. Returns (new word, None), or (None, reason) when it stays on the doubt list."""
    kinds = [alphabet(c) for c in word]
    if not ("L" in kinds and "C" in kinds): return word, None
    if lang == "az":
        table, own, other = TO_LAT, "L", "C"
    else:
        table = TO_CYR_SR if lang in ("sr", "mk") else TO_CYR_UK if lang in ("uk", "be") else TO_CYR_RU
        own, other = "C", "L"
    shared = set(table.values())
    # The word's own alphabet shows in a letter the other alphabet has no lookalike for.
    if not any(k == own and c not in shared for c, k in zip(word, kinds)):
        return None, "every letter could be either alphabet"
    if not all(c in table for c, k in zip(word, kinds) if k == other):
        return None, "a letter of the other alphabet with no lookalike"
    return "".join(table[c] if k == other else c for c, k in zip(word, kinds)), None


PERSIAN_ONLY = re.compile("[پچژگ]")
HARAKAT = re.compile("[\u064b-\u0652\u0670]")
KEEP_SIGNS = {"\ufd3e", "\ufd3f", "\ufdfa", "\ufdfb", "\ufdf2"}


def fix_fa(par):
    """A Persian paragraph: Arabic ي ك to ی ک and print shapes to letters. An Arabic passage (no پ چ ژ گ,
    or vowel signs on more than one letter in eight) stays. Returns (new, None) or (None, reason)."""
    letters = sum(1 for c in par if "\u0600" <= c <= "\u06ff" or "\ufb50" <= c <= "\ufefe")
    if not letters: return par, None
    if not PERSIAN_ONLY.search(unicodedata.normalize("NFKC", par)) or len(HARAKAT.findall(par)) * 8 > letters:
        return None, "Arabic, or can't tell"
    out = "".join(c if c in KEEP_SIGNS or not ("\ufb50" <= c <= "\ufdff" or "\ufe70" <= c <= "\ufefe")
                  else unicodedata.normalize("NFKC", c) for c in par)
    return out.replace("ي", "ی").replace("ك", "ک").replace("ى", "ی"), None


NUM_LINE = re.compile(r"(?m)^(?:[ \t]*>[ \t]?)*(?:#{1,6}[ \t]+)?[ \t]*(\\)([0-9]+)(?=[.)])")
ARABIC_WORD = re.compile("[\u0600-\u06ff\ufb50-\ufdff\ufe70-\ufefe]+")
ARABIC_SIGNS = re.compile("[\u064b-\u064d\u0652أإة]")   # tanwin, sukun, hamza on alif, ta marbuta
ARABIC_MIX = {"fa-one-word-yek-kalameh", "fa-dec-ce754e657f", "fa-dec-bahaism"}  # letters stay, print shapes only
BOOK_ID = [""]
SPANS = [("(", ")"), ("[", "]"), ("«", "»"), ("\"", "\""), ("“", "”"), ("\ufd3f", "\ufd3e"), ("\ufd3e", "\ufd3f")]


def in_arabic_span(par, pos):
    """True when pos sits inside brackets or quotes that also hold an Arabic word (tanwin, sukun, أ إ ة)."""
    for o, c in SPANS:
        start = par.rfind(o, 0, pos)
        if start < 0: continue
        end = par.find(c, pos)
        if end < 0 or (o != c and par.find(c, start + 1, pos) >= 0): continue
        if ARABIC_SIGNS.search(unicodedata.normalize("NFKC", par[start:end])): return True
    return False


def fix_fa_shape(ch):
    if ch not in KEEP_SIGNS and ("\ufb50" <= ch <= "\ufdff" or "\ufe70" <= ch <= "\ufefe"):
        return unicodedata.normalize("NFKC", ch)
    return ch


def fix_fa_letter(ch):
    """One letter of a Persian paragraph (fix_fa decided it is Persian)."""
    if ch not in KEEP_SIGNS and ("\ufb50" <= ch <= "\ufdff" or "\ufe70" <= ch <= "\ufefe"):
        ch = unicodedata.normalize("NFKC", ch)
    return ch.replace("ي", "ی").replace("ك", "ک").replace("ى", "ی"), None


CP1252 = {"\x84": "„", "\x93": "“", "\x94": "”", "\x91": "‘", "\x92": "’", "\x96": "–", "\x97": "—", "\x8b": "‹", "\x9b": "›", "\x85": "…", "\x9c": "œ"}


def run(group, lang, text):
    """(new text, [(position, old, new)], [(word, reason)]) for one chapter."""
    changes, doubt = [], []
    if group == "ro":
        for m in re.finditer("[ǎǍ]", text): changes.append((m.start(), m.group(), {"ǎ": "ă", "Ǎ": "Ă"}[m.group()]))
    elif group == "cyr":
        for m in WORD.finditer(text):
            new, why = fix_cyr(m.group(), lang)
            if why: doubt.append((m.group(), why))
            elif new != m.group(): changes.append((m.start(), m.group(), new))
    elif group == "fa":
        at = 0
        for par in text.split("\n"):
            new, why = fix_fa(par)
            letters_ok = BOOK_ID[0] not in ARABIC_MIX and not why
            if why and re.search("[يكى]", par): doubt.append((par[:40], why))
            for m in ARABIC_WORD.finditer(par):
                word = m.group(); plain = unicodedata.normalize("NFKC", "".join(c for c in word if c not in KEEP_SIGNS))
                skip = not letters_ok or ARABIC_SIGNS.search(plain) or in_arabic_span(par, m.start())
                if skip and re.search("[يكى]", plain) and letters_ok: doubt.append((word, "Arabic word"))
                for k, ch in enumerate(word):
                    one = fix_fa_shape(ch)
                    if not skip: one = one.replace("ي", "ی").replace("ك", "ک").replace("ى", "ی")
                    if one != ch: changes.append((at + m.start() + k, ch, one))
            at += len(par) + 1
    elif group == "marks":
        if lang in ("de", "en", "fr", "pt"):
            for m in re.finditer("Â?[" + "".join(CP1252) + "]", text): changes.append((m.start(), m.group(), CP1252[m.group()[-1]]))
        if lang in ("el", "grc"):
            for m in WORD.finditer(text.replace("µ", "μ")):
                w = text[m.start():m.end()]
                if "µ" in w and all(alphabet(c) in ("G", None) for c in w.replace("µ", "")):
                    changes.append((m.start(), w, w.replace("µ", "μ")))
    elif group == "num":
        # "\\1." at a line start (also after quote marks ">" and a heading mark) shows its backslash: a
        # backslash before a digit is no Markdown escape. "1\\." keeps the number and makes no list; the same
        # for "\\1)" and for a year that starts a line ("\\1848. Then").
        for m in NUM_LINE.finditer(text):
            changes.append((m.start(1), m.group(1) + m.group(2), m.group(2) + "\\"))
        for m in re.finditer(r"\\(?=\d)", text):
            if not NUM_LINE.match(text, text.rfind("\n", 0, m.start()) + 1) or not any(
                    x.start(1) == m.start() for x in NUM_LINE.finditer(text, text.rfind("\n", 0, m.start()) + 1, m.start() + 30)):
                doubt.append((text[max(0, m.start() - 20):m.start() + 20].replace("\n", " "), "a backslash before a digit elsewhere"))
    elif group == "hu":
        # The Drawn Bow was typed with the Western letters õ û for ő ű (no foreign name among its 166 words);
        # Az arany ember has one "ôte" beside 22 "őte". French "hôte" (Achille) stays.
        if BOOK_ID[0] == "hu-the-drawn-bow":
            for m in re.finditer("[õÕûÛ]", text): changes.append((m.start(), m.group(), {"õ": "ő", "Õ": "Ő", "û": "ű", "Û": "Ű"}[m.group()]))
        if BOOK_ID[0] == "hu-the-man-with-the-golden-touch":
            for m in re.finditer(r"\bôte\b", text): changes.append((m.start(), "ô", "ő"))
    elif group == "nfc":
        for m in re.finditer(r"\S+", text):
            w = m.group(); n = unicodedata.normalize("NFC", w)
            if n != w:
                if all(alphabet(c) in ("L", "C", "G") or unicodedata.category(c) in ("Mn", "Po", "Pd", "Ps", "Pe", "Pi", "Pf", "Nd") for c in w):
                    changes.append((m.start(), w, n))
                else: doubt.append((w, "another alphabet"))
    # Smallest pieces: trim what the old and new share at either end; split a long one at letters that change.
    # Not for "num": a patch without revision takes each numbered line as one piece ("\\11" to "11\\").
    small = [list(c) for c in changes] if group == "num" else []
    for pos, old, new in ([] if group == "num" else changes):
        if len(old) == len(new):
            k = 0
            while k < len(old):
                if old[k] == new[k]: k += 1; continue
                e = k
                while e < len(old) and old[e] != new[e] and e - k < 30: e += 1
                small.append([pos + k, old[k:e], new[k:e]]); k = e
        else:
            h = 0
            while h < min(len(old), len(new)) and old[h] == new[h]: h += 1
            t = 0
            while t < min(len(old), len(new)) - h and old[-1 - t] == new[-1 - t]: t += 1
            o, n = old[h:len(old) - t], new[h:len(new) - t]
            if len(o) > 30 or len(n) > 30:
                # A long run in Persian: cut at characters that map one to one, else leave it.
                doubt.append((old[:40], "change longer than 30 characters")); continue
            small.append([pos + h, o, n])
    out = text
    for pos, o, n in sorted(small, reverse=True):
        assert out[pos:pos + len(o)] == o
        out = out[:pos] + n + out[pos + len(o):]
    return out, small, doubt


def main():
    group, ids_file, rows_file, table_dir = sys.argv[1:5]
    ids = {l.strip() for l in open(ids_file) if l.strip()}
    os.makedirs(table_dir, exist_ok=True)
    rows = []
    for line in gzip.open(rows_file, "rt", encoding="utf-8"):
        r = json.loads(line)
        if r["id"] not in ids: continue
        lang = (r.get("language") or "").split("-")[0]; BOOK_ID[0] = r["id"]
        entries, table = [], []
        for position, c in enumerate(r["chapters"], 1):
            old = as_stored(c["body"], r.get("language"))
            new, changes, doubt = run(group, lang, old)
            assert as_stored(new, r.get("language")) == new
            if group in ("ro", "cyr"): assert len(new) == len(old)
            if changes:
                entries.append({"position": position, "before_md5": md5(old), "after_md5": md5(new), "changes": changes})
            for pos, o, n in changes[:10 - min(10, len([t for t in table if t[0] == "changed"]))]:
                table.append(("changed", position, old[max(0, pos - 20):pos + len(o) + 20].replace("\n", " "), o, n))
            for w, why in doubt[:20]:
                table.append(("doubt", position, w, why, ""))
        if entries:
            finding = {k: r[k] for k in ("id", "title", "author", "language", "source_url", "translator_name") if r.get(k)}
            # At most 5,000 changes in one row, by whole chapters, so each part stays small.
            batch, n = [], 0
            for e in entries:
                if batch and n + len(e["changes"]) > 5000:
                    rows.append(dict(finding, patch=batch, chapters=[])); batch, n = [], 0
                batch.append(e); n += len(e["changes"])
            rows.append(dict(finding, patch=batch, chapters=[]))
            if group == "num":
                for row in rows:
                    if row["id"] == r["id"]: row["no_revision"] = True
            chars = sum(len(as_stored(r["chapters"][e["position"] - 1]["body"], r.get("language"))) for e in entries)
            print(f"{r['id']}\tchapters {len(entries)}\tcharacters {chars}\tchanges {sum(len(e['changes']) for e in entries)}"
                  f"\tmost in one chapter {max(len(e['changes']) for e in entries)}\tdoubt {len([t for t in table if t[0] == 'doubt'])}")
        with open(os.path.join(table_dir, r["id"] + ".tsv"), "w", encoding="utf-8") as f:
            for t in table: f.write("\t".join(map(str, t)) + "\n")
    out = os.path.join(ROOT, "content", "classics", "bulk-2026-11", f"works-{PACK[group]}.jsonl.gz")
    with gzip.open(out, "wt", encoding="utf-8") as f:
        for r in rows: f.write(json.dumps(r, ensure_ascii=False) + "\n")
    print(len(rows), "books in", os.path.basename(out))


if __name__ == "__main__":
    main()
