# Laptop clean-up after the classics (CLASSICS-BULK-DEC)

When: only once every book is loaded and the word-for-word check (S1-E5-25) is finished. Nothing is
deleted or uploaded before then. Sizes measured on 24 Dec 2026.

## Copied to Google Drive first (exists only on the laptop)
| Folder in ~/Ghemotoc/dec-raw | Size | What it is |
|---|---|---|
| ocr | 1.4 GB | text read from scanned pages; slow to redo |
| held | 4.0 GB | packs before cuts, rejoined and restored books, catalogue headings |
| kids | 0.5 GB | the children's lists and their working files |
| logs | small | the load loop, its log, the load order and every run's record |
| rechap | 0.9 GB | the chapter repair: original packs, first versions, fetched sources |
| the lists at the top of dec-raw (rows.jsonl, *.json, *.jsonl, *.csv, *.md) | small | decisions, matches, fixes |
| review, meta, deletions, pali, authors, manual, political, labelfix, gretil | under 0.3 GB | made here |

Compressed estimate for the copy: about 7 GB (text shrinks to a third; ocr hardly shrinks; .gz packs not at all).

## Not copied, deleted at the end
| Where | Size | Why it can go |
|---|---|---|
| dec-raw/backup-1218 | 47.2 GB | safety copies of the pack folder; the packs are in git |
| dec-raw/raw | 9.8 GB | downloaded sources; can be downloaded again |
| dec-raw/old-sources | 2.8 GB | older downloads |
| dec-raw/works | 4.7 GB | packs at their building stage; the final packs are in git |
| dec-raw/rdf | 0.2 GB | the catalogue's records; can be downloaded again |
| the test files in the session's scratch folder | about 14 GB | rebuilt by the tests |
| ~/Ghemotoc/classics-bulk-dec | 2.9 GB | the loader's git working copy, only once fully pushed (wt-no-version was removed on 24 Dec 2026: clean and pushed) |
| ~/Ghemotoc/.venv | 47 MB | Python tools |

## Kept as a git bundle in the Drive copy
- The local branch mac-test-keep in ~/On Laptop Docs/webapp: 13 commits of 12 Dec 2026 (KEEPIT-1) that
  don't match claude/mac-test-keep on GitHub. They go into the Drive copy as one file
  (git bundle create mac-test-keep.bundle mac-test-keep), not to GitHub, because the repository is public.

## Stays
- ~/On Laptop Docs/webapp (19 GB, its .git 18 GB): the website's repository, until the word-for-word check is finished; classics-bulk-dec keeps its history in it.
- 09 Library (Ebooks) and everything else of Robert's.
