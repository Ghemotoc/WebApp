"""Notes-type chapters that hold the book's text: find the source's own headings whose next paragraph sits inside
them, for a look (and later the cut). Usage: notecut.py id first-last [raw number]"""
import sys, re, os, unicodedata
sys.path.insert(0, os.path.expanduser("~/Ghemotoc/dec-raw/ddrun")); import merged
def N(s):
    s = unicodedata.normalize("NFKD", s); s = "".join(c for c in s if not unicodedata.combining(c))
    return re.sub(r"[^a-z0-9]+", "", s.lower().replace("æ", "ae").replace("œ", "oe"))
def raw_of(url, n=None):
    n = n or re.search(r"(\d+)$", url).group(1)
    b = open(os.path.expanduser(f"~/Ghemotoc/dec-raw/raw/pg/{n}.txt"), "rb").read()
    try: t = b.decode("utf-8")
    except UnicodeDecodeError: t = b.decode("latin-1")
    t = t.replace("\r\n", "\n"); a = t.find("*** START"); a = t.find("\n", a) if a >= 0 else 0
    e = t.find("*** END"); return t[a:e if e > 0 else None]
HEAD = re.compile(r"^(?:[IVXLC]+\.?|\d+\.|[^a-zà-ÿа-я]{3,80}|(?:CHAPTER|LUKU|KAPITEL)\b.{0,70})$")
def candidates(i, rng, n=None):
    w = merged.merged([i])[i]; chs = w["chapters"]; a, b = rng
    paras = [(k, j, p) for k, c in enumerate(chs, 1) for j, p in enumerate(c["body"].split("\n\n"))]
    t = raw_of(w["row"]["source_url"], n)
    parts = re.split(r"(\n(?:[ \t]*\n)+)", t)
    blocks = parts[0::2]; gaps = [0] + [g.count("\n") for g in parts[1::2]]
    out = []
    for x, blk in enumerate(blocks):
        h = " ".join(l.strip() for l in blk.strip().split("\n"))
        if not h or len(h) > 90 or re.match(r"^\W*\[?\d+\]", h) or re.match(r"(?i)^(foot-?notes?|fussnoten|anmerkungen)\W*$", h): continue
        if not (HEAD.match(h) or (gaps[x] >= 3 and len(h.split()) <= 12 and not h.startswith(("*", "_", '"', "“")))): continue
        nxt = next((blocks[y] for y in range(x + 1, min(x + 6, len(blocks))) if len(blocks[y].split()) >= 12), None)
        if not nxt: continue
        key = N(nxt)[:60]
        hit = [(k, j) for k, j, p in paras if a <= k <= b and len(key) >= 30 and N(p).startswith(key)]
        if len(hit) == 1 and hit[0][1] > 0 or (len(hit) == 1 and hit[0][1] == 0 and not chs[hit[0][0] - 1]["title"].strip().upper().startswith(h.upper()[:10])):
            out.append((hit[0][0], hit[0][1], h, nxt.strip()[:50].replace("\n", " ")))
    return w, out
if __name__ == "__main__":
    i = sys.argv[1]; a, b = map(int, sys.argv[2].split("-"))
    w, out = candidates(i, (a, b), sys.argv[3] if len(sys.argv) > 3 else None)
    for k, j, h, nx in out: print(f"  ch{k} para{j}: {h[:70]!r} :: {nx!r}")
