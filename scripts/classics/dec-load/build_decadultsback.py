"""decadultsone (one book) and decadultsback (the other 23): each listed work rated 18_plus with the
mature flag and its country list; the one book also gets a republish row. No text.
Usage: python3 build_decadultsback.py <finding fields .json> <countries before .json>"""
import gzip, json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT = os.path.join(ROOT, "content", "classics", "bulk-2026-11", "works-{}.jsonl.gz")
FR_CLOSED = False  # one switch for France, for all of them
FIRST = "pt-the-good-black-man"
GROUP_A = {"fr-dangerous-liaisons", "de-dream-story", "fr-the-diary-of-a-chambermaid"}
GROUP_C = {"fr-dec-justine-ou-les-malheurs-de-la-vertu", "fr-dec-les-infortunes-de-la-vertu", "fr-dec-histoire-de-juliette",
           "fr-dec-la-philosophie-dans-le-boudoir", "fr-dec-les-crimes-de-lamour", "fr-dec-aline-et-valcour",
           "pt-the-good-black-man", "pt-the-baron-of-lavos"}
def added(work_id):
    codes = {"AU"} if work_id in GROUP_A else {"AU", "NZ", "NO", "DE"}
    if work_id in GROUP_C: codes |= {"CA", "RO"}
    if FR_CLOSED: codes.add("FR")
    return codes
finding = {key: dict(value, id=key) for key, value in json.load(open(sys.argv[1], encoding="utf-8")).items()}
before = {row[0]: set(row[4].split()) for row in json.load(open(sys.argv[2], encoding="utf-8"))}
assert len(finding) == len(before) == 24 and set(finding) == set(before)
packs = {"decadultsone": [], "decadultsback": []}
for work_id in before:
    f = finding[work_id]
    base = {key: f[key] for key in ("id", "title", "author", "language", "source_url")}
    row = dict(base, details_only=True, flags_only=True, chapters=[], rating="18_plus", mature_content=True,
               hidden_in_countries=sorted(before[work_id] | added(work_id)))
    name = "decadultsone" if work_id == FIRST else "decadultsback"
    packs[name].append(row)
    if work_id == FIRST:
        packs[name].append(dict(base, republish=True, chapters=[]))
for name, rows in packs.items():
    with gzip.open(OUT.format(name), "wt", encoding="utf-8") as out:
        for row in rows: out.write(json.dumps(row, ensure_ascii=False) + "\n")
    print(name, len(rows), "rows")
