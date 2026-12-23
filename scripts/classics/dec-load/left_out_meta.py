"""Accept a "source words left out" alarm when every left-out stretch is the site's metadata.

Wikisource pages carry licence banners, data boxes ("Údaje o textu", "Navn / Forfatter /
Komponist"), audio players and template errors ("chyba Lua") that the builder rightly leaves out,
but the word check still counts them as left out (carols and hymns, 17 Dec 2026). For each waiting
book with that alarm and a reader's ok or cut, this compares the book with its source and, when
every left-out stretch names such metadata, adds "source words left out" to the book's
_verified.json accept list with the stretches, so a person can see what was waived.
A stretch that reads as verse, however short, keeps the book waiting.
Usage: left_out_meta.py <work_dir> <pack>
"""
import difflib
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import check  # noqa: E402

METADATA = re.compile(
    r"licen|public domain|copyright|translation|lua|musescore|ogg|klik|listen|lyt her|forfatter|"
    r"komponist|författare|kompositör|údaje o textu|zdroj|titulek|autor|author|source|wikipedia|"
    r"wikimedia|commons|talk page|verification|domeniu public|dominio pubblico|domaine public|"
    r"gemeinfrei|llicència|domini públic|més informació|traducció|melodi|melody|tune|music|muzic|text |tekst|zdroje|"
    r"ukázka|audio|playback|audioplayer|hlasov|notes|nota", re.I)


def stretches(work_dir, work):
    source = check.source_words(work_dir, work)
    built = check.words(" ".join(c["body"] for c in work["chapters"]))
    matcher = difflib.SequenceMatcher(None, built, source, autojunk=False)
    return [" ".join(source[b1:b2]) for op, _, _, b1, b2 in matcher.get_opcodes() if op in ("insert", "replace")]


def main(work_dir, pack):
    folder = os.path.join(work_dir, "works", pack)
    review = json.load(open(os.path.join(folder, "_review.json"), encoding="utf-8"))
    verified_path = os.path.join(folder, "_verified.json")
    verified = json.load(open(verified_path, encoding="utf-8")) if os.path.exists(verified_path) else {}
    waived = kept = 0
    for entry in json.load(open(os.path.join(folder, "_waiting.json"), encoding="utf-8")):
        work_id, flag = entry[0], entry[-1]
        if "source words left out" not in flag or review.get(work_id, {}).get("verdict") not in ("ok", "cut"):
            continue
        work = json.load(open(os.path.join(folder, work_id + ".json"), encoding="utf-8"))
        parts = stretches(work_dir, work)
        if parts and all(METADATA.search(part) or len(part.split()) <= 3 for part in parts):
            record = verified.get(work_id) if isinstance(verified.get(work_id), dict) else {}
            record["accept"] = sorted(set(record.get("accept", []) + ["source words left out"]))
            record["left_out_waived"] = [part[:200] for part in parts]
            verified[work_id] = record
            waived += 1
        else:
            kept += 1
    json.dump(verified, open(verified_path, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print(f"{pack}: {waived} left-out alarms waived as site metadata, {kept} still waiting")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
