"""Download the plain-text catalogue books the December list names (CLASSICS-BULK-DEC, 16 Dec 2026).

The catalogue's own website is for people and turns bots away, so this reads its public
mirrors (the official one at gutenberg.pglaf.org answered at about 70 KB/s on 16 Dec 2026, so
three faster mirrors take turns), one file at a time with a pause between requests, as
content/classics/README.md asks. Finished files are skipped, so stopping and starting is safe.
Usage: python3 -I fetch_pg.py <work dir> [<group> ...]   (default: every group, smallest first)
Output: <work dir>/raw/pg/<number>.txt, or <number>.missing when the mirror has no text.
"""
import json
import os
import sys
import time
import urllib.error
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from order import groups_in_order  # noqa: E402

USER_AGENT = "GhemotocBot/0.1 (hello@ghemotoc.tech)"
MIRRORS = ["https://ftp.mirrorservice.org/sites/ftp.ibiblio.org/pub/docs/books/gutenberg",
           "https://mirror.csclub.uwaterloo.ca/gutenberg", "https://gutenberg.nabasny.com"]
TURN = [0]


def get(url):
    """The bytes at url, or None on 404; backs off on other errors."""
    for attempt in range(6):
        try:
            request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
            with urllib.request.urlopen(request, timeout=120) as response:
                return response.read()
        except urllib.error.HTTPError as error:
            if error.code == 404:
                return None
            time.sleep(10 * (attempt + 1))
        except Exception:
            time.sleep(10 * (attempt + 1))
    return None


def fetch(number, out_dir):
    path = os.path.join(out_dir, f"{number}.txt")
    if os.path.exists(path) or os.path.exists(path[:-4] + ".missing"):
        return
    # The UTF-8 text first ("-0"), then the Latin-1 ("-8") and the plain ASCII file.
    folder = "/".join(number[:-1]) or "0"
    for name, encoding in ((f"{number}-0.txt", "utf-8"), (f"{number}-8.txt", "latin-1"), (f"{number}.txt", "latin-1")):
        # One mirror per shard (SHARD=0..2 in the environment), or the three in turn.
        shard = os.environ.get("SHARD")
        mirror = MIRRORS[int(shard)] if shard is not None else MIRRORS[TURN[0] % len(MIRRORS)]
        TURN[0] += 1
        data = get(f"{mirror}/{folder}/{number}/{name}")
        time.sleep(1)
        if data:
            text = data.decode(encoding, errors="replace")
            open(path, "w", encoding="utf-8").write(text)
            print(f"{number}: {len(text):,} characters", flush=True)
            return
    open(path[:-4] + ".missing", "w").write("not on the mirror\n")
    print(f"{number}: MISSING", flush=True)


def main(work_dir, groups):
    out_dir = os.path.join(work_dir, "raw", "pg")
    os.makedirs(out_dir, exist_ok=True)
    rows = [json.loads(line) for line in open(os.path.join(work_dir, "rows.jsonl"), encoding="utf-8")]
    for group in groups or groups_in_order():
        for row in rows:
            if row["group"] == group and row["source"]["type"] == "pg":
                for number in row["source"]["ids"]:
                    shard = os.environ.get("SHARD")
                    if shard is None or int(number) % len(MIRRORS) == int(shard):
                        fetch(number, out_dir)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2:])
