"""Work out the country blocks of a classic already live, with the research thread's own rules.

What it is for: the site is open worldwide (Robert, 30 Nov 2026: "if it should be blocked
somewhere, we block it"). The new works carry the blocks the research thread worked out per
row; the 1,084 works loaded in November never had a research row, so their blocks are worked
out here from the same rules: the research thread's compute_blocks.decide() and
add_free_from.free_years(), read fresh from the research folder each run, never copied.
Who calls it: tools/rebuild_live.py, once per live work.
What it returns: (hidden_in_countries, free_from, free_everywhere_from, reasons).

Strict reading, as in the research: a missing date blocks (a translation without its year of
publication is hidden in the United States). Blocks a work already had (Peter Pan in the United
Kingdom, Orwell in the United States) are always kept.
"""
import importlib.util
import os

RESEARCH_SCRIPTS = "/mnt/project-files/02_research/2026-11-26_european-classics/worldwide/scripts"


def load(name):
    """Load one of the research thread's scripts as a module, from its current file."""
    spec = importlib.util.spec_from_file_location(name, os.path.join(RESEARCH_SCRIPTS, name + ".py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


_cache = {}


def rules_and_modules():
    """The research modules and country rules, loaded once per run."""
    if not _cache:
        free_from = load("add_free_from")
        _cache["blocks"] = free_from.blocks       # the same compute_blocks module free_years() uses
        _cache["free_from"] = free_from
        _cache["rules"] = free_from.blocks.load_rules()
    return _cache["blocks"], _cache["free_from"], _cache["rules"]


def research_row(work):
    """Turn a live pack line into the shape of a research row (the columns decide() reads)."""
    row = {"author": work.get("author", ""), "author_death_year": str(work.get("author_died") or ""),
           "language_code": work.get("language", ""), "first_published_year": str(work.get("first_published") or ""),
           "status": "", "notes": ""}
    if work.get("translator_name"):
        # A translation: the original's dates and the translator's both count.
        row.update(translator=work["translator_name"], translator_death_year=str(work.get("translator_died_year") or ""),
                   original_language_code=work.get("original_language", ""),
                   original_first_published_year=str(work.get("first_published") or ""),
                   translation_published_year=str(work.get("translation_published") or ""))
    return row


def blocks_for(work):
    """Return (hidden_in_countries list, free_from text, free_everywhere_from text, reasons)."""
    blocks, free_from, rules = rules_and_modules()
    row = research_row(work)
    # Step 1: the countries where the work is still protected in this year.
    _status, blocked, reasons = blocks.decide(row, rules)
    # Step 2: the year each of them frees it (1 January), for the yearly shortening of the list.
    years = free_from.free_years({**row, "block_reasons": reasons}, rules, blocked) if blocked else {}
    numeric = [year for year in years.values() if isinstance(year, int)]
    everywhere = str(max(numeric)) if years and len(numeric) == len(years) else ("unknown" if years else "")
    # Step 3: blocks the work already had stay (they came from decisions, not only dates).
    hidden = sorted(set(blocked) | set(work.get("hidden_in_countries") or []))
    return hidden, free_from.summarise(years), everywhere, reasons
