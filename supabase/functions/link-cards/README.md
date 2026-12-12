# link-cards

The Edge Function that draws the link preview cards (NEWLOOK-13b; boards P02 to P04 and P07;
Robert, 11 Dec 2026: "Supabase, on each change").

- `index.ts`: Deno wiring only: the drawing library, the fonts, the cat and the secrets.
- `vendor/`: the drawing library, small enough for Supabase's 5 MB upload (LINKCARDS-DEPLOY):
  `drawing.js` (satori draws a card's tree as SVG, resvg turns it into a PNG) and its two wasm
  files, made by `scripts/link-cards/build-drawing-bundle.sh`; never edit them by hand
  (`vendor/README.md`). It replaced `npm:@vercel/og`, whose packages took the function over 5 MB.
- `worker.ts`: what a run does: claim the due cards, draw, check, upload, save, delete unused and
  withdrawn files. A fresh copy of the function draws one card, and a batch stops drawing after
  1.2 s and hands the rest back, so a call never runs past its processor time (LINKCARDS-V88:
  the site card's call died there and its rows stayed claimed). Each card is drawn on its own,
  so one that throws is logged by kind (never its words or the error's message) and saved as
  failed; the database counts failures in `draw_failures` and gives up after three in a row.
  Tested by `worker.test.ts` with a fake drawing and a fake fetch.
- `drawings.ts` (story, classic, writer), `more-drawings.ts` (chapter, public space, thread,
  private space, class), `website-drawings.ts` (site, help page, guide, landing page, join,
  invitation; board P05), `card-parts.ts` (the shared pieces) and `cards.ts` (types, colours,
  words): what each card holds, as plain trees, so Vitest checks the P07 rules without drawing.
  `website-words.ts` picks a website card's words the same way the page heads do
  (`src/lib/searchWords.ts`). Tested by `cards.test.ts`, `more-drawings.test.ts` and
  `website-drawings.test.ts`.
- `fonts/`: Inter 400 and 600 and Literata 600 as WOFF (satori can't read
  WOFF2), from Fontsource, under the SIL Open Font Licence (`fonts/OFL-*.txt`). Each weight is one
  file with every letter set merged in by `scripts/link-cards/merge-card-fonts.py`: with separate
  letter-set files satori drew Ă in the wrong weight and Ț as an empty box.
- `fit.ts` (Version 50, the sizing system): measures words with the fonts' real advance widths in
  `font-widths.ts` (made by `scripts/link-cards/make-card-font-widths.py` from the same WOFF files;
  run it again whenever the fonts change) plus a 2% margin for kerning, then steps a title down
  (Version 88, about 1.3 times the Version 50 sizes: large 124, normal 108, sentence 96, then
  100, 96, 92, 84, 76), breaks it into two balanced lines and only then cuts it with "…", never
  under 76 px. The site and join headlines keep one sentence a line, so they sit on three lines.
  Quotes are 96/108 in two lines, then 86 (two) and 76 (three), broken at the comma, colon or
  semicolon nearest the middle. The other Version 88 sizes live in `card-parts.ts`: kicker
  36/42, line 44/58, facts 36/44 (under the button, one fact a line, when they don't fit beside
  it), byline 42/52, source 34/42, the button 88 px tall with 36 px words. Tested by `fit.test.ts`.
- `opening-line.ts` (Version 49): the classic card's quote, the first sentence of the first
  published chapter cut at a word under 60 characters. The database sends the chapter's start
  (`opening` in `link_card_story_details()`) only for classics, never a writer's text.
- `brand/`: the quiet cat from the brand kit (`cat-revolver.svg`, `cat-cream.svg`), drawn big
  and cropped by every card's bottom-right corner (canvas Versions 47 and 48). The product's name comes from the
  `BRAND_NAME` secret, never from code.

Every card carries a fingerprint, `link_card_fingerprint()`, which mixes in
`link_card_drawing_version()`. Changing the drawing means bumping that version in a migration that
also marks every card stale (as `20270205101125` did), so every stored card is redrawn after the
deploy, the site, join and invite cards first.

Set up by hand at go-live: `docs/runbooks/scheduled-jobs.md` (`run-link-card-worker`) and the
header of `index.ts`.
