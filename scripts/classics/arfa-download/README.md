# Arabic and Persian classics download (1 Dec 2026)

Splits the Arabic and Persian works off the main classics download so they can run alongside it
(Robert, 1 Dec 2026). This folder only downloads and packs. The main CONTENT thread checks every
book word for word, writes the SEO blurbs and loads them through Actions > Load classics.

Who runs it: a Remote Control session on Robert's Mac, because safahat.org (Hindawi) and
Wikisource both refuse the cloud. What comes next: the packs in `out/` go to
`../eu-download/tools/clean_packs.py` and `../eu-download/tools/add_country_blocks.py`, then to the
CONTENT thread's check and the loader.

## Lists (`lists/`, copies of the research files of 1 Dec 2026, 03:22 UTC)

| File | Rows to load | Source |
| --- | --- | --- |
| `hindawi-ganjoor__hindawi.csv` | 780 (147 free worldwide, 633 free with blocks) | safahat.org (Hindawi), CC BY 4.0 for Hindawi's own translations, public domain otherwise |
| `translations__ar-fa.csv` | 129 | 68 on Wikisource (en, pl, fr, ru, it, ro, es, sv); 61 have no link and need a source |
| `arabic__ar.csv` | 255 | 120 on ar.wikisource; 135 have no link |
| `persian__fa.csv` | 276 | 202 on fa.wikisource; 74 have no link |

Load only rows whose `worldwide_status` is "Free worldwide" or "Free with blocks".
`blocked_countries` becomes the pack field `hidden_in_countries`; `free_from` is carried as is.
Read both fresh from the research folder at pack time if it has changed (never from older copies).

## Rules (Robert)

- One job at a time on the Mac. Wait at least 2 seconds between requests to any site; when a
  site slows us down, wait longer. Never try to get round a block or a bot check.
- Every book must match its source word for word. Only formatting may change: site menus,
  page numbers, editors' notes and Hindawi's own front matter are removed, and each removal is
  listed per book in the report.
- A book that can't be made whole stays out and is listed with the reason.
- Hindawi: credit "Hindawi (safahat.org)" with the book's address and, for Hindawi's own
  translations, "CC BY 4.0". Never take Hindawi's covers, images or page layout.
- Wikisource: credit "Wikisource, CC BY-SA 4.0" with the page revision link, like the other packs.
- The first download's Arabic and Persian packs (`../eu-download/out/ar.jsonl.gz`, `fa.jsonl.gz`)
  hold 74 and 27 whole works. 41 Arabic and 166 Persian works came down as one short page
  (contents pages, selection pages, or one poem of a divan). Those need their subpages or a
  fuller edition on Wikisource; if there is none, they stay out.

## Output

- `out/hindawi.jsonl.gz`, `out/ar.jsonl.gz`, `out/fa.jsonl.gz`, `out/tr-<lang>.jsonl.gz`: one JSON
  line per work, the same shape as `../eu-download/out/<lang>.jsonl.gz` (id, title, author,
  author_died, language, kind, category, rating, first_published, blurb, source_title,
  source_url, chapters with title, body and kind, hidden_in_countries, free_from).
- `out/_report_<name>.json`: built, short, missing and removed-furniture lists per book.
- Raw downloads stay in `raw/` on the Mac and are not committed (see `.gitignore`).
