# Chapter repairs and members' things (24 Dec 2026)

A repair keeps each chapter's id by its position. When a repaired book's text moves to other
positions, what members left on a chapter stays on that chapter id, now with other text:

- comments on a whole chapter and chapter likes stay on the chapter at the same position;
- a comment on a paragraph goes to "Comments on an earlier version" under that chapter;
- a saved place points to the same chapter and percent, so it may open in another tale.

Nothing is lost (tested locally twice on Snowdrop & Other Tales, 3 to 32 chapters: comments, likes,
saved place, library entry and book like all kept, and the old text kept as a revision). No book in
the agreed packs loses chapters, so no chapter is marked deleted.

The rule (the coordinator, 24 Dec 2026): right before each repair pack, the public pages of the
books in rechapter-text-moves.tsv are looked at as a signed-out visitor. A book that shows no
comment and no like loads as it is; one that shows some waits in decrepairf, on HOLD. A saved place
that opens in another tale is accepted for these few books.
