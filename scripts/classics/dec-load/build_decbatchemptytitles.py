"""decbatchemptytitles (the coordinator, 2 Jan 2027): headings with no text under them go.

List B: section titles whose text the source does not hold. The blurb gets one sentence with the number,
in the blurb's language (none for the Gothic Bible). List D: headings that are not the book's text
(a contents heading, an editors' notes heading), with no sentence.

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
BOOKS = {
    "zh-dec-084eacf70f": (None, ["### 字音淸濁辨", "### 字音疑混辨"], "底本有二篇僅存篇題而無正文，本書不錄。"),
    "zh-dec-4f6522df08": ("decbatchtabletextc", ["### 東國歷代傳授之圖",
                          "### 附 大伽倻國 今高靈○起漢光武壬寅亡于陳文壬午傳世十六君歷年五百三十一年",
                          "### 附 夫餘國 在遼東北邊外",
                          "### 附 渤海國 遼界全地。及倂東北諸夷。○起于唐玄宗癸丑。亡于後唐莊宗丙戌。傳世史闕。歷年二百一十四年。",
                          "### 久庵韓氏箕田圖附"], "原書所附五幅圖表均為圖片，本書不錄。"),
    "zh-dec-d95c42b6a7": (None, ["### 蜜", "### 蠟", "### 鉛", "### 鐵", "### 錫", "### 阿魏"], "底本有六條僅存條目而無正文，本書不錄。"),
    "got-dec-gothic-bible-wulfila": (None, ["### An Die Römer", "### Nehemias"], None),
    "zh-dec-engishiki": (None, ["### 鎮花祭，二座"], "底本有一條僅存條目而無正文，本書不錄。"),
    "zh-dec-38b603e7a9": (None, ["### 九臏", "### 女御"], "底本有二條僅存條目而無正文，本書不錄。"),
    "zh-dec-selected-works-371-589c8826": (None, ["### △常州弘善寺宣法師三首"], "底本有一篇僅存篇題而無正文，本書不錄。"),
    "zh-dec-selected-works-440": (None, ["### 【出郊抵東屯】", "### 【劉凝之騎牛圖】"], "底本有二篇僅存篇題而無正文，本書不錄。"),
    "zh-dec-selected-works-387-a02b541e": (None, ["### 外制（十）", "### 承聞故房相公靈櫬自閬州啟殯歸葬東都有作"], "底本有二篇僅存篇題而無正文，本書不錄。"),
    "zh-dec-selected-works-294-1d58c5db": (None, ["### ◎【附錄】 朱子晚年定論"], "底本有一篇僅存篇題而無正文，本書不錄。"),
    "kn-dec-bd6aa1db73": (None, ["### ಪರಿವಿಡಿ"], None),
    "cs-a-bouquet": (None, ["### Redakční poznámky"], None),
}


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
    L = live(list(BOOKS)); out = []
    for rid, (pack, drop, sentence) in BOOKS.items():
        o = L[rid]; assert not o["gone"] and not o["row"].get("hidden_in_countries"), rid
        base = from_pack(pack, rid) if pack else o["chapters"]
        left = set(drop); new = []
        for c in base:
            ps = c["body"].split("\n\n"); keep = []
            for j, p in enumerate(ps):
                nxt = next((q for q in ps[j + 1:] if q.strip()), None)
                if p in left and (nxt is None or nxt.startswith("### ")):  # only a heading with no text under it
                    left.discard(p); print(rid, "|", c["title"], "|", p, file=show); continue
                keep.append(p)
            new.append({**c, "body": "\n\n".join(keep).rstrip("\n")})
        assert not left, (rid, left)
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
