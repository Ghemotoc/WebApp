"""The live state of classics as the database holds it now: fields merged in load order, the chapters of the
newest whole row, every later patch applied in load order (a patch whose before_md5 doesn't match is skipped,
as the loader skips it), and the chapter titles that chapter_title_by_address rows changed.
Use: live(ids) -> {id: {"row": {...}, "chapters": [{"title", "body", ...}], "packs": [...], "gone": pack or None}}
The packs loaded are read from ~/Ghemotoc/dec-raw/logs/loaded-packs.txt (laptop)."""
import gzip, json, os, re
from patch_rows import as_stored, md5

HERE = os.path.dirname(os.path.abspath(__file__))
B = os.path.normpath(os.path.join(HERE, "..", "..", "..", "content", "classics", "bulk-2026-11"))
SKIP = {"was_title", "was_author", "labels_only", "details_only", "flags_only", "chapter_total", "chapters", "delete",
        "withdraw", "patch", "no_revision", "moves_from", "moves_md5"}
ID = re.compile(r'"id": "([^"]+)"')


def loaded_order():
    order = [l.split()[0] for l in open(os.path.expanduser("~/Ghemotoc/dec-raw/logs/loaded-packs.txt")) if l.strip()]
    return [p for p in dict.fromkeys(order) if os.path.exists(os.path.join(B, f"works-{p}.jsonl.gz"))]


def apply(body, changes):
    for pos, old, new in sorted(changes, key=lambda x: -x[0]):
        assert body[pos:pos + len(old)] == old
        body = body[:pos] + new + body[pos + len(old):]
    return body


def live(ids, order=None):
    ids = set(ids)
    out = {i: {"row": {}, "chapters": None, "packs": [], "gone": None, "skipped_patches": 0} for i in ids}
    titles = []  # (title, language, {number: (from, to)}) in load order
    for p in order or loaded_order():
        for line in gzip.open(os.path.join(B, f"works-{p}.jsonl.gz"), "rt", encoding="utf-8"):
            if line.startswith('{"chapter_title_by_address"'):
                r = json.loads(line)["chapter_title_by_address"]
                titles.append((r["title"], r["language"], r["chapters"])); continue
            m = ID.search(line[:600])
            if not m or m.group(1) not in ids: continue
            w = json.loads(line)
            if w.get("id") not in ids: continue
            o = out[w["id"]]; o["packs"].append(p)
            if w.get("delete") or w.get("withdraw"): o["gone"] = p
            for k, v in w.items():
                if k not in SKIP: o["row"][k] = v
            lang = o["row"].get("language")
            if w.get("chapters"):
                o["chapters"] = [dict(c, body=as_stored(c.get("body") or "", lang)) for c in w["chapters"]]
            for q in w.get("patch") or []:
                chs = o["chapters"] or []
                if not 0 < q["position"] <= len(chs): o["skipped_patches"] += 1; continue
                c = chs[q["position"] - 1]
                if md5(c["body"]) != q["before_md5"]: o["skipped_patches"] += 1; continue
                c["body"] = apply(c["body"], q["changes"])
            # a whole row resets the titles this row's title had changed before
        # chapter titles are changed by title and language, as the loader does
    by_key = {}
    for t, lang, chs in titles:
        for c in chs: by_key.setdefault((t, lang), []).append((c["number"], c["from"], c["to"]))
    for i, o in out.items():
        for n, fr, to in by_key.get((o["row"].get("title"), o["row"].get("language")), []):
            chs = o["chapters"] or []
            if 0 < n <= len(chs) and chs[n - 1]["title"].strip() == fr.strip(): chs[n - 1]["title"] = to
    return out
