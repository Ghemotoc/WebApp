"""Check the classics' Story Atlases and write them as SQL parts for the ATLAS mode of Load classics.

What it is for: Robert asked on 12 Dec 2026 for public Story Atlases on the classic plays (character
pages, relationship map, family tree, story world, timeline). Each Atlas is a JSON file in
content/classics/atlases/ (one per work, named by the pack id). This script checks every file
against the play's own text, fills in what the text can tell (where each character first speaks),
and writes SQL that scripts/classics/load-classic-atlas.sql loads.
Who calls it: the "Load classics" workflow (confirm ATLAS), or a person checking files locally:
    python3 -I scripts/classics/build-atlas-sql.py <out dir> [atlas.json ...]
    python3 -I scripts/classics/build-atlas-sql.py --check [atlas.json ...]
What it calls: the packs in content/classics/bulk-2026-11/ (read only) and load-classic-atlas.sql.

An Atlas file holds: id, author, title, public_areas, characters [{name, speaker: [labels as the
text writes them], role, gender, sheet {...}, from_chapter?}], relationships [{from, to, kind,
note, from_chapter?, ...}], world [{preset, entries [{title, body, tags?, from_chapter?}]}] and
events [{chapter, date?, title, description}] ("date" is the line shown above it, the chapter title by default; plays whose live chapters are whole acts give the scene there). An event shows from its own chapter unless it says
"from_chapter": "" (no guard); the first scene's events never need one.
"""
import glob
import gzip
import json
import os
import re
import secrets
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ATLASES = os.path.join(HERE, "..", "..", "content", "classics", "atlases", "*.json")
PACKS = os.path.join(HERE, "..", "..", "content", "classics", "bulk-2026-11", "works-*.jsonl.gz")
LOADER = os.path.join(HERE, "load-classic-atlas.sql")
PART_LIMIT_BYTES = 400_000

ROLES = {"protagonist", "deuteragonist", "antagonist", "supporting", "minor", "mentioned"}
KINDS = {"parent_of", "sibling_of", "partner_of", "cousin_of", "loves", "made", "friend_of", "ally_of",
         "mentors", "works_for", "enemy_of", "resents", "killed", "custom"}
PRESETS = {"premise", "world", "magic", "cosmology", "factions", "history", "glossary", "themes", "images",
           "forms", "people_places", "sources"}
SHEET_KEYS = {"also_known_as", "species", "pronouns", "age_or_born", "life_status", "occupation", "origin",
              "appearance", "distinguishing_marks", "voice", "personality", "wants", "needs", "fear_or_wound",
              "secrets", "values_and_code", "backstory", "arc", "key_lines", "notes"}
AREAS = {"characters", "relationship_map", "family_tree", "bible", "timeline"}



def part_limits():
    """The lines right after "begin" in every part: the part's own time limit (PART_MINUTES x 60 - 10
    seconds, the runner's PART_MINUTES, default 5) and a 60-second limit on waiting for a lock. Both
    are "set local", so they end with the part's transaction and never stay on a pooled session
    (SECURITY and the CTO, 24 Dec 2026)."""
    minutes = os.environ.get("PART_MINUTES", "5")
    if not re.fullmatch(r"[1-9][0-9]{0,4}", minutes):
        raise SystemExit("PART_MINUTES must be a whole number, 1 or more.")
    return f"set local statement_timeout = '{int(minutes) * 60 - 10}s';\nset local lock_timeout = '60s';\n"

def dollar_quote(text):
    """Wrap text in a dollar-quote tag that does not appear inside it."""
    while True:
        tag = "$a" + secrets.token_hex(4) + "$"
        if tag not in text:
            return f"{tag}{text}{tag}"


def pack_works():
    """Every packed work by id, chapters included (the text the Atlas is checked against)."""
    works = {}
    for path in glob.glob(PACKS):
        for line in gzip.open(path, "rt", encoding="utf-8"):
            if line.strip():
                work = json.loads(line)
                # Lines that only correct an author, or fill its page, have no id.
                if work.get("id") and work.get("chapters"):
                    works[work["id"]] = work
    return works


def first_speech(chapters, labels):
    """The title of the first chapter where one of the labels speaks ("**Label.**") or is named in a
    stage direction in bold ("Enter **Label**"). Returns None when the text never shows them."""
    patterns = [re.compile(r"\*\*" + re.escape(label) + r"[.*]") for label in labels]
    for chapter in chapters:
        if chapter["title"].lower().startswith("dramatis personae"):
            continue
        if any(pattern.search(chapter["body"]) for pattern in patterns):
            return chapter["title"]
    return None


class Problems(list):
    """The problems found in one file; the build stops if there are any."""

    def need(self, condition, message):
        if not condition:
            self.append(message)


def check_and_fill(atlas, work):
    """Check one Atlas against its work and fill in first appearances and event guards.

    Returns: (the Atlas ready for the loader, a list of problems).
    """
    problems = Problems()
    titles = [chapter["title"] for chapter in work["chapters"]]
    problems.need(atlas["title"] == work["title"] and atlas["author"] == work["author"], "title or author differs from the pack")
    problems.need(set(atlas.get("public_areas", [])) <= AREAS, "unknown public area")
    names = set()
    for character in atlas.get("characters", []):
        name = character["name"]
        problems.need(name not in names, f"{name}: named twice")
        names.add(name)
        problems.need(1 <= len(name) <= 120, f"{name}: name length")
        problems.need(character.get("role", "supporting") in ROLES, f"{name}: role")
        problems.need(character.get("gender") in (None, "she", "he", "they"), f"{name}: gender")
        problems.need(set(character.get("sheet", {})) <= SHEET_KEYS, f"{name}: unknown sheet key")
        labels = character.get("speaker") or [name]
        first = first_speech(work["chapters"], labels)
        if character.get("role") != "mentioned":
            problems.need(first is not None, f"{name}: never speaks or enters as {labels}")
        character["first_chapter"] = first
        character.pop("speaker", None)
    for link in atlas.get("relationships", []):
        problems.need(link["from"] in names and link["to"] in names, f"relationship {link['from']} -> {link['to']}: not in the cast")
        problems.need(link["kind"] in KINDS, f"relationship kind {link['kind']}")
        problems.need(len(link.get("note", "")) <= 1000, f"relationship note too long ({link['from']} -> {link['to']})")
        problems.need(link["kind"] != "custom" or 1 <= len(link.get("custom_label", "")) <= 60, "custom label")
        if link["kind"] == "cousin_of":
            link.setdefault("cousin_degree", 1)
            link.setdefault("cousin_removed", 0)
    for section in atlas.get("world", []):
        problems.need(section.get("preset") in PRESETS or section.get("name"), f"world section {section}")
        for entry in section.get("entries", []):
            problems.need(1 <= len(entry["title"]) <= 200, f"world entry title {entry['title'][:40]}")
    for event in atlas.get("events", []):
        problems.need(event["chapter"] in titles, f"event chapter {event['chapter']!r} is not a chapter")
        problems.need(1 <= len(event["title"]) <= 200 and len(event.get("description", "")) <= 5000, f"event {event['title'][:40]}")
        problems.need(len(event.get("date", "")) <= 80, f"event date too long {event.get('date')}")
        # Each event shows from its own scene, so the timeline grows as the reader reads.
        if "from_chapter" not in event:
            event["from_chapter"] = event["chapter"]
    for item in atlas.get("relationships", []) + [e for s in atlas.get("world", []) for e in s.get("entries", [])] + atlas.get("events", []):
        if item.get("from_chapter"):
            problems.need(item["from_chapter"] in titles, f"from_chapter {item['from_chapter']!r} is not a chapter")
    return atlas, problems


def main(arguments):
    check_only = arguments[:1] == ["--check"]
    out_dir = None if check_only else arguments[0]
    paths = arguments[1:] or sorted(glob.glob(ATLASES))
    works = pack_works()
    ready, failed = [], 0
    for path in paths:
        atlas = json.load(open(path, encoding="utf-8"))
        work = works.get(atlas["id"])
        if work is None:
            print(f"{path}: no packed work with id {atlas['id']}")
            failed += 1
            continue
        atlas, problems = check_and_fill(atlas, work)
        # The loader finds the play by title, author and language (a German Macbeth beside the English).
        atlas["language"] = work["language"]
        # ... and by its translator, or under the title and author it had before a label fix (LABELS-1).
        for key in ("translator_name", "was_translator_name", "source_url", "was_title", "was_author"):
            if work.get(key):
                atlas[key] = work[key]
        for problem in problems:
            print(f"{os.path.basename(path)}: {problem}")
        failed += bool(problems)
        ready.append(atlas)
        print(f"{atlas['title']}: {len(atlas.get('characters', []))} characters, "
              f"{len(atlas.get('relationships', []))} relationships, {len(atlas.get('events', []))} events")
    if failed:
        print(f"{failed} file(s) with problems; nothing written.")
        return 1
    if check_only:
        return 0
    loader = open(LOADER, encoding="utf-8").read()
    os.makedirs(out_dir, exist_ok=True)
    parts, current = [], []
    for atlas in ready:
        call = f"select pg_temp.load_classic_atlas({dollar_quote(json.dumps(atlas, ensure_ascii=False))}::jsonb);\n"
        if current and sum(len(c) for c in current) + len(call) > PART_LIMIT_BYTES:
            parts.append(current)
            current = []
        current.append(call)
    if current:
        parts.append(current)
    for number, calls in enumerate(parts, 1):
        with open(os.path.join(out_dir, f"part-{number:03d}.sql"), "w", encoding="utf-8") as out:
            out.write(f"-- Classic Story Atlases: part {number} of {len(parts)}. Safe to run twice.\n\nbegin;\n"
                      + part_limits() + "\n" + loader + "\n" + "".join(calls) + "\ncommit;\n")
    print(f"{len(ready)} atlases in {len(parts)} parts, written to {out_dir}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
