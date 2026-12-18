"""The Pali Canon from SuttaCentral's bilara-data (CC0): the Pali root text (Mahāsaṅgīti edition) and
the English translations by Bhikkhu Sujato, Bhikkhu Brahmali and Kelly (Robert, 18 Dec 2026: the whole
canon, since it is fully in English). One book per collection, one chapter per text file in
SuttaCentral's own order, with the paragraphs, headings and verse lines of its layout files. Every segment is the e-text word for
word; check() rebuilds each book's words from the segments and compares.

Usage: pali.py <bilara-data folder> <out works .jsonl.gz> <out tags .jsonl>
"""
import collections
import glob
import gzip
import json
import os
import re
import sys

PALI = [  # (folder or file prefix under root/pli/ms, id slug, Pali title, English title, blurb)
    ("sutta/dn", "digha-nikaya", "Dīgha Nikāya", "Long Discourses",
     "The long discourses of the Buddha: thirty-four suttas, among them the account of his last days and the great discourse on mindfulness."),
    ("sutta/mn", "majjhima-nikaya", "Majjhima Nikāya", "Middle Discourses",
     "One hundred and fifty-two middle-length discourses of the Buddha and his disciples, the heart of the early teaching."),
    ("sutta/sn", "samyutta-nikaya", "Saṁyutta Nikāya", "Linked Discourses",
     "Thousands of short discourses grouped by subject, from the four noble truths to dependent origination."),
    ("sutta/an", "anguttara-nikaya", "Aṅguttara Nikāya", "Numbered Discourses",
     "Discourses arranged by number, from ones to elevens: practical teaching for monks, nuns and lay followers."),
    ("sutta/kn/kp", "khuddakapatha", "Khuddakapāṭha", "The Short Passages",
     "Nine short texts recited in daily practice, among them the Discourse on Love."),
    ("sutta/kn/dhp", "dhammapada", "Dhammapada", "The Dhammapada",
     "Four hundred and twenty-three verses on the path, the best known book of the Pali Canon."),
    ("sutta/kn/ud", "udana", "Udāna", "Heartfelt Sayings",
     "Eighty short stories, each ending in an inspired saying of the Buddha."),
    ("sutta/kn/iti", "itivuttaka", "Itivuttaka", "So It Was Said",
     "One hundred and twelve teachings in prose and verse, remembered by a laywoman of Kosambi."),
    ("sutta/kn/snp", "sutta-nipata", "Suttanipāta", "The Anthology of Discourses",
     "Some of the oldest poems of the canon, among them the Rhinoceros Horn and the Discourse on Love."),
    ("sutta/kn/vv", "vimanavatthu", "Vimānavatthu", None,
     "Stories of the heavenly mansions won by good deeds, told in verse."),
    ("sutta/kn/pv", "petavatthu", "Petavatthu", None,
     "Stories of ghosts suffering for their deeds, told in verse."),
    ("sutta/kn/thag", "theragatha", "Theragāthā", "Verses of the Senior Monks",
     "Poems of awakening by the Buddha's early monks."),
    ("sutta/kn/thig", "therigatha", "Therīgāthā", "Verses of the Senior Nuns",
     "Poems of awakening by the Buddha's early nuns, among the oldest poetry by women."),
    ("sutta/kn/tha-ap", "thera-apadana", "Thera-apadāna", None, "Legends in verse of the senior monks' past lives."),
    ("sutta/kn/thi-ap", "theri-apadana", "Therī-apadāna", None, "Legends in verse of the senior nuns' past lives."),
    ("sutta/kn/bv", "buddhavamsa", "Buddhavaṁsa", None, "The lineage of the Buddhas before Gotama, told in verse."),
    ("sutta/kn/cp", "cariyapitaka", "Cariyāpiṭaka", "The Basket of Conduct",
     "Thirty-five past lives of the Buddha, showing the perfections he practised."),
    ("sutta/kn/ja", "jataka", "Jātaka", "Jātaka Verses",
     "The verses of the five hundred and forty-seven stories of the Buddha's past lives."),
    ("sutta/kn/mnd", "mahaniddesa", "Mahāniddesa", None, "An early commentary on the fourth chapter of the Suttanipāta."),
    ("sutta/kn/cnd", "culaniddesa", "Cūḷaniddesa", None, "An early commentary on the fifth chapter of the Suttanipāta and the Rhinoceros Horn."),
    ("sutta/kn/ps", "patisambhidamagga", "Paṭisambhidāmagga", None, "A systematic treatise on the path of analysis."),
    ("sutta/kn/mil", "milindapanha", "Milindapañha", "The Questions of King Milinda",
     "The Greek king Menander questions the monk Nāgasena on the teaching."),
    ("sutta/kn/ne", "nettippakarana", "Nettippakaraṇa", None, "A guide to interpreting the discourses."),
    ("sutta/kn/pe", "petakopadesa", "Peṭakopadesa", None, "An early handbook of exegesis."),
    ("vinaya/pli-tv-bu-pm", "bhikkhu-patimokkha", "Bhikkhupātimokkha", "The Monks' Code",
     "The two hundred and twenty-seven rules recited by monks every fortnight."),
    ("vinaya/pli-tv-bi-pm", "bhikkhuni-patimokkha", "Bhikkhunīpātimokkha", "The Nuns' Code",
     "The rules recited by nuns every fortnight."),
    ("vinaya/pli-tv-bu-vb", "bhikkhu-vibhanga", "Bhikkhuvibhaṅga", "The Monks' Rules and Their Analysis",
     "Each monastic rule for monks, the story of how it was laid down and its analysis."),
    ("vinaya/pli-tv-bi-vb", "bhikkhuni-vibhanga", "Bhikkhunīvibhaṅga", "The Nuns' Rules and Their Analysis",
     "Each monastic rule for nuns, the story of how it was laid down and its analysis."),
    ("vinaya/pli-tv-kd", "khandhaka", "Khandhaka", "The Chapters on Legal Topics",
     "The procedures of the monastic community, opening with the story of the Buddha's awakening."),
    ("vinaya/pli-tv-pvr", "parivara", "Parivāra", "The Compendium",
     "A summary and analysis of the whole monastic law."),
    ("abhidhamma/ds", "dhammasangani", "Dhammasaṅgaṇī", None, "The first book of the Abhidhamma: a classification of phenomena."),
    ("abhidhamma/vb", "vibhanga", "Vibhaṅga", None, "The second book of the Abhidhamma: analyses of the aggregates, elements and more."),
    ("abhidhamma/dt", "dhatukatha", "Dhātukathā", None, "The third book of the Abhidhamma: discussion of the elements."),
    ("abhidhamma/pp", "puggalapannatti", "Puggalapaññatti", None, "The fourth book of the Abhidhamma: types of persons."),
    ("abhidhamma/kv", "kathavatthu", "Kathāvatthu", None, "The fifth book of the Abhidhamma: points of controversy among early schools."),
    ("abhidhamma/ya", "yamaka", "Yamaka", None, "The sixth book of the Abhidhamma: the pairs."),
    ("abhidhamma/patthana", "patthana", "Paṭṭhāna", None, "The seventh book of the Abhidhamma: conditional relations."),
]
TRANSLATORS = {"sujato": "Bhikkhu Sujato", "brahmali": "Bhikkhu Brahmali", "kelly": "John Kelly"}
SOURCE = "https://github.com/suttacentral/bilara-data/tree/published/"


def natural(path):
    """SuttaCentral's order: dn2 before dn10, an1.1-10 before an1.11-20."""
    name = os.path.basename(path).split("_")[0]
    return [int(t) if t.isdigit() else t for t in re.split(r"(\d+)", name)]


def files(base, prefix):
    found = glob.glob(os.path.join(base, prefix + "*.json")) + glob.glob(os.path.join(base, prefix, "**", "*.json"), recursive=True)
    return sorted(set(found), key=lambda p: (os.path.dirname(p) != os.path.join(base, prefix) and False, natural(p)))


def text_id(path):
    return os.path.basename(path).split("_")[0]


BLOCK = re.compile(r"</?(?:p|h\d|li|ul|ol|dl|dt|dd|blockquote|article|section|header|footer|div|table|tr|td|hr)\b", re.I)


def layout_files(base):
    """text id -> SuttaCentral's layout file (html/pli/ms), which marks each verse line, paragraph and heading."""
    return {text_id(p): p for p in glob.glob(os.path.join(base, "html", "pli", "ms", "**", "*.json"), recursive=True)}


def chapter(segments, layout):
    """(title, body, title lines) from one file's segments. The opening 0.x segments are the title
    lines. After them the layout decides: a block tag starts a new paragraph, a verse-line or <br>
    starts a new line inside it, a heading tag makes a heading, and anything else runs on."""
    title_lines, paras, current, gap, heading, section = [], [], "", "para", False, None
    for seg in list(layout) + [s for s in segments if s not in layout]:
        text = (segments.get(seg) or "").strip()
        before, _, after = layout.get(seg, "{}").partition("{}")
        ref = seg.split(":", 1)[1] if ":" in seg else seg
        if not layout:  # the two codes of rules have no layout file: go by the segment numbers
            parts = ref.split(".")
            if parts[-1] == "0" or parts[0] == "0":
                before, after = "<h2>", "</h2>"
            elif parts[:-1] != section:
                before = "<p>"
            section = parts[:-1]
        if BLOCK.search(before):
            gap = "para"
        elif gap != "para" and re.search(r"verse-line|<br", before):
            gap = "line"
        if re.search(r"<h\d", before):
            heading = True
        if text and ref.split(".")[0] == "0" and not paras and not current:
            title_lines.append(text)  # the file's opening title lines name the chapter
        elif text:
            text = text.replace("*", "\\*")
            if gap == "para" or not current:
                if current:
                    paras.append(current)
                current = f"**{text}**" if heading else text
            else:
                current += ("  \n" if gap == "line" else " ") + text
            gap = "run"
        if re.search(r"</h\d", after):
            heading = False
        if BLOCK.search(after):
            gap = "para"
        elif gap != "para" and "<br" in after:
            gap = "line"
    if current:
        paras.append(current)
    return (title_lines[-1] if title_lines else ""), "\n\n".join(paras), len(title_lines)


def split_long(title, body, limit=95000):
    """A chapter over the loader's limit, cut between paragraphs into "(part n)" chapters."""
    if len(body) <= limit:
        return [{"title": title, "body": body}]
    parts = [""]
    for para in body.split("\n\n"):
        if parts[-1] and len(parts[-1]) + 2 + len(para) > limit:
            parts.append("")
        parts[-1] += ("\n\n" if parts[-1] else "") + para
    return [{"title": f"{title} (part {n})", "body": part} for n, part in enumerate(parts, 1)]


def words(text):
    return re.findall(r"\w+", text.lower())


def book(paths, read, layouts):
    chapters, source_words = [], []
    for path in paths:
        segments = read(path)
        if not segments:
            continue
        title, body, skipped = chapter(segments, read(layouts[text_id(path)]) if text_id(path) in layouts else {})
        if not body:
            continue
        chapters += split_long(title or text_id(path), body)
        kept = [v for v in segments.values() if v.strip()][skipped:]
        source_words += words(" ".join(kept))
    return chapters, source_words


def main(base, out_path, tags_path):
    load = lambda p: json.load(open(p, encoding="utf-8"))
    root = os.path.join(base, "root", "pli", "ms")
    layouts = layout_files(base)
    works, tags, report = [], [], []
    for prefix, slug, pali_title, english_title, blurb in PALI:
        root_files = files(root, prefix)
        chapters, src = book(root_files, load, layouts)
        got = words(" ".join(c["body"] for c in chapters))
        assert got == src, f"{slug}: Pali words differ from the e-text"
        works.append({"id": f"pi-dec-{slug}", "title": pali_title, "author": "Buddhist scripture (Pali Canon)",
                      "author_died": 100, "language": "pi", "kind": "essay", "first_published": None,
                      "source_title": "SuttaCentral, Mahāsaṅgīti Pali edition (CC0)", "source_url": SOURCE + "root/pli/ms/" + prefix,
                      "category": "nonfiction_essays", "rating": "13_plus", "blurb": blurb, "cover_colour": "ink",
                      "chapters": chapters})
        report.append((f"pi-dec-{slug}", len(chapters), len(src), "Pali"))
        if not english_title:
            continue
        for who, name in TRANSLATORS.items():
            base_t = os.path.join(base, "translation", "en", who)
            by_id = {text_id(p): p for p in glob.glob(os.path.join(base_t, "**", "*.json"), recursive=True)}
            matched = [by_id[text_id(p)] for p in root_files if text_id(p) in by_id]
            if not matched:
                continue
            chapters, src = book(matched, load, layouts)
            got = words(" ".join(c["body"] for c in chapters))
            assert got == src, f"{slug}/{who}: English words differ from the e-text"
            whole = len(matched) == len(root_files)
            title = f"{english_title} ({pali_title})" + ("" if whole else " (Parts)")
            works.append({"id": f"en-dec-{slug}-{who}", "title": title, "author": "Buddhist scripture (Pali Canon)",
                          "author_died": 100, "language": "en", "kind": "essay", "first_published": None,
                          "source_title": f"SuttaCentral, translated by {name} (CC0)",
                          "source_url": SOURCE + os.path.relpath(os.path.dirname(matched[0]), base).split("/" + prefix.split("/")[-1])[0] + "/" + prefix,
                          "category": "nonfiction_essays", "rating": "13_plus",
                          "blurb": blurb + ("" if whole else f" This edition holds the {len(matched)} of {len(root_files)} texts translated so far."),
                          "cover_colour": "ink", "original_language": "pi", "translator_name": name,
                          "translator_died_year": None, "translation_rights": "public_domain",  # CC0 dedication
                          "chapters": chapters})
            report.append((f"en-dec-{slug}-{who}", len(chapters), len(src), f"English, {len(matched)} of {len(root_files)} texts"))
    for w in works:
        tags.append({"id": w["id"], "author": w["author"], "title": w["title"], "genres": ["religion_and_spirituality"],
                     "tags": ["faith", "morality", "ancient world"]})
    with gzip.open(out_path, "wt", encoding="utf-8") as handle:
        handle.writelines(json.dumps(w, ensure_ascii=False) + "\n" for w in works)
    with open(tags_path, "w", encoding="utf-8") as handle:
        handle.writelines(json.dumps(t, ensure_ascii=False) + "\n" for t in tags)
    for line in report:
        print(*line, sep="\t")
    print(f"{len(works)} books, every one word for word with the e-text")


if __name__ == "__main__":
    main(*sys.argv[1:4])
