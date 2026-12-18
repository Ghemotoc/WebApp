"""Download the words of the re-checked anthems (anthems-recheck.csv) from Wikipedia.

README, "Anthems to re-check": take the words in the original language from the Wikipedia pages the
list names. Robert, 16 Dec 2026: modern anthems load everywhere; leave out micronations, private
groups and banned regimes. Each anthem gets raw/anthem/<id>.json: the page used, its revision, and
every verse block (<poem> or a verse template) found on it, in page order. The reader later picks
the blocks that are the original words.

Usage: fetch_anthems.py <work_dir>
"""
import json
import os
import re
import sys
import time
import urllib.parse
import urllib.request

USER_AGENT = "GhemotocBot/0.1 (hello@ghemotoc.tech)"
# Not a country, region, town or institution, or a banned regime (README, 16 Dec 2026).
LEAVE_OUT = re.compile(r"(?i)aerica|asgardia|esperant|outremeuse|sealand|seborga|hutt river|molossia|ladonia|"
                       r"liberland|horst.wessel|islamic emirate|taliban|kosovo")
NEVER = {"Q108167408", "Q579160"}  # the Taliban's anthem; Kosovo's (no words)


def api(host, params):
    params = dict(params, format="json", formatversion="2")
    url = f"https://{host}/w/api.php?" + urllib.parse.urlencode(params)
    for attempt in range(3):
        try:
            request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
            with urllib.request.urlopen(request, timeout=60) as response:
                return json.loads(response.read().decode("utf-8"))
        except Exception:  # retried slowly, then given up
            time.sleep(5 * (attempt + 1))
    return None


def blocks(wikitext):
    """Verse blocks in page order: <poem> tags and the common verse templates."""
    found = []
    for match in re.finditer(r"(?is)<poem[^>]*>(.*?)</poem>|\{\{\s*(?:poemquote|poem quote|verse|cquote|quote)\s*\|(.*?)\}\}",
                             wikitext):
        text = match.group(1) if match.group(1) is not None else match.group(2)
        text = re.sub(r"(?s)<ref[^>]*/>|<ref[^>]*>.*?</ref>|<!--.*?-->", "", text)
        text = re.sub(r"\[\[(?:[^|\]]*\|)?([^\]]*)\]\]", r"\1", text)
        text = re.sub(r"'''?|<br\s*/?>|</?(?:i|b|small|big|center|span|div|sup|sub|u|s)[^>]*>", "", text)
        text = re.sub(r"\{\{[^{}]*\}\}", "", text)
        lines = [line.strip() for line in text.split("\n")]
        text = "\n".join(lines).strip()
        if len(text) > 40:
            found.append(text)
    return found


def main(work_dir):
    out_dir = os.path.join(work_dir, "raw", "anthem")
    os.makedirs(out_dir, exist_ok=True)
    rows = [json.loads(line) for line in open(os.path.join(work_dir, "rows.jsonl"), encoding="utf-8")]
    rows = [row for row in rows if row["group"] == "Anthems recheck"]
    counts = {"found": 0, "none": 0, "left out": 0}
    for row in rows:
        path = os.path.join(out_dir, row["id"] + ".json")
        if os.path.exists(path):
            continue
        qid = (re.search(r"\bQ\d+\b", row["note"]) or [None])[0]
        record = {"id": row["id"], "title": row["title"], "language": row["language"], "blocks": []}
        if qid in NEVER or LEAVE_OUT.search(row["note"] + " " + row["title"]):
            record["why"] = "left out: micronation, private group, banned regime, Taliban or Kosovo (Robert, 16 Dec 2026)"
            counts["left out"] += 1
        else:
            pages = (row["source"].get("pages") or "").split()
            # The original language's Wikipedia first, then English, then the rest.
            pages.sort(key=lambda url: (not url.startswith(f"https://{row['language']}.wikipedia"),
                                        not url.startswith("https://en.wikipedia")))
            for url in pages[:4]:
                host = urllib.parse.urlparse(url).netloc
                title = urllib.parse.unquote(url.split("/wiki/", 1)[1]).replace("_", " ")
                data = api(host, {"action": "query", "prop": "revisions", "rvprop": "content|ids",
                                  "rvslots": "main", "titles": title, "redirects": "1"})
                time.sleep(1)
                try:
                    page = data["query"]["pages"][0]
                    revision = page["revisions"][0]
                except (TypeError, KeyError, IndexError):
                    continue
                found = blocks(revision["slots"]["main"]["content"])
                if found:
                    record.update(host=host, page=page["title"], revid=revision["revid"], blocks=found,
                                  url=f"https://{host}/w/index.php?oldid={revision['revid']}")
                    break
            counts["found" if record["blocks"] else "none"] += 1
            if not record["blocks"]:
                record["why"] = "no verse found on the Wikipedia pages listed"
        json.dump(record, open(path, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print(counts)


if __name__ == "__main__":
    main(sys.argv[1])
