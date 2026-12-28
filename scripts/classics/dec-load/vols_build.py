"""Pages that hold volume 1 of a work: the other volumes (same edition, same translator) come in after the old chapters,
which stay letter for letter. Prints what each added volume gives, for a look before the pack is made."""
import json, os, re, sys, gzip
REPO = os.path.expanduser("~/Ghemotoc/classics-bulk-dec")
sys.path.insert(0, f"{REPO}/scripts/classics/dec-load"); sys.path.insert(0, os.path.expanduser("~/Ghemotoc/dec-raw/ddrun"))
import pg_text, merged
from build import finish
RAW = os.path.expanduser("~/Ghemotoc/dec-raw/raw/pg/")
PLAN = {
    "en-dec-history-of-european-morals-from-augustus-to-charlemagne": ["39535"],
    "en-dec-the-golden-bough-a-study-in-comparative-religion": ["41359"],
    "en-dec-the-seven-books-of-paulus-gineta": ["70532", "70533"],
    "es-dec-comedias-tomo-1-de-3": ["69799", "70542"],
}
VOLWORD = {"en": "Volume", "es": "Tomo"}
ROMAN = {2: "II", 3: "III"}
def build(only=None):
    m = merged.merged(list(PLAN))
    out = {}
    for i, nums in PLAN.items():
        if only and i not in only: continue
        row = m[i]["row"]; lang = row["language"]; oldc = m[i]["chapters"]
        titles = {c["title"] for c in oldc}
        added = []
        for v, n in enumerate(nums, 2):
            text = pg_text.strip_catalogue(open(RAW + n + ".txt", encoding="utf-8", errors="replace").read())
            ch = finish(pg_text.one_book(text, "Text"), lang)
            # a title the page already has (Preface, Footnotes, Index...) says which volume it belongs to
            ch = [(t if t not in titles or lang == "es" else f"{VOLWORD[lang]} {ROMAN[v]}. {t}"[:120], b) for t, b in ch]
            added.append((n, ch)); titles |= {t for t, _ in ch}
        out[i] = (row, oldc, added)
    return out
if __name__ == "__main__":
    for i, (row, oldc, added) in build(sys.argv[1:] or None).items():
        print("==", i, "old chapters", len(oldc), "words", sum(len(c["body"].split()) for c in oldc))
        for n, ch in added:
            print("  +", n, len(ch), "chapters", sum(len(b.split()) for _, b in ch), "words")
            for t, b in ch[:4] + [("...", "")] + ch[-3:]: print("     ", t[:70], "|", b[:110].replace("\n", " "))
