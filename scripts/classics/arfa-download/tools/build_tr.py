"""Build the translation packs, one per language of translation, with the word-by-word check (Job 3, 1 Dec 2026).

What it does, per work in work/plan_tr.json:
  1. Rows that break the translations rule (tools/plan_tr.py) go to the report's "rule_fails" list.
  2. The raw record (raw/ws/tr-<lang>/<id>.json, tools/fetch_tr.py) goes through the same build as the
     Arabic and Persian works (tools/build_ws.py build_work): reading order from the contents lists or the
     pages' next links, and every page compared word for word with its source.
  3. Only the author's own text stays. The translator's and editors' prefaces, introductions, notes,
     glossaries, indexes and contents pages are left out: whole pages by name before conversion, and
     chapters by title after the check. Each removal is listed. A "Preface" or "Introduction" with no
     translator named in it is left out too and flagged, because it may be the author's own (Saadi's
     preface to the Gulistan): the read-through can put it back.
  4. An editor named in the page header must have died in 1955 or earlier; the list names no editors and
     their dates are not checked here, so such a work is held and listed.
Who calls it: a person, after tools/fetch_tr.py and tools/repair_ws.py:
    python3 tools/build_tr.py
Output: work/built_tr/tr-<lang>.jsonl.gz, work/built_tr/_report_tr-<lang>.json, work/rows_tr.json and
work/worldwide_tr/ (research list copies with accepted pages filled in, for add_country_blocks.py).
What comes next: tools/pack_tr.sh (clean_packs.py, add_country_blocks.py, report_tr.py).
"""
import csv
import gzip
import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_ws  # noqa: E402  (sets the converter up and holds build_work)
from bs4 import BeautifulSoup  # noqa: E402

HERE = Path(__file__).resolve().parents[1]
build_ws.PART_WORD.update(en="part", de="Teil", fr="partie", pl="część", ru="часть", it="parte", es="parte",
                          sv="del", ro="partea")
KIND = build_ws.KIND
CATEGORY_OF_KIND = build_ws.CATEGORY_OF_KIND

# Pages and chapters that are the translator's or an editor's, by title (coordinator for Robert, 1 Dec 2026).
TRANSLATORS_MATTER = re.compile(
    # Words that are the whole title ("Introduction", "Préface."): a title that goes on
    # ("Introduction. Story of King Shahriyar") is the book's own text and stays.
    r"^(?:(translator'?s?|editor'?s?|introduction|introductory note|preface|prefatory note|foreword|advertisement|"
    r"notes?|glossary|index|contents|table of contents|appendix(?: [ivx]+)?|bibliography|errata|addenda|"
    r"vorrede|vorwort|einleitung|anmerkungen|inhalt|register|nachwort|erläuterungen|"
    r"préface|avant-propos|avertissement\d*|table des matières|table|appendice|"
    r"przedmowa|wstęp|przypisy|spis treści|od tłumacza|objaśnienia|"
    r"предисловие|введение|примечания|содержание|от переводчика|"
    r"prefazione|introduzione|note|indice(?: [ivx]+)?|prólogo|introducción|notas|índice|"
    r"förord|inledning|noter|innehåll|prefață|introducere|cuprins)[ .:]*$"
    # Titles that name the translator or editor ("Translator's Foreword", "Préface des traducteurs",
    # "Note de l'Éditeur", "Prólogo de E. Gómez Carrillo", "Appendice all'introduzione").
    r"|^.{0,25}(translator|editor|übersetz|herausgeb|traduct|éditeur|tłumacz|переводч|редакт|prólogo de|"
    r"appendice all|avertissement d|index to|table of contents of|notes to|index:))", re.I)
# Words that say a preface is the translator's or an editor's (not the author's own).
NAMES_TRANSLATOR = re.compile(r"translat|editor|übersetz|herausgeb|tradu|tłumacz|переводч|редакт|tradutt|"
                              r"övers|traducător", re.I)
EDITOR_IN_HEADER = re.compile(r"(edited by|herausgegeben von|hrsg\. von|éditée? par|wydał|pod redakcją|"
                              r"под редакцией|a cura di|edición de|utgiven av|ediție îngrijită de)\s*([^\n.;]{2,80})", re.I)


def year(text):
    found = re.search(r"\d{3,4}", text or "")
    return int(found.group()) if found else None


def drop_translators_chapters(chapters):
    """Leave out chapters titled as the translator's or an editor's matter; returns (kept, removed)."""
    kept, removed = [], []
    for title, body in chapters:
        plain = re.sub(r"[*_#\\\[\]]", "", title).strip()
        if TRANSLATORS_MATTER.match(plain):
            flag = "" if NAMES_TRANSLATOR.search(plain) or not re.match(r"(?i)(preface|introduction|vorrede|"
                                                                        r"préface|przedmowa|предисловие)", plain) \
                else " (check: may be the author's own preface)"
            removed.append([title, "translator's or editor's matter" + flag])
        else:
            kept.append((title, body))
    return kept, removed


def header_editor(record):
    """An editor named in the page's header box, or None."""
    header = BeautifulSoup(record["html"], "lxml").select_one(".wst-header, #headertemplate, .ws-header")
    if header is None:
        return None
    found = EDITOR_IN_HEADER.search(header.get_text(" ", strip=True))
    return found.group(2).strip() if found else None


def build_one(work, record, language, report):
    """Build one translation; returns the pack line or None (the reason goes to the report)."""
    editor = header_editor(record)
    if editor:
        report["short"].append([work["id"], f"an editor is named in the page header ({editor}); "
                                            "their dates are not checked", record["title"]])
        return None
    # Step 1: a "whole text" page beside the chapter pages repeats them ("Texte entier", "całość").
    if record.get("subpages"):
        whole = [p for p in record["subpages"] if build_ws.build_eu.DROP_SUBPAGES.match(p["title"].split("/")[-1].strip())]
        if whole and len(whole) < len(record["subpages"]):
            record = dict(record, subpages=[p for p in record["subpages"] if p not in whole])
            report.setdefault("whole_text_pages_left_out", []).extend([[work["id"], p["title"]] for p in whole])
    # Step 1b: the translator's pages, by name, join the editor pages build_work leaves out.
    result = build_ws.build_work(work, record, language)
    removed = dict(result["removed"])
    if result["dropped_pages"]:
        removed["pages_left_out_or_moved"] = result["dropped_pages"]
    if result.get("contents_page_text"):
        removed["contents_page_text"] = result["contents_page_text"]
    report["removed"][work["id"]] = removed
    if result.get("differences"):
        report["match"][work["id"]] = {"match": "no", "first_difference": result["differences"][0]}
    row = work["row"]
    length = sum(len(b) for _, b in result["chapters"])
    if not result["problems"] and length < build_ws.build_eu.MINIMUM_LENGTH.get(row["kind"], 0):
        result["problems"].append(f"only {length} characters came out, too short for a {row['kind']}")
    # Size check (coordinator, 1 Dec 2026): the research notes often give the length ("about 3,400
    # words"); a work under a third of the largest length they name came down incomplete.
    expected = [int(n.replace(",", "")) for n in re.findall(r"(\d[\d,]{2,})\s*words", row.get("notes", ""))]
    out_words = sum(len(body.split()) for _, body in result["chapters"])
    if not result["problems"] and expected and out_words < max(expected) / 3:
        result["problems"].append(f"only {out_words} words came out; the research notes expect about {max(expected)}")
    if result["problems"]:
        report["short"].append([work["id"], "; ".join(result["problems"][:4]), record["title"]])
        return None
    # Step 2: chapters titled as the translator's matter, after the word check.
    chapters, dropped = drop_translators_chapters(result["chapters"])
    if dropped:
        removed["chapters_left_out"] = dropped
    if not chapters:
        report["short"].append([work["id"], "only the translator's matter came out", record["title"]])
        return None
    finished = build_ws.finish_chapters(chapters)
    if not build_ws.grouping_kept_words(chapters, finished):
        report["short"].append([work["id"], "joining small chapters changed the text", record["title"]])
        return None
    report["match"][work["id"]] = {"match": "yes"}
    kind = KIND.get(row["kind"], "novel")
    translated = year(row["translation_published_year"])
    return {"id": work["id"], "title": row["translated_title"].strip()[:120], "author": row["author"].strip(),
            "author_died": year(row["author_death_year"]), "language": language, "kind": kind,
            "category": CATEGORY_OF_KIND.get(kind, "fiction"), "rating": None, "first_published": translated,
            "blurb": "", "translator": row["translator"].strip(),
            "source_title": f"Wikisource, CC BY-SA 4.0; formatting adapted; translated by {row['translator'].strip()}"
                            + (f" ({translated})" if translated else ""),
            "source_url": f"https://{work['host']}/w/index.php?oldid={record['revid']}", "chapters": finished,
            "words": result["out_words"]}


def main():
    # The translator's pages by name join build_work's editor pages (EDITOR_PAGE matches the page name).
    build_ws.EDITOR_PAGE = re.compile(TRANSLATORS_MATTER.pattern + "|" + build_ws.EDITOR_PAGE.pattern, re.I)
    # The converter's own list matches any title that starts with "Introduction" and would drop the
    # Nights' frame story ("Introduction. Story of King Shahriyar"); TRANSLATORS_MATTER replaces it here.
    build_ws.convert_ws.EDITOR_PAGES = re.compile(r"(?!)")
    build_ws.VOLUME_PAGE = re.compile(r"^(volume|vol\.|tome|tomo|band|tom|volumen)\s*[\divxlc]+$", re.I)
    plan = json.load(open(HERE / "work" / "plan_tr.json"))
    out_dir = HERE / "work" / "built_tr"
    out_dir.mkdir(parents=True, exist_ok=True)
    languages = sorted({work["language"] for work in plan})
    rows = {}
    for language in languages:
        report = {"built": [], "short": [], "missing": [], "rule_fails": [], "removed": {}, "match": {}}
        rows[f"tr-{language}"] = []
        with gzip.open(out_dir / f"tr-{language}.jsonl.gz", "wt", encoding="utf-8") as pack:
            for work in [w for w in plan if w["language"] == language]:
                row = dict(work["row"])
                if work.get("found"):
                    row["wikisource_url"] = f"https://{work['host']}/wiki/{work['title']}"
                rows[f"tr-{language}"].append([work["id"], work["host"], work.get("title"), work["author"], row])
                if work["rule_fails"]:
                    report["rule_fails"].append([work["id"], "; ".join(work["rule_fails"]), row["translated_title"]])
                    continue
                if not work.get("title"):
                    report["missing"].append([work["id"], "no source: no sure match on Wikisource by title search",
                                              row["translated_title"]])
                    continue
                raw = HERE / "raw" / "ws" / f"tr-{language}" / (work["id"] + ".json")
                if not raw.exists():
                    report["missing"].append([work["id"], "not downloaded", work["title"]]); continue
                record = json.load(open(raw))
                if record.get("missing"):
                    report["missing"].append([work["id"], record.get("reason", "page not found"), work["title"]]); continue
                line = build_one(dict(work, row=dict(row, title_original=row["translated_title"])), record, language, report)
                if line is None:
                    continue
                words = line.pop("words")
                pack.write(json.dumps(line, ensure_ascii=False) + "\n")
                report["built"].append([work["id"], len(line["chapters"]), sum(len(c["body"]) for c in line["chapters"]),
                                        words, work["origin"]])
        json.dump(report, open(out_dir / f"_report_tr-{language}.json", "w"), ensure_ascii=False, indent=1)
        print(language, {key: len(value) for key, value in report.items()}, flush=True)
    json.dump(rows, open(HERE / "work" / "rows_tr.json", "w"), ensure_ascii=False)
    write_worldwide(plan)


def write_worldwide(plan):
    """A copy of the translations research list with each accepted page's address filled in."""
    accepted = {(w["row"]["target_language_code"], w["row"]["translated_title"], w["row"]["translator"]):
                f"https://{w['host']}/wiki/{w['title']}" for w in plan if w.get("found")}
    folder = HERE / "work" / "worldwide_tr"
    folder.mkdir(parents=True, exist_ok=True)
    with open(HERE / "lists" / "translations__ar-fa.csv", encoding="utf-8") as handle:
        reader = csv.DictReader(handle)
        fields, list_rows = reader.fieldnames, list(reader)
    for row in list_rows:
        key = (row["target_language_code"], row["translated_title"], row["translator"])
        if not row["wikisource_url"] and key in accepted:
            row["wikisource_url"] = accepted[key]
    with open(folder / "translations__ar-fa.csv", "w", encoding="utf-8", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=fields)
        writer.writeheader()
        writer.writerows(list_rows)


if __name__ == "__main__":
    main()
