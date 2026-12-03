"""Add each work's full contents, with the parts we don't have marked, to the packs (1 Dec 2026).

Why: Robert, 1 Dec 2026: collections load with the parts we have, and the reader shows the parts we
don't have greyed out and unselectable in the contents. This script writes the data for that; the
display is an app story for the Builder thread.

What it does, for every work in out/<pack>.jsonl.gz (ar, fa, tr-*), using only pages saved in raw/
(no requests):
  - Reads the work's contents from its saved Wikisource contents pages, in reading order: every part the
    contents link, including red links (parts Wikisource lists but no one has typed in yet), opening
    nested contents pages in place. The site's and editors' pages (introductions by editors, indexes,
    contents pages themselves) are not parts and are not listed.
  - Writes "contents": [{"title": ..., "missing": true|false}, ...] on the pack line. missing is false
    exactly when that part is one of the chapters we have (a chapter title, or a "### " heading inside a
    chapter that joins several small parts).
  - Attar's episodes from the Conference of the Birds are separate works; each gets the poem's full
    contents (منطق‌الطیر) with its own episode marked as present.
  - Works with no saved full contents (a single page, or a selection page that lists only what it
    selects) get no field and are listed under "no_full_contents" in the report.
  - Adds "contents_summary" to each out/_report_<pack>.json.
Chapters are never changed; the script checks that every chapter is byte for byte what it was.

Who calls it: tools/pack_ws.sh and tools/pack_tr.sh, last (or a person: python3 tools/contents_ws.py).
What comes next: the loader carries "contents" into the reader's table of contents.
"""
import glob
import gzip
import json
import re
import sys
import urllib.parse
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_ws  # noqa: E402
import fetch_ws  # noqa: E402
import saadi_ws  # noqa: E402

HERE = Path(__file__).resolve().parents[1]
PART_SUFFIX = re.compile(r" \(\S+ \d+\)$")
# Selection pages made on Wikisource: they list only what they select, not the whole work.
SELECTION_TITLE = re.compile(r"انتخاب|گزیده|\(از |برگزیده")
# Attar's episodes: the bird each one is about, as named in the Mantiq al-Tayr's contents.
ATTAR_EPISODES = {
    "fa-the-falcon-s-excuse-from-the-conference-of-the-birds": "باز",
    "fa-the-duck-s-excuse-from-the-conference-of-the-birds": "بط",
    "fa-the-nightingale-s-excuse-from-the-conference-of-the-birds": "بلبل",
    "fa-the-heron-s-excuse-from-the-conference-of-the-birds": "بوتیمار",
    "fa-the-tale-of-the-simorgh-from-the-conference-of-the-birds": "سیمرغ",
    "fa-the-finch-s-excuse-from-the-conference-of-the-birds": "صعوه",
    "fa-the-peacock-s-excuse-from-the-conference-of-the-birds": "طاوس|طاووس",
    "fa-the-parrot-s-excuse-from-the-conference-of-the-birds": "طوطی",
    "fa-the-owl-s-excuse-from-the-conference-of-the-birds": "کوف",
    "fa-the-homa-s-excuse-from-the-conference-of-the-birds": "همای|هما",
    "fa-the-partridge-s-excuse-from-the-conference-of-the-birds": "کبک",
}
# The word the reader shows for each entry ("Ghazal 12", "Tale 3"), from how the source names the
# parts. Checked in order on the work's id and title; no match leaves part_name off (listed in the report).
PART_NAMES = [
    (r"ghazal|غزل", "Ghazal"),
    (r"qasida|قصاید|قصیده|قصائد", "Qasida"),
    (r"quatrain|ruba-?iy|rub[aá]iy|رباعی|rubaiy|czterowiersz|рубаи|рубайи", "Quatrain"),
    (r"qit-?a|fragments|مقطعات|قطعات", "Qit'a"),
    (r"refrain|ترجیع", "Refrain poem"),
    (r"stanza|ترکیب", "Stanza poem"),
    (r"musammat|مسمط", "Musammat"),
    (r"excuse|simorgh|conference-of-the-birds", "Episode"),
    (r"masnavi|مثنوی|mesnevi|mathnaw", "Section"),
    (r"nights|noches|nuits|ночь|tales|stories|حکایات|golestan|gulistan|bustan|بوستان", "Tale"),
    (r"divan|diwan|dywan|odes|ديوان|دیوان|poems|hafiz|hafez", "Poem"),
    (r"letters|رسائل|epistles", "Letter"),
    (r"maqamat|مقامات", "Maqama"),
]


def part_name_of(work):
    """One English word for what each part is, or None when it is unclear."""
    if work["id"] in PART_NAME_BY_ID:
        return PART_NAME_BY_ID[work["id"]]
    text = (work["id"] + " " + work["title"]).lower()
    for pattern, name in PART_NAMES:
        if re.search(pattern, text):
            return name
    if PART_NAME_SECTION.search(work["id"]):
        return "Section"  # the sections of a long narrative poem (masnavi)
    if work.get("kind") in ("novel", "essay") or work.get("category") == "nonfiction_essays":
        return "Chapter"
    return None


# Checked by hand on 1 and 3 Dec 2026: entries the title match misses. "present": the part's text is in
# the pack under another title or inside another section; "not_a_part": a link that is not part of the work.
CHECKED_BY_HAND = {
    "ar-al-adab-al-kabir-the-great-book-of-conduct": {"present": ["في معاملة الأصدقاء"]},
    "ar-the-unique-necklace": {"present": ["الجزء الثالث، 11"]},
    "ar-the-maqamat-of-al-hamadhani": {"not_a_part": ["نقاش القالب:مقامات الهمذاني"]},
    "fa-divan-of-khwaju-kermani-ghazals": {"present": ["یکدم ز قال بگذر اگر"]},
    "fa-mantiq-al-ushshaq-the-ten-letters": {"present": ["بگویم با تو سر سینه‌ی خویش", "به بوی وصل بودم شادمانه", "نشاید در تو پیوستن به یاری", "برآرم دست تا رویت به غارت"]},
    "fa-the-masnavi-book-three": {"present": ["مثنوی معنوی/پیدا شدن روح القدس بصورت آدمی بر مریم بوقت برهنگی و غسل کردن و پناه گرفتن بحق تعالی"]},
    "fa-the-masnavi-book-five": {"present": ["مثنوی معنوی/حکایت در بیان توبه‌ی نصوح"]},
    "fa-divan-of-salman-savoji-ghazals": {"present": ["حلقه زلف تو، سرمایه هر سودایی است"]},
    "tr-en-rub-iy-t-of-omar-khayy-m-a-paraphrase": {"not_a_part": ["To the Reader"]},
    # All six books are in the pack; their notes were taken out (tools/whinfield_tr.py), so the
    # words of a book page no longer match it letter for letter.
    "tr-en-masnavi-i-ma-navi-abridged": {"present": ["Book I", "Book II", "Book III", "Book IV", "Book V", "Book VI"]},
}
# Part names checked by hand where the title says nothing ("Section" for a long poem's sections).
PART_NAME_BY_ID = {
    "fa-kalila-and-dimna": "Chapter", "ar-kalila-and-dimna": "Chapter", "ar-spirits-rebellious": "Story",
    "ar-the-beauty-s-mirror": "Poem", "fa-memorial-of-the-saints-tazkirat-al-awliya": "Chapter",
    "tr-en-the-luzumiyat-of-abu-l-ala": "Poem", "tr-en-rub-iy-t-of-omar-khayy-m-a-paraphrase": "Quatrain",
    "tr-en-the-secrets-of-the-self": "Part", "tr-en-masnavi-i-ma-navi-abridged": "Book", "tr-fr-le-livre-de-feridoun-et-de-minoutchehr-from-le-livre-des-roi": "Chapter",
    "fa-shaykh-baha-i-mukhammas": "Poem", "fa-shaykh-baha-i-mustazad": "Poem",
}
PART_NAME_SECTION = re.compile(r"haft-awrang|khamsa|nama|namah|nameh|golshan|jamshid|firaqnama|nan-o|shir-o")


KOLLIYAT_PARTS = {"fa-golestan-the-rose-garden": ["گلستان"], "fa-bustan-the-orchard": ["بوستان"],
                  "fa-saadi-ghazals": ["غزلیات"]}


def link_title(host, href):
    """The page a link points to, red links included ("/w/index.php?title=X&action=edit&redlink=1")."""
    if "redlink=1" in href:
        query = urllib.parse.parse_qs(urllib.parse.urlparse(href).query)
        title = (query.get("title") or [""])[0].replace("_", " ")
        return (title, True) if title else (None, False)
    return fetch_ws.link_target(host, href), False


def is_part_page(title, editor_pattern):
    """False for pages that are the site's or editors' (contents, indexes, editors' introductions)."""
    name = title.split("/")[-1].strip()
    return not editor_pattern.match(name)


def contents_of(record, editor_pattern, listed=False):
    """The work's parts in reading order: [(title, exists)], from its saved contents pages."""
    pages = {page["title"]: page for page in record.get("subpages", [])}
    root = record["title"]
    order, seen = [], {root}

    def belongs(title):
        return title in pages or title.startswith(root + "/") or listed

    def walk(html):
        for link in fetch_ws.light_soup(html).select("a[href]"):
            title, red = link_title(record["host"], link["href"])
            if not title or title in seen or fetch_ws.OTHER_NAMESPACES.match(title) or not belongs(title):
                continue
            seen.add(title)
            page = pages.get(title)
            # A nested contents page is opened in place; it is not a part itself.
            if page is not None and fetch_ws.contents_share(page["html"]) > 0.5 and \
                    any(t.startswith(title + "/") or t in pages for t in fetch_ws.content_links(record["host"], title, page["html"])):
                walk(page["html"])
                continue
            if is_part_page(title, editor_pattern):
                order.append((title, page is not None and not red))
    walk(record["html"])
    return order


def present_titles(work):
    """Titles of the parts we have: chapter titles (without "(part N)") and ### headings inside chapters."""
    present = set()
    for chapter in work["chapters"]:
        present.add(PART_SUFFIX.sub("", chapter["title"]).strip())
        for line in chapter["body"].split("\n"):
            if line.startswith("### "):
                present.add(line[4:].strip())
    return present


def part_name(title, listed):
    """A part's title as the chapters carry it (build_ws.page_name)."""
    return build_ws.page_name({"title": title}, listed)


def build_list(work, record, editor_pattern):
    """The contents list for one work, or None when the saved pages don't give the full contents."""
    if not record or record.get("missing") or not record.get("subpages"):
        return None
    listed = bool(record.get("listed"))
    parts = contents_of(record, editor_pattern, listed)
    if not parts:
        return None
    present = present_titles(work)
    pack_text = " ".join(build_ws.words(" ".join(c["body"] for c in work["chapters"])))
    texts = {}
    entries = []
    for title, exists in parts:
        name = part_name(title, listed)
        have = name in present
        if not have and exists:
            # A part we have under another title or inside a joined chapter: its words are in the pack
            # (the check of 1 Dec 2026 found 17 works flagged only by a title spelt differently).
            page = next(p for p in record["subpages"] if p["title"] == title)
            sample = build_ws.text_key(page).split()
            have = len(sample) >= 5 and " ".join(sample[5:35]) in pack_text
        if not have and exists:
            # A redirect twin of a part we have ("باب دوّم" beside "باب دوم") is the same part.
            page = next(p for p in record["subpages"] if p["title"] == title)
            key = build_ws.text_key(page)
            twin = texts.get(key)
            if twin is not None:
                continue
        if exists and have:
            page = next((p for p in record["subpages"] if p["title"] == title), None)
            if page is not None:
                texts[build_ws.text_key(page)] = name
        entries.append({"title": name, "missing": not have})
    return entries


def attar_list(work, mantiq, editor_pattern):
    """An Attar episode inside the Mantiq al-Tayr's full contents.

    The poem's parts are named "مقاله ۳" on Wikisource; the contents link text says what each is
    ("المقاله الثالثه ذکر بلبل"), so the entries carry that text and the bird is found in it.
    """
    bird = ATTAR_EPISODES[work["id"]]
    texts = {}
    for link in fetch_ws.light_soup(mantiq["html"]).select("a[href]"):
        title, _ = link_title(mantiq["host"], link["href"])
        if title and title not in texts:
            texts[title] = " ".join(link.get_text(" ").split())
    entries, found = [], False
    for title, _ in contents_of(mantiq, editor_pattern):
        label = texts.get(title) or part_name(title, False)
        here = not found and bool(re.search(r"(ذکر|حکایت|داستان|عذر)\s+(" + bird + r")(\s|$)", label))
        found = found or here
        entries.append({"title": label, "missing": not here})
    return entries if found else None


def raw_record(pack, work_id):
    path = HERE / "raw" / "ws" / pack / f"{work_id}.json"
    return json.load(open(path)) if path.exists() else None


def editor_pattern_for(pack):
    """Editors' and translators' page names: the same lists the builds leave out."""
    import build_tr  # noqa: E402  (its translators' list)
    if pack.startswith("tr-"):
        return re.compile(build_tr.TRANSLATORS_MATTER.pattern, re.I)
    foroughi = "|".join(re.escape(name) for name in saadi_ws.EDITORS_PAGES)
    return re.compile(r"^(?:" + foroughi + r")$|" + build_ws.EDITOR_PAGE.pattern + "|"
                      + build_ws.convert_ws.EDITOR_PAGES.pattern, re.I)


def main():
    mantiq = raw_record("fa", "fa-the-conference-of-the-birds-mantiq-al-tayr")
    kolliyat = raw_record("fa", "fa-collected-works-of-saadi-kolliyat")
    for pack_path in sorted(glob.glob(str(HERE / "out" / "*.jsonl.gz"))):
        pack = Path(pack_path).name.replace(".jsonl.gz", "")
        editor_pattern = editor_pattern_for(pack)
        works = [json.loads(line) for line in gzip.open(pack_path, "rt", encoding="utf-8")]
        before = [json.dumps(w["chapters"], ensure_ascii=False) for w in works]
        summary = {"works_with_list": 0, "parts_listed": 0, "parts_missing": 0}
        no_full, no_part_name = [], []
        for work in works:
            work.pop("contents", None)
            work.pop("part_name", None)
            if work["id"] in ATTAR_EPISODES and mantiq:
                entries = attar_list(work, mantiq, editor_pattern)
            elif work["id"] in KOLLIYAT_PARTS and kolliyat:
                entries = build_list(work, saadi_ws.section_record(kolliyat, KOLLIYAT_PARTS[work["id"]]), editor_pattern)
            elif SELECTION_TITLE.search(work["title"]):
                entries = None
            else:
                entries = build_list(work, raw_record(pack, work["id"]), editor_pattern)
            checked = CHECKED_BY_HAND.get(work["id"], {})
            if entries and checked:
                present = set(checked.get("present", []))
                entries = [dict(e, missing=False) if e["title"] in present or any(e["title"] == p.split("/")[-1] for p in present) else e
                           for e in entries if e["title"] not in checked.get("not_a_part", [])]
            if not entries:
                no_full.append(work["id"])
                continue
            work["contents"] = entries
            name = part_name_of(work)
            if name:
                work["part_name"] = name
            else:
                no_part_name.append(work["id"])
            summary["works_with_list"] += 1
            summary["parts_listed"] += len(entries)
            summary["parts_missing"] += sum(1 for e in entries if e["missing"])
        # Chapters are never touched: a mismatch stops the run before anything is written.
        after = [json.dumps(w["chapters"], ensure_ascii=False) for w in works]
        if before != after:
            raise SystemExit(f"{pack}: chapters changed, nothing written")
        with gzip.open(pack_path, "wt", encoding="utf-8") as handle:
            handle.writelines(json.dumps(w, ensure_ascii=False) + "\n" for w in works)
        report_path = HERE / "out" / f"_report_{pack}.json"
        report = json.load(open(report_path))
        report["contents_summary"] = summary
        report["no_full_contents"] = no_full
        report["no_part_name"] = no_part_name
        json.dump(report, open(report_path, "w"), ensure_ascii=False, indent=1)
        print(pack, summary, "no full contents:", len(no_full), "no part name:", len(no_part_name))


if __name__ == "__main__":
    main()
