"""Completeness check: a book cut short at the source can never pass (CLASSICS-BULK-DEC, 16 Dec 2026).

What it is for: the word-for-word check compares a book with its download, so a download that
stopped at the first page, or came back as a size warning, still "matches". This compares each
Wikisource download with what Wikisource itself says the book holds:
  1. chapters: every subpage the main page (and each fetched subpage) links to was fetched;
  2. size: the text that came out is not far smaller than the wikitext Wikisource reports for
     those pages (pages that only transclude scans are small in wikitext, so they never trip this);
  3. leftovers of the two download bugs: a batch-placeholder link or a size-limit warning.
And for every book, whatever its source:
  4. a novel, play, treatise or anthology under 2,000 words waits.
Writes works/<pack>/_complete.json {id: {"ok": bool, "flags": [...]}}; pack.py makes a book
with flags wait. Usage: python3 -I complete.py <work dir> <pack> [<pack> ...]
"""
import glob
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "eu-download", "tools"))
import wsapi_eu  # noqa: E402
from fetch_ws import page_key  # noqa: E402

SHORT_WORDS = 2000
LONG_KINDS = ("novel", "play", "treatise", "anthology", "novella", "epic")
SIZE_RATIO = 0.25          # text bytes / wikitext bytes below this: pages are missing
TAGS = re.compile(r"<[^>]+>")


def text_bytes(html):
    return len(re.sub(r"\s+", " ", TAGS.sub(" ", html or "")).encode("utf-8"))


def wikitext_sizes(host, titles, cache):
    """Wikisource's own size (bytes of wikitext) for each title, 50 per call, cached."""
    need = [t for t in titles if (host, t) not in cache]
    for start in range(0, len(need), 50):
        batch = need[start:start + 50]
        data = wsapi_eu.api(host, {"action": "query", "prop": "info", "titles": "|".join(batch), "redirects": "1"})
        query = data.get("query", {})
        final = {t: t for t in batch}
        for step in ("normalized", "redirects"):
            for change in query.get(step, []):
                for t, now in final.items():
                    if now == change["from"]:
                        final[t] = change["to"]
        length = {p["title"]: p.get("length", 0) for p in query.get("pages", [])}
        for t in batch:
            cache[(host, t)] = length.get(final[t], 0)
    return sum(cache[(host, t)] for t in titles)


def check_record(record, cache):
    flags = []
    raw = json.dumps(record, ensure_ascii=False)
    if "Ghemotoc_batch/" in raw or "Text_batch/" in raw:
        flags.append("download missed subpages (relative links)")
    if "post-expand include size too large" in raw:
        flags.append("a page came back as a size-limit warning")
    host = record["host"]
    pages = [(record["title"], record.get("html", ""))] + [(s["title"], s.get("html", "")) for s in record.get("subpages", [])]
    fetched = {title for title, _ in pages}
    linked = set()
    for title, html in pages:
        html = wsapi_eu.remap(wsapi_eu.remap(html, title, wsapi_eu.OLD_PLACEHOLDER), title, wsapi_eu.PLACEHOLDER)
        linked.update(wsapi_eu.children(host, title, html))
    missing = sorted(linked - fetched)
    if missing and not record.get("capped"):
        flags.append(f"{len(missing)} linked subpages not downloaded (e.g. {missing[0][:60]})")
    if not record.get("from_scans"):
        wiki = wikitext_sizes(host, sorted(fetched), cache)
        got = sum(text_bytes(html) for _, html in pages)
        if wiki > 20000 and got < SIZE_RATIO * wiki:
            flags.append(f"text is {got:,} bytes against {wiki:,} bytes of wikitext on Wikisource")
    return flags


def prefetch(work_dir, folder, cache):
    """Ask Wikisource for every page size the pack needs, 50 titles per call, before the book-by-book
    pass: an anthology of a hundred single pages otherwise costs a hundred calls."""
    need = {}
    for path in glob.glob(os.path.join(folder, "*.json")):
        if os.path.basename(path).startswith("_"):
            continue
        for source in json.load(open(path, encoding="utf-8")).get("_source", []):
            if source[0] != "ws":
                continue
            record_path = os.path.join(work_dir, "raw", "ws", page_key(source[1], source[2]) + ".json")
            if not os.path.exists(record_path):
                continue
            record = json.load(open(record_path, encoding="utf-8"))
            if record.get("missing") or record.get("from_scans"):
                continue
            titles = [record["title"]] + [sub["title"] for sub in record.get("subpages", [])]
            need.setdefault(record["host"], set()).update(t for t in titles if (record["host"], t) not in cache)
    for host, titles in need.items():
        if titles:
            wikitext_sizes(host, sorted(titles), cache)


def main(work_dir, packs):
    cache_path = os.path.join(work_dir, "wikitext_sizes.json")
    cache = {}
    if os.path.exists(cache_path):
        cache = {tuple(k.split("\t", 1)): v for k, v in json.load(open(cache_path, encoding="utf-8")).items()}
    rows = {}
    for line in open(os.path.join(work_dir, "rows.jsonl"), encoding="utf-8"):
        row = json.loads(line)
        rows[row["id"]] = row
    for pack in packs:
        folder = os.path.join(work_dir, "works", pack)
        prefetch(work_dir, folder, cache)
        json.dump({"\t".join(k): v for k, v in cache.items()}, open(cache_path, "w", encoding="utf-8"))
        result = {}
        for path in sorted(glob.glob(os.path.join(folder, "*.json"))):
            if os.path.basename(path).startswith("_"):
                continue
            work = json.load(open(path, encoding="utf-8"))
            flags = []
            words = sum(len(c["body"].split()) for c in work["chapters"])
            row = rows.get(work["id"]) or rows.get(work["id"].rsplit("-", 1)[0]) or {}
            kind = " ".join([work.get("kind") or "", row.get("kind_raw") or "", "anthology" if work.get("anthology") else ""]).lower()
            # A Romanian anthology gathers every poem of a minor poet that Wikisource holds: a
            # handful of poems is the whole of it, so only a near-empty one waits (PR-NOTES, 18 Dec).
            floor = 500 if work.get("group") == "Romanian anthologies" else SHORT_WORDS
            if words < floor and any(k in kind for k in LONG_KINDS):
                flags.append(f"only {words:,} words for a {kind.strip()}")
            for source in work.get("_source", []):
                if source[0] != "ws":
                    continue
                record_path = os.path.join(work_dir, "raw", "ws", page_key(source[1], source[2]) + ".json")
                if os.path.exists(record_path):
                    record = json.load(open(record_path, encoding="utf-8"))
                    if not record.get("missing"):
                        flags += check_record(record, cache)
            result[work["id"]] = {"ok": not flags, "flags": flags}
        json.dump(result, open(os.path.join(folder, "_complete.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
        json.dump({"\t".join(k): v for k, v in cache.items()}, open(cache_path, "w", encoding="utf-8"))
        bad = {k: v["flags"] for k, v in result.items() if v["flags"]}
        print(f"{pack}: {len(result) - len(bad)} of {len(result)} complete, {len(bad)} waiting", flush=True)
        for work_id, flags in list(bad.items())[:15]:
            print("  ", work_id[:60], "|", "; ".join(flags)[:150], flush=True)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2:])
