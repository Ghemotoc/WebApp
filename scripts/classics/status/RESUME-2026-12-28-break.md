# Classics loader: where things stand at the break (28 Dec 2026, 19:30 UTC)

Robert, 28 Dec 2026 19:19 UTC: "Everybody take a break. This project becomes reactive until Thursday at 6 p.m.
No more background work whatsoever." Everything on the laptop is stopped: the load chain, the Wikisource
download (gapsrc_get.py, stopped at book 82, uk-south-russian-folk-tales), caffeinate and the hourly check-in.

## Live (loaded today, all runs successful)
- decscanfix (129 parts, ended 18:32 UTC)
- decmingguo, decarguments, decwunderwelten (19 parts, ended 18:49 UTC)
- dectitlesgap, dechindustani, decyearsb, decpromiseru (4 parts, ended 18:58 UTC)

## Last run, left to the coordinator
Run 52364158188 (decvolumes, dectitlesvol, decsummaries; 56 parts, started 19:02 UTC) was still running at the
break. It was not touched, and no run follows it. Check its end before anything else. If it stopped part-way,
load the same three packs again from part 1: a second load of the same pack changes nothing that is already
right (local A/B test, pass 2 all zeros), so a book left half changed is completed.

## Built, tested locally, pushed, NOT loaded
- decnotecuts: 7 books whose Footnotes or Contents chapters hold the text, cut at the source's headings,
  text letter for letter (6 parts). List: notes-chapters-holding-text.tsv.
- The 484 "part sits inside another chapter" splits: not built yet (decrechapter method).
- The plays list: chapter-titles-speech-or-cut.tsv (the speaker-name rows need a hand check).

## Waiting for Robert or the coordinator
- Second list of double pages: double-pages-for-read.tsv (now with Norwegische Volksmährchen, Band 2).
- Gapsrc sort once the Wikisource download is finished (gapsrc_get.py skips what it already has).
- Later: the Chinese pairs and 説文解字, the Laura items, decjanuaryopen (1 Jan 2027 00:05 Stockholm),
  guide pictures, status sheet lines for gu, pa, ro to "held".

## Next step after the break
1. Read the result of run 52364158188 and spot-check its books signed out.
2. Load decnotecuts with the chapter splits and the plays list, counts sent first.
3. The word check.
