"""Builds the link-cards Edge Function's fonts: one WOFF per family and weight (NEWLOOK-13b).

Who runs it: a developer, by hand, only when a card font changes (Fontsource ships each font as
separate letter-set files: latin, latin-ext, cyrillic, greek, vietnamese).
Why: given several files under one family name, the drawing library (satori, inside
@vercel/og) falls back between them letter by letter and picks the wrong weight for letters
such as Ă, or draws an empty box for Ț. One merged file per weight has every letter, so there is
nothing to fall back to.
What it writes: supabase/functions/link-cards/fonts/<family>-<weight>.woff, read by index.ts.

Usage (needs `pip install fonttools`):
    python3 scripts/link-cards/merge-card-fonts.py <output.woff> <subset.woff> [<subset.woff> ...]
for example:
    python3 scripts/link-cards/merge-card-fonts.py fonts/inter-600.woff \
        @fontsource/inter/files/inter-*-600-normal.woff
"""

import sys
import tempfile
from pathlib import Path

from fontTools.merge import Merger
from fontTools.ttLib import TTFont


def merge_subsets(output_path: str, subset_paths: list[str]) -> int:
    """Merges the subset files into one WOFF and returns how many glyphs it holds.

    Raises SystemExit with a plain message when no subset is given or a file can't be read.
    """
    # Step 1: the merger reads plain TrueType, so each WOFF is saved unwrapped first.
    if not subset_paths:
        raise SystemExit("Give the output file and at least one subset file.")
    with tempfile.TemporaryDirectory() as folder:
        plain_paths = []
        for index, subset_path in enumerate(subset_paths):
            try:
                font = TTFont(subset_path)
            except Exception as error:  # a missing or broken file: say which one
                raise SystemExit(f"Can't read {subset_path}: {error}") from error
            font.flavor = None
            plain_path = str(Path(folder) / f"part{index}.ttf")
            font.save(plain_path)
            plain_paths.append(plain_path)
        # Step 2: one font with every letter of every subset, written as WOFF (the drawing
        # library reads TTF, OTF and WOFF, not WOFF2).
        merged = Merger().merge(plain_paths)
        merged.flavor = "woff"
        merged.save(output_path)
        return len(merged.getGlyphOrder())


if __name__ == "__main__":
    if len(sys.argv) < 3:
        raise SystemExit(__doc__)
    glyph_count = merge_subsets(sys.argv[1], sys.argv[2:])
    print(f"{sys.argv[1]}: {glyph_count} glyphs")
