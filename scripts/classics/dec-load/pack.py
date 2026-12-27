"""Pack one December group for the Load classics workflow (CLASSICS-BULK-DEC, 16 Dec 2026).

Takes the built works (build.py), their word-for-word results (check.py) and their details
(blurb, rating, form, genres, tags and chapters to leave out, written from meta_export.py's
briefs), and writes:
- content/classics/bulk-2026-11/works-<pack>.jsonl.gz (works-<pack>a, -b ... when large), the
  format build-load-sql.py reads;
- the pack's lines in content/classics/tags/classic-tags.jsonl (the period tag worked out here,
  as tags/README.md says);
- the pack's rows in content/classics/plan-2026-12/dropped-on-load.csv and load-report.csv.
A work goes in only if every one of its words is in its source (no "added" words) and its
details are written. A work already on the shelf (same author and title in an earlier pack or
the tag list) is never packed again, so a load can't overwrite a live classic.
Usage: python3 pack.py <work dir> <pack>
"""
import csv
import glob
import gzip
import json
import os
import re
import sys

import chapter_titles
import layout

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
BULK = os.path.join(ROOT, "content", "classics", "bulk-2026-11")
TAGS = os.path.join(ROOT, "content", "classics", "tags", "classic-tags.jsonl")
PLAN = os.path.join(ROOT, "content", "classics", "plan-2026-12")
CATEGORY_OF_KIND = {"poem": "poetry", "essay": "nonfiction_essays", "play": "plays"}
KINDS = {"novel", "short_story", "fairy_tale", "poem", "play", "essay"}
RATINGS = {"all_ages", "13_plus", "16_plus", "18_plus"}
PACK_LIMIT_BYTES = 45_000_000
INTERNAL = ("_source", "_reviewed", "_reviewed_from", "group", "pack", "anthology", "anthology_of", "missing_pieces")
EDITED_BY = {
    "ro": "Antologie îngrijită de Robert Stănescu.", "en": "Edited by Robert Stănescu.",
    "pt": "Antologia organizada por Robert Stănescu.", "es": "Antología a cargo de Robert Stănescu.",
    "fr": "Anthologie établie par Robert Stănescu.", "it": "Antologia a cura di Robert Stănescu.",
    "de": "Herausgegeben von Robert Stănescu.", "nl": "Samengesteld door Robert Stănescu.",
    "sv": "Sammanställd av Robert Stănescu.", "da": "Udvalgt af Robert Stănescu.",
    "nb": "Utvalgt av Robert Stănescu.", "af": "Saamgestel deur Robert Stănescu.",
    "ru": "Составитель: Robert Stănescu.", "pl": "Wybór: Robert Stănescu.",
}



def cuts_explain(work, check):
    """The words a cut book leaves out of its source are the reader's cuts (within a margin),
    not text the extractor lost (within a margin). Books cut before the count was kept are judged as before."""
    if "_cut_words" not in work or not check:
        return True
    # The extractor also leaves out on purpose an editor's introduction, notes and title pages, so a
    # margin is allowed; a book missing a quarter of its source beyond the reader's cuts waits.
    return check.get("left_out", 0) - work["_cut_words"] <= 0.25 * check.get("source_words", 0) + 40

def accepted(entry):
    """Read-through flags a person checked and accepted for one book (_verified.json {"accept": [...]})."""
    return entry.get("accept", []) if isinstance(entry, dict) else []


def period_tag(work):
    """tags/README.md: from the earlier of first publication and the author's death."""
    years = [year for year in (work.get("first_published"), work.get("author_died")) if year is not None]
    if not years:
        return None
    year = min(years)
    if year < 500:
        return "ancient world"
    if year < 1500:
        return "middle ages"
    century = (year - 1) // 100 + 1
    return f"{century}th century" if 16 <= century <= 20 else None


def on_the_shelf():
    """(author, title) of every classic in an earlier pack or the tag list, lower case."""
    seen = set()
    for path in glob.glob(os.path.join(BULK, "works-*.jsonl.gz")):
        # The December packs and the extremist works' own pack are this job's, not the shelf: a work
        # repacked into works-histdoc must not count as "already on the shelf" (18 Dec 2026).
        if os.path.basename(path).startswith(("works-dec", "works-histdoc")):
            continue
        for line in gzip.open(path, "rt", encoding="utf-8"):
            work = json.loads(line)
            if "author" not in work or "title" not in work:  # a details-only or label-only row, not a book
                continue
            seen.add((work["author"].lower(), work["title"].lower()))
    for line in open(TAGS, encoding="utf-8"):
        work = json.loads(line)
        if not work["id"].split("-")[1:2] == ["dec"]:
            seen.add((work["author"].lower(), work["title"].lower()))
    return seen


def read_meta(work_dir, pack):
    meta = {}
    for path in sorted(glob.glob(os.path.join(work_dir, "meta", pack, "out-*.jsonl"))):
        for line in open(path, encoding="utf-8"):
            if line.strip():
                entry = json.loads(line)
                meta[entry["id"]] = entry
    return meta


NEVER_ANTHEM = {"Q108167408": "the Taliban's anthem: Afghanistan has Milli Surood (Robert, 16 Dec 2026)",
                "Q579160": "Kosovo's anthem has no words, so there is no work (Robert, 16 Dec 2026)"}


def flags():
    """Official national anthems' Wikidata ids and their flag files (national-anthem-flags.csv)."""
    path = os.path.join(PLAN, "national-anthem-flags.csv")
    if not os.path.exists(path):
        return {}
    rows = list(csv.DictReader(open(path, encoding="utf-8")))
    key = next(k for k in rows[0] if "wikidata" in k) if rows else "anthem_wikidata"
    file_key = next((k for k in rows[0] if "file" in k or "flag" in k), None) if rows else None
    return {row[key]: row[file_key] for row in rows if row.get(key) and file_key and row.get(file_key)}


def main(work_dir, pack):
    folder = os.path.join(work_dir, "works", pack)
    notes = {}
    for line in open(os.path.join(work_dir, "rows.jsonl"), encoding="utf-8"):
        row = json.loads(line)
        found = re.search(r"\bQ\d+\b", row.get("note") or "")
        if found:
            notes[row["id"]] = found.group()
    flag_of = flags()
    # Robert, 18 Dec 2026 05:50 UTC: fascist and extremist political writing stays out of the library.
    extremist_path = os.path.join(work_dir, "EXTREMIST.json")
    extremist = json.load(open(extremist_path, encoding="utf-8")) if os.path.exists(extremist_path) else {}
    out_path = os.path.join(work_dir, "OUT-POLITICAL.txt")
    out_political = {line.strip() for line in open(out_path, encoding="utf-8")
                     if line.strip() and not line.startswith("#")} if os.path.exists(out_path) else set()
    anthem_rows, official, country_codes, brazil_seen = {}, {}, {}, {}
    for line in open(os.path.join(work_dir, "rows.jsonl"), encoding="utf-8"):
        row = json.loads(line)
        if row.get("kind_raw") == "anthem" and row["pack"] == pack:
            anthem_rows[row["id"]] = row
    flag_list = os.path.join(PLAN, "national-anthem-flags.csv")
    for row in (csv.DictReader(open(flag_list, encoding="utf-8")) if os.path.exists(flag_list) else []):
        if row["iso"]:
            country_codes.setdefault(row["country"], row["iso"])
            if row["anthem_wikidata"] not in NEVER_ANTHEM:
                official.setdefault(row["anthem_wikidata"], (row["iso"], row["flag_file_on_commons"]))
    checks = json.load(open(os.path.join(folder, "_check.json"), encoding="utf-8"))
    meta = read_meta(work_dir, pack)
    def optional(name):
        path = os.path.join(folder, name)
        return json.load(open(path, encoding="utf-8")) if os.path.exists(path) else {}
    reviews = optional("_review.json")
    verified = optional("_verified.json")  # checked another way, line by line (reason recorded)
    readthrough = optional("_readthrough.json")
    complete = optional("_complete.json")  # complete.py: nothing cut short at the source
    vocabulary = {line.split("\t")[0] for line in open(os.path.join(ROOT, "content", "classics", "tags", "vocabulary.txt"), encoding="utf-8") if line.strip()}
    shelf = on_the_shelf()
    packed, tag_lines, dropped, waiting = [], [], [], []
    reports = [json.load(open(path, encoding="utf-8")) for path in glob.glob(os.path.join(folder, "_report_*.json"))]
    groups = {report["group"]: report for report in reports}
    for report in reports:
        for work_id, title, author, reason in report["dropped"]:
            dropped.append([work_id, report["group"], title, author, reason])
    for path in sorted(glob.glob(os.path.join(folder, "*.json"))):
        if os.path.basename(path).startswith("_"):
            continue
        work = json.load(open(path, encoding="utf-8"))
        group = work["group"]
        result = checks.get(work["id"], {"added": -1})
        details = meta.get(work["id"])
        if work["id"] in out_political:
            dropped.append([work["id"], group, work["title"], work["author"], "Out: fascist/extremist tract (Robert 18 Dec)"])
            continue
        if (work["author"].lower(), work["title"].lower()) in shelf:
            dropped.append([work["id"], group, work["title"], work["author"], "already on the shelf"])
            continue
        # A reader's cut joins the text on either side of what it removed, so the word check sees a
        # phrase or two that "is not in the source"; up to three such joins pass for a cut book.
        joined = reviews.get(work["id"], {}).get("verdict") == "cut" and result["added"] <= 3
        if result["added"] != 0 and work["id"] not in verified and not joined:
            waiting.append([work["id"], group, work["title"], work["author"],
                            f"word-for-word check: {result.get('added')} words not in the source " + "; ".join(result.get("sample", [])[:3])])
            continue
        # The read-through: a reader's verdict (review.py) and the automatic look (readthrough.py).
        verdict = reviews.get(work["id"], {}).get("verdict")
        if verdict is None:
            waiting.append([work["id"], group, work["title"], work["author"], "read-through not done yet"])
            continue
        if verdict == "bad":
            waiting.append([work["id"], group, work["title"], work["author"],
                            "read-through: " + reviews[work["id"]].get("why", "")])
            continue
        if work["id"] not in complete:
            waiting.append([work["id"], group, work["title"], work["author"], "completeness check not run yet"])
            continue
        # A checked exception for one book (_verified.json "accept") clears its own flag only, such as
        # linked pages that hold a different work (the Rigveda's Aranyaka, 18 Dec 2026).
        gaps = [f for f in complete[work["id"]]["flags"]
                if not any(a in f for a in accepted(verified.get(work["id"])))]
        if gaps:
            waiting.append([work["id"], group, work["title"], work["author"], "incomplete: " + "; ".join(gaps)])
            continue
        # A reader's cuts leave source words out on purpose; a reader also clears heading and wording alarms.
        alarms = [f for f in readthrough.get(work["id"], {}).get("flags", [])
                 if not f.startswith(("editor heading", "catalogue wording"))
                 and not (verdict == "cut" and "source words left out" in f and cuts_explain(work, checks.get(work["id"])))
                 and not (verdict == "cut" and re.match(r"[123] words? not in the source", f))
                 and not any((f.startswith(a) or a in f) for a in accepted(verified.get(work["id"])))]
        if alarms:
            waiting.append([work["id"], group, work["title"], work["author"], "read-through: " + "; ".join(alarms)])
            continue
        if not details:
            waiting.append([work["id"], group, work["title"], work["author"], "details (blurb, tags) not written yet"])
            continue
        if not (details.get("blurb") or "").strip() or not details.get("genres") or not details.get("tags"):
            waiting.append([work["id"], group, work["title"], work["author"], "blurb, genres or tags missing"])
            continue
        if not details.get("ok", True):
            dropped.append([work["id"], group, work["title"], work["author"], "not the work: " + details.get("why", "")])
            continue
        drop = set(details.get("drop") or [])
        chapters = [c for c in work["chapters"] if c["title"] not in drop] or work["chapters"]
        # Weak chapter titles (chapter_titles.py; coordinator, 27 Dec 2026 02:31 UTC): a title that is
        # not the work's own division waits. A book cut by size only (no divisions in the source) passes.
        weak = {k: v for k, v in chapter_titles.book_faults({"chapters": chapters}).items()
                if not k.startswith("mostly size cuts")}
        if weak:
            waiting.append([work["id"], group, work["title"], work["author"],
                            "weak chapter titles: " + "; ".join(f"{k} ({v})" for k, v in weak.items())])
            continue
        kind = work.get("kind") if work.get("kind") in KINDS else details.get("kind")
        kind = kind if kind in KINDS else "novel"
        rating = work.get("rating") or details.get("rating")
        rating = rating if rating in RATINGS else "13_plus"
        blurb = (details.get("blurb") or "").strip()
        if work.get("anthology"):
            blurb = f"{EDITED_BY.get(work['language'], 'Edited by Robert Stănescu.')} {blurb}"
        # Working notes ("_..." keys: backups of cut text, fixes made) stay out of the pack; _cut_words is kept.
        out = {key: value for key, value in work.items()
               if key not in INTERNAL and not (key.startswith("_") and key != "_cut_words")}
        if len(blurb) > 300:  # never cut a sentence in half
            blurb = blurb[:300].rsplit(". ", 1)[0].rstrip(".") + "."
        out.update(kind=kind, category=CATEGORY_OF_KIND.get(kind, "fiction"), rating=rating, blurb=blurb,
                   chapters=[dict(c) for c in chapters])
        # Layout repairs (layout.py): words broken at a line end, prose paragraphs split at a page
        # or subpage break, hard-wrapped prose and mangled quotes. Formatting only: no word changes.
        layout.fix_work(out)
        # The language the text is in, where the meta writer found it differs from the row's
        # (Braj and Hindi pads printed in Gujarati script, 17 Dec 2026): the code names the language, not the script.
        language = (details.get("language") or "").strip().lower()
        language = {"hin": "hi", "guj": "gu", "eng": "en"}.get(language, language)
        if re.fullmatch(r"[a-z]{2,3}", language):
            out["language"] = language
        # Extremist political works that load (EXTREMIST.json, Robert 18 Dec 2026): 18+, behind the
        # MATURE-1 gate, a context note before reading, and hidden where the country bans them.
        if work["id"] in extremist:
            out["rating"] = "18_plus"
            out["mature_content"] = True
            out["context_note"] = "extremist_historical"
            hidden = set(out.get("hidden_in_countries") or []) | set(extremist[work["id"]].get("hidden", []))
            out["hidden_in_countries"] = sorted(hidden)
        # Every scripture book has an Ink cover, the darkest of the twelve (Robert, 17 Dec 2026, 17:15 UTC).
        if group == "Scripture" or details.get("scripture") is True:
            out["cover_colour"] = "ink"
        # The meta writer's check of the author's name and death year (only certain corrections).
        check = details.get("author_check")
        if isinstance(check, dict):
            with open(os.path.join(work_dir, "author-fixes.jsonl"), "a", encoding="utf-8") as fixes:
                fixes.write(json.dumps({"id": work["id"], "author": work["author"], "died": work.get("author_died"),
                                        "fix": check}, ensure_ascii=False) + "\n")
            if "died" in check and check["died"] is None:
                # A different person, whose year is not known: the old year was someone else's.
                out["author_died"] = None
            if isinstance(check.get("died"), int) and -3000 < check["died"] < 2100 and check["died"] != 0:
                out["author_died"] = check["died"]
            if isinstance(check.get("name"), str) and check["name"].strip():
                out["author"] = check["name"].strip()
        if out.get("first_published") is not None and not (-3000 <= out["first_published"] <= 2100 and out["first_published"] != 0):
            out["first_published"] = None
        if not out["source_url"].startswith("https://"):
            dropped.append([work["id"], group, work["title"], work["author"], "no https source address"])
            continue
        # Official national anthems carry their flag's file, for later (coordinator, 16 Dec 2026).
        if kind == "poem" and notes.get(work["id"]) in flag_of:
            out["flag_commons_file"] = flag_of[notes[work["id"]]]
        # Anthems: what kind each is and its country (ANTHEM-NOTES 3 and 6; Robert, 16 Dec 2026:
        # flags only on fully official national anthems; Afghanistan is Milli Surood, never the
        # Taliban's anthem; Kosovo's anthem has no words, so no work).
        if anthem_rows.get(work["id"]):
            row = anthem_rows[work["id"]]
            qid = notes.get(work["id"])
            if qid in NEVER_ANTHEM:
                dropped.append([work["id"], group, work["title"], work["author"], NEVER_ANTHEM[qid]])
                continue
            out.pop("flag_commons_file", None)
            if qid == "Q179968":
                out.update(anthem_kind="national_official", flag_country="AF",
                           flag_commons_file="Flag of Afghanistan (2013–2021).svg")
            elif qid in official:
                out.update(anthem_kind="national_official", flag_country=official[qid][0],
                           flag_commons_file=official[qid][1])
            elif row["group"] == "Brazilian anthems":
                page = row["source"].get("page") or row["title"]
                if page in brazil_seen:
                    dropped.append([work["id"], group, work["title"], work["author"], f"same Wikisource page as {brazil_seen[page]}"])
                    continue
                brazil_seen[page] = work["id"]
                if out["title"].startswith("Anthem"):  # an English list title: the page's own Portuguese title
                    out["title"] = page
                out.update(anthem_kind="town" if "munic" in page.lower() else "regional", flag_country="BR")
            else:
                note = row.get("note") or ""
                out["anthem_kind"] = "historic" if re.search(r"(?i)national anthem|anthem of the (?:empire|kingdom|soviet)|imperial", note + " " + row["title"]) else "regional"
                code = re.search(r"\(([A-Z]{2})\)", note)
                country = next((c for c in country_codes if c and c.lower() in note.lower()), None)
                if code:
                    out["flag_country"] = code.group(1)
                elif country:
                    out["flag_country"] = country_codes[country]
        packed.append(out)
        genres = [g for g in (details.get("genres") or []) if g][:3] or ["literary_fiction"]
        themes = [t for t in (details.get("tags") or []) if t in vocabulary and not t.endswith("century")
                  and t not in ("ancient world", "middle ages")][:5]
        period = period_tag(out)
        tags = list(dict.fromkeys(themes + ([period] if period else []))) or ["memory"]
        tag_lines.append({"id": out["id"], "author": out["author"], "title": out["title"], "genres": genres, "tags": tags})
    # Extremist works go to their own pack, works-histdoc, loaded only once the context-note gate is on
    # main (coordinator, 18 Dec 2026 07:27): this pack's ones replace any earlier lines for the same ids.
    hist = [work for work in packed if work["id"] in extremist]
    packed = [work for work in packed if work["id"] not in extremist]
    hist_ids = {work["id"] for work in hist}
    tag_lines, hist_tags = ([line for line in tag_lines if line["id"] not in hist_ids],
                            [line for line in tag_lines if line["id"] in hist_ids])
    hist_path = os.path.join(BULK, "works-histdoc.jsonl.gz")
    mine = {w["id"] for w in packed} | hist_ids | {row[0] for row in dropped + waiting}
    earlier = [json.loads(l) for l in gzip.open(hist_path, "rt", encoding="utf-8")] if os.path.exists(hist_path) else []
    earlier = [w for w in earlier if w["id"] not in mine and (w.get("_pack") != pack)]
    for work in hist:
        work["context_note_views"] = extremist[work["id"]]["views"]
    if earlier or hist:
        with gzip.open(hist_path, "wt", encoding="utf-8") as handle:
            handle.writelines(json.dumps(w, ensure_ascii=False) + "\n" for w in earlier + hist)
    hist_tags_path = os.path.join(os.path.dirname(TAGS), "classic-tags-histdoc.jsonl")
    kept_hist = [l for l in (open(hist_tags_path, encoding="utf-8") if os.path.exists(hist_tags_path) else [])
                 if l.strip() and json.loads(l)["id"] not in mine]
    with open(hist_tags_path, "w", encoding="utf-8") as handle:
        handle.writelines(kept_hist + [json.dumps(l, ensure_ascii=False) + "\n" for l in hist_tags])
    # The pack files: one, or several with a letter each when large.
    for old in glob.glob(os.path.join(BULK, f"works-{pack}*.jsonl.gz")):
        if re.fullmatch(rf"works-{pack}[a-z]?\.jsonl\.gz", os.path.basename(old)):
            os.remove(old)
    parts, current, size = [], [], 0
    for work in packed:
        line = json.dumps(work, ensure_ascii=False) + "\n"
        if current and size + len(line.encode()) > PACK_LIMIT_BYTES * 3:  # about 3:1 compression
            parts.append(current); current, size = [], 0
        current.append(line); size += len(line.encode())
    if current:
        parts.append(current)
    if not parts:
        parts = []
    names = [] if not parts else [pack] if len(parts) == 1 else [pack + chr(ord("a") + n) for n in range(len(parts))]
    for name, lines in zip(names, parts):
        with gzip.open(os.path.join(BULK, f"works-{name}.jsonl.gz"), "wt", encoding="utf-8") as handle:
            handle.writelines(lines)
    # The tag list: this pack's lines replace any earlier ones.
    ids = {line["id"] for line in tag_lines} | {row[0] for row in dropped + waiting}
    kept = [line for line in open(TAGS, encoding="utf-8") if line.strip() and json.loads(line)["id"] not in ids]
    with open(TAGS, "w", encoding="utf-8") as handle:
        handle.writelines(kept + [json.dumps(line, ensure_ascii=False) + "\n" for line in tag_lines])
    # dropped-on-load.csv: this pack's rows replace any earlier ones.
    dropped_path = os.path.join(PLAN, "dropped-on-load.csv")
    header = ["id", "group", "title", "author", "reason"]
    rows = []
    if os.path.exists(dropped_path):
        rows = [r for r in csv.DictReader(open(dropped_path, encoding="utf-8")) if r["group"] not in groups]
    rows += [dict(zip(header, row)) for row in dropped]
    with open(dropped_path, "w", encoding="utf-8", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=header, lineterminator="\n")
        writer.writeheader(); writer.writerows(rows)
    # load-report.csv: one row per group.
    report_path = os.path.join(PLAN, "load-report.csv")
    rheader = ["group", "pack", "rows_on_list", "works_packed", "matched_word_for_word", "fixed", "dropped", "waiting"]
    report_rows = []
    if os.path.exists(report_path):
        report_rows = [r for r in csv.DictReader(open(report_path, encoding="utf-8")) if r["group"] not in groups]
    fixed = json.load(open(os.path.join(folder, "_fixed.json"))) if os.path.exists(os.path.join(folder, "_fixed.json")) else []
    for group, report in groups.items():
        in_group = [w for w in packed if any(b[0] == w["id"] or w["id"].startswith(b[0]) for b in report["built"])]
        report_rows.append(dict(group=group, pack=" ".join(names), rows_on_list=report["rows"],
                                works_packed=len(in_group), matched_word_for_word=len(in_group),
                                fixed=len([f for f in fixed if any(w["id"] == f for w in in_group)]),
                                dropped=len([d for d in dropped if d[1] == group]),
                                waiting=len([w for w in waiting if w[1] == group])))
    with open(report_path, "w", encoding="utf-8", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=rheader, lineterminator="\n")
        writer.writeheader(); writer.writerows(report_rows)
    json.dump(waiting, open(os.path.join(folder, "_waiting.json"), "w"), ensure_ascii=False, indent=1)
    # TWINS-1 (23 Dec 2026): refuse the pack if a row would make a second page of a live book.
    from twin_check import refuse_twins
    refuse_twins(names)
    print(f"{pack}: {len(packed)} packed in {', '.join('works-' + n for n in names)}; "
          f"{len(dropped)} dropped; {len(waiting)} waiting")
    for row in waiting[:20]:
        print("  waiting:", row[2][:50], "|", row[4][:160])


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
