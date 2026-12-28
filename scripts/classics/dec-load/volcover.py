"""How much of each source volume is on a live page: share of its long paragraphs found."""
import sys, re, merged, unicodedata
def N(s):
    s = unicodedata.normalize("NFKD", s); s = "".join(c for c in s if not unicodedata.combining(c))
    return re.sub(r"[^a-z0-9]+", "", s.lower().replace("æ", "ae").replace("œ", "oe"))
i = sys.argv[1]; m = merged.merged([i])[i]
ours = N(" ".join(c["body"] for c in m["chapters"]))
for n in sys.argv[2:]:
    t = open(f"/Users/robert-marianstanescu/Ghemotoc/dec-raw/raw/pg/{n}.txt", encoding="utf-8", errors="replace").read().replace("\r\n", "\n")
    a, b = t.find("*** START"), t.find("*** END"); t = t[max(a, 0):b if b > 0 else None]
    ps = [p for p in re.split(r"\n\s*\n", t) if len(p.split()) >= 40]
    hit = [N(p)[20:80] in ours for p in ps]
    w = sum(len(p.split()) for p in ps); wh = sum(len(p.split()) for p, h in zip(ps, hit) if h)
    print(f"{i} vol {n}: long paragraphs {len(ps)}, found {sum(hit)} ({wh*100//max(w,1)}% of words)")
