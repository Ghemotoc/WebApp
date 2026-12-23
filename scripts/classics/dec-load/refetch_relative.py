"""Fetch again, with their subpages, the pages the quick batch saved as single pages because their
relative links ([[/Part]]) pointed at the batch placeholder (16 Dec 2026). The old records are moved
to raw/ws-old-relative/, not deleted. Usage: python3 -I refetch_relative.py <work dir>"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "eu-download", "tools"))
import wsapi_eu  # noqa: E402

work_dir = sys.argv[1]
raw, old = os.path.join(work_dir, "raw", "ws"), os.path.join(work_dir, "raw", "ws-old-relative")
os.makedirs(old, exist_ok=True)
todo = [name for name in sorted(os.listdir(raw)) if name.endswith(".json")
        and "Ghemotoc_batch/" in open(os.path.join(raw, name), encoding="utf-8").read()]
print(len(todo), "pages to fetch again", flush=True)
for name in todo:
    record = json.load(open(os.path.join(raw, name), encoding="utf-8"))
    if record.get("relinked"):
        continue  # already fetched again with the fixed helper
    os.replace(os.path.join(raw, name), os.path.join(old, name))
    try:
        wsapi_eu.fetch(name[:-5], record["host"], record["title"], raw, "")
        path = os.path.join(raw, name)
        fresh = json.load(open(path, encoding="utf-8"))
        fresh["relinked"] = True
        json.dump(fresh, open(path, "w", encoding="utf-8"), ensure_ascii=False)
    except Exception as error:  # keep the old record rather than lose the page
        print(f"{name}: failed {error!r}; old record kept", flush=True)
        os.replace(os.path.join(old, name), os.path.join(raw, name))
