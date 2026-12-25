"""Give hymns, anthems and carols their own tag: hymn, anthem, carol (Robert, 25 Dec 2026).

What it is for: Robert, 25 Dec 2026 10:59 UTC: hymns, anthems and carols "should get a tag for
hymn, anthem, or carol". A work gets the tag when the whole work is one of these, or most of its
chapters are; a work that is truly two of them gets both. Single songs inside larger mixed books
get nothing. The choice comes from the pack each work was gathered in (the hymn, carol and anthem
lists), classic_works.anthem_kind, and, for works outside those lists, a reading of the title,
blurb and contents, written out below with the reason.
Who calls it: a person, once, from the repository root:
  python3 scripts/classics/dec-load/build_hac_tags.py
What it does:
  1. adds the new tags to the works' lines in content/classics/tags/classic-tags.jsonl (the list
     TAGS2 loads), after the tags each line already has, so TAGS2 keeps them;
  2. writes content/classics/tags/classic-tags-hac.jsonl, the details-only list for the works
     already live: each line keeps the genres and tags the work has on the platform now (the
     TAGS1 list for works live then, the classic-tags.jsonl line for works loaded since) and only
     adds the new tags;
  3. writes content/classics/plan-2026-12/hymn-anthem-carol-doubtful.tsv, the works where the
     choice needed judgement, with the choice and the reason;
  4. checks that no work's moods change (the moods come from genres and tags through
     mood-rules.tsv, and none of the three tags has a rule).
Running it twice changes nothing the second time.
"""
import collections
import glob
import gzip
import json
import os
import re
import subprocess
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "scripts", "classics"))
TAGS = os.path.join(ROOT, "content", "classics", "tags")
PACKS = os.path.join(ROOT, "content", "classics", "bulk-2026-11")
LIST = os.path.join(TAGS, "classic-tags.jsonl")
LIVE_LIST = os.path.join(TAGS, "classic-tags-hac.jsonl")
DOUBTFUL = os.path.join(ROOT, "content", "classics", "plan-2026-12", "hymn-anthem-carol-doubtful.tsv")
LOADED = os.path.expanduser("~/Ghemotoc/dec-raw/logs/loaded-packs.txt")
# The commit the TAGS1 run (22 Dec 2026, run 51161229863) loaded the tag list from.
TAGS1_COMMIT = "c237c3594"
NEW = ("hymn", "anthem", "carol")

# The lists the works were gathered in: every song in them is that kind.
HYMN_PACK, CAROL_PACK, ANTHEM_PACKS = "dechymns", "deccarols", ("decanthems", "decbrhinos")

# Songs in the hymn list that are not religious hymns: patriotic, party and workers' songs.
NOT_HYMN = {
    "fr-dec-les-allobroges-2": ("anthem", "Savoy's patriotic song, sung as the region's anthem; not a religious hymn"),
    "it-dec-the-workers-anthem": ("", "Turati's socialist workers' song: neither a religious hymn nor a national or local anthem"),
    "pl-dec-marsz-gwardii-ludowej": ("", "a wartime march of the People's Guard: neither a hymn nor an anthem"),
    "pl-dec-polonez-kosciuszki": ("", "a patriotic song of the November Rising: not a hymn, never an anthem"),
    "ru-dec-d21299d6d5": ("", "Minsky's workers' song: not a religious hymn, not a national or local anthem"),
}

# Works outside the three lists, read one by one: (tags, doubtful?, reason).
READ = {
    # Anthems: the text of a national or regional anthem.
    "es-national-anthem-of-chile": ("anthem", False, "the words of Chile's national anthem"),
    "fr-the-dessalinienne": ("anthem", False, "the words of Haiti's national anthem"),
    "pt-a-portuguesa": ("anthem", False, "the words of Portugal's national anthem"),
    "pt-hymn-of-the-independence-of-brazil": ("anthem", False, "one of Brazil's official national hymns"),
    "pt-hymn-to-the-flag": ("anthem", False, "Brazil's official Hymn to the Flag"),
    "es-dec-himno-nacional-del-ecuador-para-piano": ("anthem", False, "the words of Ecuador's national anthem"),
    "en-dec-the-philippine-hymn": ("anthem", False, "the English words of the Philippine national anthem"),
    "hu-hymn": ("anthem", False, "Kölcsey's Himnusz, Hungary's national anthem"),
    "sq-hymn-to-the-flag": ("anthem", False, "Hymni i Flamurit, Albania's national anthem"),
    "pl-dabrowski-s-mazurka": ("anthem", False, "Mazurek Dąbrowskiego, Poland's national anthem"),
    "da-dec-kong-christian-stod-ved-hjen-mast": ("anthem", False, "Denmark's royal anthem"),
    "de-the-song-of-the-germans": ("anthem", True, "the whole song; only its third stanza is Germany's anthem today"),
    "ro-our-language": ("anthem", True, "Mateevici's poem, five of whose twelve stanzas are Moldova's national anthem"),
    "el-hymn-to-liberty": ("anthem", True, "a long poem whose first stanzas are the anthem of Greece and Cyprus; the work is known as that anthem"),
    "gl-the-pines": ("anthem", True, "Pondal's poem, part of which is the anthem of Galicia"),
    "ro-hymn-of-the-moldavians-for-new-year-1829": ("", True, "a patriotic New Year hymn of 1829, never adopted as an anthem and not religious"),
    "es-dec-el-grito-nacional": ("", True, "a liberal patriotic song of 1824, never adopted as an anthem"),
    "hr-hymn-to-liberty": ("", True, "Gundulić's hymn to liberty from Dubravka: a celebrated poem, not Dubrovnik's anthem and not religious"),
    # Hymns: works that are, all or mostly, religious hymns.
    "en-dec-the-christian-hymn-book": ("hymn", False, "a congregational hymn book"),
    "en; la-dec-hymni-ecclesiae": ("hymn", False, "Newman's collection of the Church's Latin hymns"),
    "en-dec-the-psalms-of-david": ("hymn", False, "Watts's Psalms rewritten as hymns for worship"),
    "ro-dec-psaltirea-in-versuri": ("hymn", False, "Dosoftei's Psalter in verse, the Psalms as songs"),
    "id-dec-te-deum": ("hymn", False, "the Te Deum, an early Christian hymn"),
    "en-dec-the-homeric-hymns": ("hymn", False, "hymns to the Greek gods, all the book is"),
    "grc-dec-homerikoi-hymnoi": ("hymn", False, "the Homeric Hymns in Greek"),
    "grc-dec-orphikoi-hymnoi": ("hymn", False, "the Orphic Hymns in Greek"),
    "en-dec-the-hymns-of-the-rigveda-griffith": ("hymn", False, "the Rigveda: 1,028 hymns to the gods"),
    "sa-dec-rigveda": ("hymn", False, "the Rigveda in Sanskrit: 1,028 hymns to the gods"),
    "pa-dec-guru-granth-sahib": ("hymn", False, "the Sikh scripture, made of the Gurus' hymns"),
    "en-dec-the-world-english-bible-web-psalms": ("hymn", True, "the 150 Psalms, the Bible's own hymn book"),
    "he-dec-psalm-151": ("hymn", True, "a single psalm, a song of praise"),
    "he-dec-psalm-69": ("hymn", True, "a single psalm, a song of supplication"),
    "de-evening-song": ("hymn", True, "Claudius's Abendlied, sung as a church hymn (in the German hymn books)"),
    "sa-dec-atharvaveda": ("", True, "the Atharvaveda is mostly charms and spells, not hymns of worship"),
    "en-dec-atharva-veda-samhita-whitney": ("", True, "the Atharvaveda is mostly charms and spells, not hymns of worship"),
    "la-dec-homeri-carmina-et-cycli-epici-reliqui-pars-tertia-hymni": ("", True, "the Homeric Hymns stand beside the Battle of the Frogs and Mice, epigrams and the epic fragments"),
    "de-dec-hymnen-an-die-nacht-die-christenheit-oder-europa": ("", True, "Novalis's Hymnen an die Nacht are a cycle of prose poems, not hymns for singing; with an essay"),
    "it-hymn-to-satan": ("", True, "Carducci's ode to Satan as reason and progress, not a religious hymn"),
    "en-dec-the-egyptian-book-of-the-dead-renouf": ("", True, "mostly spells, with some hymns"),
    "en-dec-the-book-of-the-dead": ("", True, "Budge's study of the spells, hymns and prayers"),
    # Carols.
    "en-dec-lyrics-legends-of-christmas-tide": ("", True, "Christmas poems mixing a few carols with lyrics and legends"),
    "classic-15-a-christmas-carol": ("", True, "Dickens's novel, not a carol"),
    "de-dec-das-weihnachtslied": ("", True, "a story for girls, not a song"),
}

# A Christmas or Epiphany song in the hymn list is a carol too; an Advent hymn is not.
CHRISTMAS = re.compile(r"(?i)christmas|weihnachtslied|julesalme|julpsalm|julsång|epiphany carol|adeste|"
                       r"nativity|puer natus|in dulci jubilo|krybbe|bethlehem|betlehem|herald angels|midnight clear")
NOT_CHRISTMAS = {"cs-dec-o-ujmi-ruku-moji", "de-dec-so-nimm-denn-meine-hande", "en-dec-hymn-to-the-mother-of-the-gods",
                 "en-dec-if-you-could-hie-to-kolob", "en-dec-hymns-of-the-early-church", "en-dec-sacred-hymns-from-the-german",
                 "de; en-dec-dr-martin-luthers-deutsche-geistliche-lieder-2", "da-dec-vr-velkommen-herrens-ar"}
# A carol from a hymn book, or sung as a church hymn, is a hymn too.
CHURCH = re.compile(r"(?i)^the army and navy hymnal/|^śpiewnik kościelny/|^hymns for advent")
CHURCH_BLURB = re.compile(r"(?i)\bjulpsalm|\bpsalm|christmas hymn|epiphany hymn|cradle hymn|advent hymn|^a hymn|"
                          r"latin advent hymn|alten hymnus")
NOT_CAROL = {"en-dec-the-army-and-navy-hymnal-hymns-for-the-beauty-of-the-earth": "Pierpoint's hymn of thanks for the earth, not a Christmas song"}


def pack_rows():
    """Every pack row by work id: {id: [(pack, row), ...]}, and the anthem_kind each work has."""
    rows, kinds = collections.defaultdict(list), {}
    for path in sorted(glob.glob(os.path.join(PACKS, "works-*.jsonl.gz"))):
        pack = os.path.basename(path)[6:-9]
        with gzip.open(path, "rt", encoding="utf-8") as lines:
            for line in lines:
                row = json.loads(line)
                if "id" not in row:
                    continue
                rows[row["id"]].append((pack, row))
                if row.get("anthem_kind"):
                    kinds[row["id"]] = row["anthem_kind"]
    return rows, kinds


def full_row(entries):
    """The row a work's text came from (chapters, not a details-only change), from its lists first."""
    full = [(pack, row) for pack, row in entries if row.get("chapters") and not row.get("details_only")]
    for pack, row in full:
        if pack in (HYMN_PACK, CAROL_PACK) + ANTHEM_PACKS:
            return pack, row
    return full[0] if full else (None, {})


def choose(work_id, entries, kinds, doubtful):
    """The new tags one work gets, in NEW's order. Adds a row to doubtful where judgement was needed."""
    packs = {pack for pack, _ in entries}
    _, row = full_row(entries)
    text = f"{row.get('title') or ''} {row.get('blurb') or ''}"
    found = set()
    if work_id in READ:
        tags, unsure, reason = READ[work_id]
        found |= set(tags.split()) if tags else set()
        if unsure:
            doubtful.append((work_id, row.get("title"), tags or "none", reason))
        return [tag for tag in NEW if tag in found]
    if kinds.get(work_id) or packs & set(ANTHEM_PACKS):
        found.add("anthem")
    if HYMN_PACK in packs:
        if work_id in NOT_HYMN:
            tags, reason = NOT_HYMN[work_id]
            found |= set(tags.split()) if tags else set()
            doubtful.append((work_id, row.get("title"), tags or "none", reason))
        else:
            found.add("hymn")
            if work_id not in NOT_CHRISTMAS and CHRISTMAS.search(text):
                found.add("carol")
    if CAROL_PACK in packs or "Under the Same Star" in (row.get("title") or ""):
        if work_id in NOT_CAROL:
            found.add("hymn")
            doubtful.append((work_id, row.get("title"), "hymn", NOT_CAROL[work_id]))
        else:
            found.add("carol")
            # A collection of carols stays a carol book, whatever hymns it holds.
            collection = "Under the Same Star" in (row.get("title") or "")
            if not collection and (CHURCH.search(row.get("title") or "") or CHURCH_BLURB.search(row.get("blurb") or "")):
                found.add("hymn")
    return [tag for tag in NEW if tag in found]


def read_jsonl(path):
    with open(path, encoding="utf-8") as lines:
        return [json.loads(line) for line in lines if line.strip()]


def write_jsonl(path, works):
    with open(path, "w", encoding="utf-8") as out:
        for work in works:
            out.write(json.dumps(work, ensure_ascii=False) + "\n")


def with_new(work, tags):
    """The work's line with the new tags after its own, none twice."""
    copy = dict(work)
    copy["tags"] = list(work["tags"]) + [tag for tag in tags if tag not in work["tags"]]
    return copy


def main():
    import importlib.util
    spec = importlib.util.spec_from_file_location("build_tags_sql", os.path.join(ROOT, "scripts", "classics", "build-tags-sql.py"))
    builder = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(builder)
    rows, kinds = pack_rows()
    loaded = set(open(LOADED, encoding="utf-8").read().split())
    tags1 = {}
    listed = subprocess.run(["git", "show", f"{TAGS1_COMMIT}:content/classics/tags/classic-tags.jsonl"],
                            cwd=ROOT, check=True, capture_output=True, text=True).stdout
    for line in listed.splitlines():
        if line.strip():
            work = json.loads(line)
            tags1[work["id"]] = work
    # Packs loaded before TAGS1 ran: loaded-packs.txt is in load order, and decowntext came first after it.
    order = open(LOADED, encoding="utf-8").read().split()
    before_tags1 = set(order[:order.index("decowntext")])

    works = read_jsonl(LIST)
    doubtful, chosen = [], {}
    for work in works:
        tags = choose(work["id"], rows.get(work["id"], []), kinds, doubtful)
        if tags:
            chosen[work["id"]] = tags
    # 1. The TAGS2 list: every chosen work, live or waiting.
    updated = [with_new(work, chosen.get(work["id"], [])) for work in works]
    # 2. The live list: what the work carries on the platform now, plus the new tags.
    live = []
    for work in works:
        if work["id"] not in chosen:
            continue
        packs = {pack for pack, row in rows.get(work["id"], []) if row.get("chapters") and not row.get("details_only")}
        if not packs & loaded:
            continue
        present = work
        old = tags1.get(work["id"])
        if old and packs & before_tags1:
            present = dict(work, genres=old["genres"], tags=old["tags"])
        live.append(with_new(present, chosen[work["id"]]))
    # 4. Moods: the same before and after, for every line of both lists.
    rules = builder.read_mood_rules(builder.read_vocabulary(), builder.read_genre_slugs())
    for before, after in zip(works, updated):
        assert builder.moods_for(before, rules) == builder.moods_for(after, rules), before["id"]
    for line in live:
        base = dict(line, tags=[tag for tag in line["tags"] if tag not in NEW])
        assert builder.moods_for(base, rules) == builder.moods_for(line, rules), line["id"]
    write_jsonl(LIST, updated)
    write_jsonl(LIVE_LIST, live)
    with open(DOUBTFUL, "w", encoding="utf-8") as out:
        out.write("id\ttitle\tchoice\treason\tlive\n")
        for work_id, title, choice, reason in sorted(doubtful):
            is_live = any(row.get("chapters") and pack in loaded for pack, row in rows.get(work_id, []))
            out.write(f"{work_id}\t{title}\t{choice}\t{reason}\t{'live' if is_live else 'waiting'}\n")
    count = collections.Counter(tag for tags in chosen.values() for tag in tags)
    print(f"tagged works: {len(chosen)} ({dict(count)}); both kinds: "
          f"{sum(1 for tags in chosen.values() if len(tags) > 1)}; live lines: {len(live)}; "
          f"live per tag: {dict(collections.Counter(t for line in live for t in line['tags'] if t in NEW))}; "
          f"doubtful: {len(doubtful)}; most tags on a line: {max(len(w['tags']) for w in updated + live)}")


if __name__ == "__main__":
    main()
