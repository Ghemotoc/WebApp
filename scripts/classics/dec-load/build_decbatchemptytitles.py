"""decbatchemptytitles (the coordinator, 2 Jan 2027): headings with no text under them go.

List B: section titles whose text the source does not hold. The blurb gets one sentence with the number,
in the blurb's language. List D: headings that are not the book's text (a contents heading, an editors' notes
heading, a double title), with no sentence. One verse line read as a heading becomes a paragraph again.

Loading order: decbatchtabletextc, decbatchtabletextd, decbatchtabletexte, decbatchemptytitles. The builder stops
unless decbatchtabletextc is loaded first (logs/loaded-packs.txt); --before-c-is-loaded builds before that.
argv: out.jsonl.gz show.txt [--before-c-is-loaded]"""
import gzip, json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from build_batchlostlines import whole  # noqa: E402
from live_now import live  # noqa: E402

ORDER = ["decbatchtabletextc", "decbatchtabletextd", "decbatchtabletexte", "decbatchemptytitles"]
PACKS = os.path.join(HERE, "..", "..", "..", "content", "classics", "bulk-2026-11")
R = os.path.expanduser("~/Ghemotoc/dec-raw/")

# id: (the file it builds on, or None for the live text; headings that go; sentence added to the blurb, or None)
# What counts as empty is read in the text of each book by eye, never by the run of headings alone: a heading with
# another heading after it is often a title over the pieces that follow (Quinn, 2 Jan 2027).
BOOKS = {
    "zh-dec-084eacf70f": (None, ["### 字音淸濁辨", "### 字音疑混辨"], "底本有二篇僅存篇題而無正文，本書不錄。"),
    "zh-dec-4f6522df08": ("decbatchtabletextc", ["### 久庵韓氏箕田圖附"], "原書所附一幅圖為圖片，本書不錄。"),
    "zh-dec-selected-works-440": (None, ["### 【出郊抵東屯】", "### 【劉凝之騎牛圖】"], "底本有二篇僅存篇題而無正文，本書不錄。"),
    "zh-dec-selected-works-294-1d58c5db": (None, ["### ◎【附錄】 朱子晚年定論"], None),  # a double: «### 朱子晚年定論» follows
    "kn-dec-bd6aa1db73": (None, ["### ಪರಿವಿಡಿ"], None),
    "cs-a-bouquet": (None, ["### Redakční poznámky"], None),
}
# id: headings that are the book's text (a verse line read as a heading): they become a paragraph
TEXT = {"zh-dec-selected-works-387-a02b541e": ["### 一德興王後，孤魂久客間。"]}


def check_order(allow_before):
    loaded = [l.split()[0] for l in open(R + "logs/loaded-packs.txt") if l.strip()]
    if "decbatchtabletextc" in loaded: return
    if not allow_before: raise SystemExit("decbatchtabletextc is not loaded: load c, d, e, emptytitles in that order")


def from_pack(pack, rid):
    for l in gzip.open(os.path.join(PACKS, f"works-{pack}.jsonl.gz"), "rt", encoding="utf-8"):
        r = json.loads(l)
        if r.get("id") == rid: return r["chapters"]
    raise SystemExit(f"{rid} is not in {pack}")


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    check_order("--before-c-is-loaded" in sys.argv)
    out_file, show_path = args; show = open(show_path, "w", encoding="utf-8")
    L = live(list(BOOKS) + list(TEXT)); out = []
    for rid in TEXT: BOOKS.setdefault(rid, (None, [], None))
    for rid, (pack, drop, sentence) in BOOKS.items():
        o = L[rid]; assert not o["gone"] and not o["row"].get("hidden_in_countries"), rid
        base = from_pack(pack, rid) if pack else o["chapters"]
        left = set(drop); lift = set(TEXT.get(rid, [])); new = []
        for c in base:
            ps = c["body"].split("\n\n"); keep = []
            for j, p in enumerate(ps):
                nxt = next((q for q in ps[j + 1:] if q.strip()), None)
                if p in left and (nxt is None or nxt.startswith("### ")):  # only a heading with no text under it
                    left.discard(p); print(rid, "|", c["title"], "|", p, file=show); continue
                if p in lift:
                    lift.discard(p); print(rid, "|", c["title"], "| to text:", p, file=show); p = p[4:]
                keep.append(p)
            new.append({**c, "body": "\n\n".join(keep).rstrip("\n")})
        assert not left and not lift, (rid, left, lift)
        assert all(c["body"].strip() for c in new), rid
        row = whole({**o, "chapters": base}, new)
        if sentence:
            b = (o["row"].get("blurb") or "").rstrip()
            assert b and sentence not in b, rid
            row["blurb"] = b + sentence
            print(rid, "| blurb +", sentence, file=show)
        out.append(row)
    with gzip.open(out_file, "wt", encoding="utf-8") as fh:
        for r in out: fh.write(json.dumps(r, ensure_ascii=False) + "\n")
    print(len(out), "rows", file=sys.stderr)


if __name__ == "__main__":
    main()
