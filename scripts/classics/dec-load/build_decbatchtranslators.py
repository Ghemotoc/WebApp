"""decbatchtranslators: details rows (no text) that set the translator credit, as the source page names it."""
import gzip, json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from live_now import live  # noqa: E402

CREDITS = {  # id: (translator_name, translator_died_year)
    "vi-dec-ai-viet-su-ky-toan-thu-i": ("Nhượng Tống (Mạc Bảo Thần)", 1949),
    "vi-dec-ai-viet-su-ky-toan-thu-ii": ("Nhượng Tống (Mạc Bảo Thần)", 1949),
    "bn-dec-megastheneser-bharat-bibaran": ("রজনীকান্ত গুহ", 1945),
    "bn-dec-69292a5673": ("মথুরানাথ নন্দী", 1946),
    "bn-dec-20a7c10f47": ("যামিনীকান্ত সোম", 1964),
    "he-dec-psalm-151": ("אברהם כהנא", 1946),
    "ta-dec-c0abec26de": ("காழி. சிவ. கண்ணுசாமி பிள்ளை, கா. அப்பாத்துரைப் பிள்ளை", None),
    "ro-dec-artele-si-umanitatea-de-azi": ("Alexandru Talex", None),
}


def main(out):
    L = live(list(CREDITS))
    with gzip.open(out, "wt", encoding="utf-8") as f:
        for i, (name, died) in CREDITS.items():
            r = L[i]["row"]
            row = dict(id=i, title=r["title"], author=r["author"], author_died=r.get("author_died"),
                       language=r["language"], source_url=r["source_url"], details_only=True, labels_only=True,
                                    chapters=[], translation_rights="public_domain", translator_name=name,
                                    translator_died_year=died)
            if r.get("translator_name"): row["was_translator_name"] = r["translator_name"]
            f.write(json.dumps(row, ensure_ascii=False) + "\n")
            print(i, "|", r["title"][:40], "| was", r.get("translator_name"), "| now", name, died)


if __name__ == "__main__":
    main(sys.argv[1])
