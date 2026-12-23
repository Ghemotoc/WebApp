"""Hidden countries for rows whose "Hidden in" column was empty but whose note says where the
work is still protected (16 Dec 2026). Strict reading: when in doubt, hide.

Rules, from the note's own words:
- "France" -> France and its overseas territories; "the US" / "check US" / "first printed" after
  1930 -> the US and its territories; "life+80/100" -> the longer-term countries;
- a death year after 1955 ("d. 1961"), or "protected until <year>" / "hide where protected"
  -> every life + 70 (or longer) country, the US only when first published after 1930.
Rows already carrying hidden countries, anthem and anthology rows are left alone.

Usage: python3 protect.py <work dir>   (rewrites rows.jsonl in place; keeps rows.jsonl.bak)
"""
import json
import os
import re
import shutil
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from prepare import ALL_COUNTRIES, LIFE_PLUS_70, LONGER_TERMS, US_AND_TERRITORIES  # noqa: E402

FRANCE = ["FR", "BL", "GF", "GP", "MF", "MQ", "NC", "PF", "PM", "RE", "TF", "WF", "YT"]
NOTE = re.compile(r"(?i)hide|hidden|only where|protected|free only|check us|first printed")


def published(row):
    year = row.get("first_published")
    if year:
        return int(year)
    found = re.search(r"(?i)(?:first printed|printed|published)\s+(1[5-9]\d\d|20[0-2]\d)", row.get("note") or "")
    return int(found.group(1)) if found else None


def hidden_for(row):
    note = row.get("note") or ""
    hidden = set()
    year = published(row)
    us_protected = year is None or year > 1930
    deaths = [int(d) for d in re.findall(r"d\.\s?(\d{4})", note)]
    # Places named in the note.
    if re.search(r"\bFrance\b", note):
        hidden |= set(FRANCE)
    if re.search(r"(?i)hidden in Russia|Russia until", note):
        hidden.add("RU")
    if re.search(r"(?i)\bUS\b|United States", note):
        explicit = re.search(r"(?i)hidden in (france and )?the US|and the US|and in the US|check US|US status|hidden there", note)
        after_1930 = re.search(r"(?i)after 1930", note)
        if explicit or (after_1930 and us_protected) or (us_protected and re.search(r"(?i)US[:;]? .{0,40}hidden", note)):
            hidden |= set(US_AND_TERRITORIES)
    if re.search(r"(?i)life\+80|life\+100|longer", note):
        hidden |= set(LONGER_TERMS)
    # Protected by the author's or translator's death: life + 70 countries (the US by printing date).
    broad = (any(d > 1955 for d in deaths)
             or re.search(r"(?i)hide where protected|HIDDEN where protected|protected until|EU UK|EU/UK|in the EU|most countries", note))
    if broad:
        hidden |= set(LIFE_PLUS_70) | set(LONGER_TERMS)
        if not us_protected and not re.search(r"(?i)hidden in (france and )?the US|check US", note):
            hidden -= set(US_AND_TERRITORIES)
    if re.search(r"(?i)publisher right", note):
        hidden |= set(LIFE_PLUS_70)  # the EU's right in works first published after the author's death
    if re.search(r"(?i)\(US: check\)|US: check", note):
        hidden |= set(US_AND_TERRITORIES)
    if any(1945 < d <= 1955 for d in deaths):
        hidden |= set(LONGER_TERMS)  # life + 80 and longer
    return sorted(hidden)


def main(work_dir):
    path = os.path.join(work_dir, "rows.jsonl")
    if not os.path.exists(path + ".bak"):
        shutil.copy(path, path + ".bak")
    rows = [json.loads(line) for line in open(path + ".bak", encoding="utf-8")]  # always from the original
    changed = 0
    for row in rows:
        if row["hidden_in_countries"] or not NOTE.search(row.get("note") or ""):
            continue
        if row["group"] in ("Anthems", "Anthems recheck", "Brazilian anthems") or row["source"]["type"] == "anthology":
            continue
        hidden = hidden_for(row)
        if hidden:
            row["hidden_in_countries"] = hidden
            row["hidden_reason"] = "note: " + (row.get("note") or "")[:120]
            changed += 1
            everywhere = len(set(ALL_COUNTRIES) - set(hidden)) < 40
            print(f"{row['id']}: {len(hidden)} countries{' (nearly everywhere)' if everywhere else ''} | {row['note'][:80]}")
    with open(path, "w", encoding="utf-8") as handle:
        for row in rows:
            handle.write(json.dumps(row, ensure_ascii=False) + "\n")
    print(f"{changed} rows now hidden where protected")


if __name__ == "__main__":
    main(sys.argv[1])
