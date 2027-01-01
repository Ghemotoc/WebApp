"""decbatchbooks, the Wikisource part: Durkheim's Les Formes élémentaires de la vie religieuse (fr.wikisource, the
1912 Alcan edition, proofread 100%) and the Manifest der Kommunistischen Partei of February 1848 (de.wikisource,
the London first printing). Both free in every country. Fetched with wsapi_eu (ninageorge/ws_fetch.py), converted
with build_eu.chapters_of. Every footnote in Durkheim's book is his own (a first edition, no editor), so all of them
stay, in the decnotes layout ("[1]" in the text, the note after its paragraph). Titles are the contents page's words.
A chapter's first heading line goes when it repeats the chapter's title. The Manifest's title page and imprint go.
argv: <ws dir> out.jsonl.gz"""
import gzip, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); sys.path.insert(0, os.path.join(HERE, "..", "eu-download", "tools"))
import copy  # noqa: E402
import build_eu, convert_ws  # noqa: E402
from bs4 import NavigableString  # noqa: E402


def notes_as_shown(soup):
    """convert_ws.keep_author_footnotes, with every note kept and written from its own HTML: the note's italics stay,
    and no space comes in where a tag ends ("*Siouan Cults*, p. 394", not "Siouan Cults , p. 394"), because the
    note's nodes go into the paragraph as they are and the converter walks them as any paragraph of the text."""
    notes = {li["id"]: (li.select_one(".reference-text") or li) for li in soup.select("ol.references > li[id]")}
    number = 0
    for sup in soup.select("sup.reference"):
        link = sup.find("a", href=True)
        note = notes.get(link["href"].split("#", 1)[-1] if link else "")
        if note is None: continue
        number += 1
        block = sup.find_parent(["p", "dd", "li"]) or sup.find_parent(class_="poem") or sup.parent
        sup.replace_with(NavigableString(f"[\u2060{number}]"))
        paragraph = soup.new_tag("p"); paragraph.append(NavigableString(f"[\u2060{number}] "))
        for child in list(note.children): paragraph.append(copy.copy(child))
        anchor = block
        while anchor.next_sibling is not None and getattr(anchor.next_sibling, "get", lambda *_: None)("data-author-note"):
            anchor = anchor.next_sibling
        paragraph["data-author-note"] = "1"
        anchor.insert_after(paragraph)
from build import ws_credit  # noqa: E402

tok = lambda s: re.findall(r"\w+", re.sub(r"[#*_\\\u2060]", " ", s).lower())
FORMES = ["Objet de la recherche : sociologie religieuse et théorie de la connaissance",
          "Livre premier : Questions préliminaires. Chapitre premier : Définition du phénomène religieux et de la religion",
          "Chapitre II : Les principales conceptions de la religion élémentaire, I",
          "Chapitre III : Les principales conceptions de la religion élémentaire, II",
          "Chapitre IV : Le totémisme comme religion élémentaire",
          "Livre II : Les croyances élémentaires. Chapitre premier : Les croyances proprement totémiques, I",
          "Chapitre II : Les croyances proprement totémiques, II", "Chapitre III : Les croyances proprement totémiques, III",
          "Chapitre IV : Les croyances proprement totémiques, IV", "Chapitre V : Origines de ces croyances, I",
          "Chapitre VI : Origines de ces croyances, II", "Chapitre VII : Origines de ces croyances, III",
          "Chapitre VIII : La notion d'âme", "Chapitre IX : La notion d'esprits et de dieux",
          "Livre III : Les principales attitudes rituelles. Chapitre premier : Le culte négatif et ses fonctions. Les rites ascétiques",
          "Chapitre II : Le culte positif, I", "Chapitre III : Le culte positif, II", "Chapitre IV : Le culte positif, III",
          "Chapitre V : Les rites piaculaires et l'ambiguïté de la notion du sacré", "Conclusion"]
ORDER = ["Objet de la recherche"] + [f"Livre I/Chapitre {n}" for n in range(1, 5)] + [f"Livre II/Chapitre {n}" for n in range(1, 10)] + \
        [f"Livre III/Chapitre {n}" for n in range(1, 6)] + ["Conclusion"]


def formes(ws):
    r = json.load(open(os.path.join(ws, "fr-formes-elementaires.json"), encoding="utf-8"))
    name = {s["title"].split("/", 1)[1]: s for s in r["subpages"]}
    r = dict(r, subpages=[name[k] for k in ORDER], work_id="ng-formes")
    build_eu.PAGE_DECISIONS["ng-formes"] = {"keep": {k.split("/")[-1] for k in ORDER}, "skip": set(), "main": []}
    convert_ws.keep_author_footnotes = notes_as_shown  # every note is the author's, written as the page shows it
    ch, _ = build_eu.chapters_of(r, "Les Formes élémentaires de la vie religieuse", "fr")
    bases = []
    for t0, _ in ch:
        b = re.sub(r" \(partie \d+\)$", "", t0)
        if not bases or bases[-1] != b: bases.append(b)
    assert len(bases) == 20, bases
    out = []
    for t0, body in ch:
        m = re.search(r" \(partie \d+\)$", t0)
        title = FORMES[bases.index(re.sub(r" \(partie \d+\)$", "", t0))] + (m.group(0) if m else "")
        body = body.replace("\u2060", "").strip()
        first, _, rest = body.partition("\n\n")
        if first.startswith("### Chapitre Premier "):
            if re.search(r"\[\d+\]$", first):  # a heading with a note mark stays, its mark written as the text's marks are
                body = re.sub(r" ?\[(\d+)\]$", r"\\[\1\\]", first) + "\n\n" + rest
            else: body = rest
        paras = body.split("\n\n")
        if paras[-1].strip() == "* * *": body = "\n\n".join(paras[:-1]).rstrip()  # the page's closing line
        out.append({"title": title, "body": body})
    notes = sum(len(re.findall(r"(?m)^\\?\[\d+\\?\] ", c["body"])) for c in out)
    return dict(id="fr-dec-les-formes-elementaires-de-la-vie-religieuse", title="Les Formes élémentaires de la vie religieuse",
                author="Émile Durkheim", author_died=1917, language="fr", kind="essay", first_published=1912,
                category="nonfiction_essays", rating="13_plus",
                blurb="L'étude de 1912 où Durkheim lit le totémisme australien pour trouver ce que toute religion a de commun : "
                      "le sacré, les rites, et la société qui se pense elle-même à travers eux.",
                source_title=ws_credit("fr", r)[0], source_url=ws_credit("fr", r)[1], chapters=out), notes, r


def manifest(ws):
    r = json.load(open(os.path.join(ws, "de-manifest-1848.json"), encoding="utf-8"))
    ch, _ = build_eu.chapters_of(dict(r, work_id="ng-manifest"), "Manifest der Kommunistischen Partei", "de")
    ps = ch[0][1].split("\n\n")
    assert ps[6].startswith("**Manifest") and ps[8].startswith("Ein Gespenst geht um in Europa")
    plain = lambda p: re.sub(r"\s+", " ", p.replace("**", "")).strip()
    heads = [i for i, p in enumerate(ps) if re.match(r"\*\*(I|II|III|IV)\.", p)]
    parts, start, title = [], 8, "Manifest der Kommunistischen Partei"
    for i in heads + [len(ps)]:
        parts.append({"title": title, "body": "\n\n".join(ps[start:i]).strip()})
        if i == len(ps): break
        j = i + 1 if re.fullmatch(r"(I|II|III|IV)\.", plain(ps[i])) else i
        title = plain(" ".join(ps[i:j + 1])).rstrip(".") ; start = j + 1
    assert [p["title"][:4] for p in parts[1:]] == ["I. B", "II. ", "III.", "IV. "], [p["title"] for p in parts]
    return dict(id="de-dec-manifest-der-kommunistischen-partei", title="Manifest der Kommunistischen Partei",
                author="Karl Marx and Friedrich Engels", author_died=1895, language="de", kind="essay", first_published=1848,
                category="nonfiction_essays", rating="13_plus",
                blurb="Die Londoner Erstausgabe vom Februar 1848: die kurze Schrift, mit der Marx und Engels die Geschichte als "
                      "Geschichte von Klassenkämpfen erzählen, bis zum Ruf an die Proletarier aller Länder.",
                source_title=ws_credit("de", r)[0], source_url=ws_credit("de", r)[1], chapters=parts), ps, r


def main():
    ws, dst = sys.argv[1:3]
    f, notes, rf = formes(ws)
    m, ps, rm = manifest(ws)
    got = [w for n, c in enumerate(m["chapters"]) for w in (tok(c["title"]) if n else []) + tok(c["body"])]  # the first title is the title page's
    src = [w for p in ps[8:] for w in tok(p)]
    assert got == src, "manifest words"
    for row in (f, m):
        for c in row["chapters"]: assert c["title"] == c["title"].strip() and len(c["title"]) <= 200 and c["body"].strip() and len(c["body"]) <= 100000, (row["id"], c["title"])
        print(row["id"], len(row["chapters"]), sum(len(c["body"].split()) for c in row["chapters"]), [c["title"][:40] for c in row["chapters"]][:6])
    print("Formes notes kept:", notes, "of", sum(s["html"].count('class="reference"') for s in rf["subpages"]))
    with gzip.open(dst, "wt", encoding="utf-8") as fh:
        for r in (f, m): fh.write(json.dumps(r, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
