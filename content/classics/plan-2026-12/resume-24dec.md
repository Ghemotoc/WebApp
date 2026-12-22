# December classics: paused from 19 to 22 December 2026

The work stopped on 19 December 2026 for a break planned until Thursday 24 December, 18:00 Stockholm time. Robert restarted it on 22 December at 20:22 UTC.

## Loaded on staging

- About 14,300 books: every pack of the first three batches, the Romanian pack (`decromanian`) and, from the fourth, `decrussiana`.
- `decrussianb` and `decspain`: run 50509312677, the last one before the pause. It succeeded on 19 December at 17:28 UTC. The shelf then had 21,475 live classics in 136 languages.

## What comes next, one step at a time

1. Check `decrussianb` and `decspain` on the site.
2. Tags run (mode `tags`) for every book loaded so far.
3. `decowntext`: the books that overwrote each other. Check all 96 groups word for word.
4. The other text batches, each checked on the site before the next one:
   - `decscripturea` `decscriptureb` `decscripturec`
   - `decpali` `decscriptured` `decrufix` `decanthems` `decscifia` `decscifib` `decscific`
   - `decnonfictionb` `decnonfictionc` `decreligiousc`
   - `decmythsa` `decnonfictiona`
   - `decreligiousa` `decreligiousb`
   - `decsciencea` `decwomena`
   - `decsacred` `dectopup` `decrepair` `histdoc`
5. Before the last of those: rebuild `decrepair` against what each run loaded, and finish the eight sets with missing volumes.
6. The Story Atlases of the five repaired plays.
7. Second tags run, then the details-only lines and the author name merges.
8. `dupdelete`: the 64 approved deletions, last.
9. The pull request.

## Known issues

- Run 50478557637 waited from 12:28 to 15:38 UTC on 19 December at part 418 of 686 (Dostoevsky, "Подросток") without an error. The cause is unknown. The same part went through on the next run. Each part now has a 15-minute limit and is tried again up to twice.
- 97 loaded books had their title or author name corrected since, so the first tags run passes them by. They get their tags in the second one. Gandhi's speeches stay hidden until their scan is transcribed.
- Until step 3, books with the same title and author still show each other's text in some of the 96 groups, such as the French and German Shakespeare plays.
- The site's list of books (sitemap) can be hours behind, so it can't show whether a load is moving.
