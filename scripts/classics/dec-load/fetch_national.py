"""Rows and words for the official national anthems that have no row yet (national-anthems.csv, load=yes).

Robert, 18 Dec 2026: every official national anthem goes in; modern anthems load everywhere
(decision card, 16 Dec 2026). For each anthem with no row, or whose row found no words, this asks
Wikidata for the anthem's language, lyricist and pages, then takes the words from Wikisource where an
edition of the anthem is there, else from the original language's Wikipedia, else English Wikipedia.
New rows are appended to rows.jsonl (group "Anthems recheck", pack decanthems); words go to
raw/anthem/<id>.json in the same shape fetch_anthems.py writes.

Usage: fetch_national.py <work_dir> <list_dir>
"""
import csv
import json
import os
import re
import sys
import time
import unicodedata

import fetch_anthems

WD = "www.wikidata.org"


def entity(qid):
    data = fetch_anthems.api(WD, {"action": "wbgetentities", "ids": qid, "props": "claims|sitelinks|labels"})
    time.sleep(1)
    return (data or {}).get("entities", {}).get(qid) or {}


def claim_ids(item, prop):
    out = []
    for claim in item.get("claims", {}).get(prop, []):
        value = claim.get("mainsnak", {}).get("datavalue", {}).get("value")
        if isinstance(value, dict) and value.get("id"):
            out.append(value["id"])
    return out


def year(item, prop):
    for claim in item.get("claims", {}).get(prop, []):
        value = claim.get("mainsnak", {}).get("datavalue", {}).get("value")
        if isinstance(value, dict) and value.get("time"):
            return int(value["time"][:5].replace("+", ""))
    return None


def label(item, language="en"):
    labels = item.get("labels", {})
    for code in (language, "en"):
        if code in labels:
            return labels[code]["value"]
    return next(iter(labels.values()), {}).get("value", "")


def slug(text):
    text = unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode().lower()
    return re.sub(r"[^a-z0-9]+", "-", text).strip("-")[:60] or "anthem"


def editions(qid):
    """Wikidata items that are editions or versions of the anthem (P629), with their sitelinks."""
    data = fetch_anthems.api(WD, {"action": "query", "list": "search", "srsearch": f"haswbstatement:P629={qid}",
                                  "srlimit": "20"})
    time.sleep(1)
    found = []
    for hit in (data or {}).get("query", {}).get("search", []):
        found.append(entity(hit["title"]))
    return found


def page_blocks(host, title):
    data = fetch_anthems.api(host, {"action": "query", "prop": "revisions", "rvprop": "content|ids",
                                    "rvslots": "main", "titles": title, "redirects": "1"})
    time.sleep(1)
    try:
        page = data["query"]["pages"][0]
        revision = page["revisions"][0]
    except (TypeError, KeyError, IndexError):
        return None
    text = revision["slots"]["main"]["content"]
    found = fetch_anthems.blocks(text)
    if not found and "wikisource" in host:
        # Wikisource verse is often plain lines, not <poem>: keep the page body without markup.
        body = re.sub(r"(?s)\{\{[^{}]*\}\}|<[^>]+>|\[\[Category:[^\]]*\]\]", "", text)
        body = re.sub(r"\[\[(?:[^|\]]*\|)?([^\]]*)\]\]", r"\1", body).strip()
        if len(body) > 40:
            found = [body]
    if not found:
        return None
    return dict(host=host, page=page["title"], revid=revision["revid"], blocks=found,
                url=f"https://{host}/w/index.php?oldid={revision['revid']}")


def main(work_dir, list_dir):
    rows_path = os.path.join(work_dir, "rows.jsonl")
    rows = [json.loads(line) for line in open(rows_path, encoding="utf-8")]
    by_qid = {}
    for row in rows:
        for qid in re.findall(r"\bQ\d+\b", row.get("note") or ""):
            by_qid.setdefault(qid, []).append(row)
    out_dir = os.path.join(work_dir, "raw", "anthem")
    os.makedirs(out_dir, exist_ok=True)
    built = {os.path.basename(p)[:-5] for p in __import__("glob").glob(os.path.join(work_dir, "works", "*", "*.json"))}
    new_rows, counts = [], {"new row": 0, "words": 0, "no words": 0, "skipped": 0}
    used_ids = {row["id"] for row in rows}
    for anthem in csv.DictReader(open(os.path.join(list_dir, "national-anthems.csv"), encoding="utf-8")):
        if anthem["load"] != "yes" or anthem["wikidata"] in fetch_anthems.NEVER:
            continue
        qid = anthem["wikidata"]
        existing = by_qid.get(qid, [])
        if any(row["id"] in built for row in existing) or any(
                os.path.exists(os.path.join(out_dir, row["id"] + ".json")) and
                json.load(open(os.path.join(out_dir, row["id"] + ".json"), encoding="utf-8")).get("blocks")
                for row in existing):
            counts["skipped"] += 1
            continue
        item = entity(qid)
        language = "en"
        for lang_q in claim_ids(item, "P407"):
            lang_item = entity(lang_q)
            codes = [c["mainsnak"]["datavalue"]["value"] for c in lang_item.get("claims", {}).get("P218", [])
                     if c.get("mainsnak", {}).get("datavalue")]
            if codes:
                language = codes[0]
                break
        lyricists = claim_ids(item, "P676")
        author, died = "Unknown lyricist", None
        if lyricists:
            people = [entity(q) for q in lyricists[:3]]
            names = [label(person, language) for person in people]
            author = names[0] if len(names) == 1 else ", ".join(names[:-1]) + " and " + names[-1]
            years = [year(person, "P570") for person in people]
            died = max(years) if all(y is not None for y in years) else None
        title = label(item, language) or anthem["anthem"]
        if existing:
            row = existing[0]
        else:
            row_id = f"{language}-dec-{slug(title)}"
            while row_id in used_ids:
                row_id += "-n"
            used_ids.add(row_id)
            row = {"line": None, "id": row_id, "group": "Anthems recheck", "pack": "decanthems", "language": language,
                   "title": title, "author": author, "author_died": died, "kind_raw": "anthem", "kind": "poem",
                   "first_published": year(item, "P577"), "first_published_text": "",
                   "source": {"type": "search", "site": "anthem", "pages": ""},
                   "source_text": f"https://www.wikidata.org/wiki/{qid}", "hidden_in_countries": [],
                   "us_only": False, "adult": False,
                   "note": f"official national anthem (national-anthems.csv, Robert 18 Dec 2026); {anthem['countries']}; {qid}"}
            new_rows.append(row)
            counts["new row"] += 1
        record = {"id": row["id"], "title": row["title"], "language": row["language"], "blocks": []}
        candidates = []
        for edition in editions(qid):
            for key, link in edition.get("sitelinks", {}).items():
                if key.endswith("wikisource"):
                    host = ("wikisource.org" if key == "sourceswiki" else key[:-len("wikisource")] + ".wikisource.org")
                    candidates.append((0 if key.startswith(language) else 4, host, link["title"]))
        for key, link in item.get("sitelinks", {}).items():
            if key.endswith("wikisource"):
                candidates.append((0 if key.startswith(language) else 4, key[:-len("wikisource")] + ".wikisource.org", link["title"]))
            elif key == f"{language}wiki":
                candidates.append((2, f"{language}.wikipedia.org", link["title"]))
            elif key == "enwiki":
                candidates.append((3, "en.wikipedia.org", link["title"]))
        for _, host, page in sorted(candidates)[:5]:
            found = page_blocks(host, page)
            if found:
                record.update(found)
                break
        if not record["blocks"]:
            record["why"] = "no verse found on Wikisource or Wikipedia"
        counts["words" if record["blocks"] else "no words"] += 1
        json.dump(record, open(os.path.join(out_dir, row["id"] + ".json"), "w", encoding="utf-8"),
                  ensure_ascii=False, indent=1)
        print(row["id"], record.get("host", "-"), len(record["blocks"]), flush=True)
    with open(rows_path, "a", encoding="utf-8") as handle:
        for row in new_rows:
            handle.write(json.dumps(row, ensure_ascii=False) + "\n")
    print(counts)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
