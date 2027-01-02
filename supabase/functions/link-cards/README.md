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
  `page-content.ts` says what the picture of a page from the staff editor shows (S1-E18-65),
  `quote-marks.ts` gives its texts curly quotation marks in each language's own style, and
  `can-draw.ts` whether the fonts hold its letters. Tested by `cards.test.ts`, `more-drawings.test.ts` and
  `website-drawings.test.ts`.
- `page-card.ts`, `page-fit.ts`, `page-look.ts`, `page-pieces.ts` (Robert, 2 Jan 2027, S1-E18-65): the link
  picture of a page of the website, in the color of its hero, with a piece of the page beside its title.
  `page-look.ts` holds the colors, `page-fit.ts` finds the sizes, `page-pieces.ts` draws the pieces. The
  app's own pages (Read, Prompts, Names and so on) have pictures that are drawn beforehand:
  `scripts/link-cards/page-pictures.ts` says what each shows, `npm run pictures:draw` draws them with
  `node-drawing.ts` into `public/link-previews/pages/`, and `server/page-pictures.ts` gives a page its
  picture. Tested by `page-card.test.ts` and `server/page-pictures.test.ts`, which fails when a page's words
  changed and its picture didn't. The italic font is for the end of the home page's title.
- `card-words.ts`: the site's own words on the cards, in every language (S1-E18-36), from the locale
  files. Tested by `card-words.test.ts`.
- `fonts/`: Inter 400 and 600, Literata 600 and its italic (Latin only) as WOFF (satori can't read
  WOFF2), from Fontsource, under the SIL Open Font Licence (`fonts/OFL-*.txt`). Each weight is one
  file with every letter set merged in by `scripts/link-cards/merge-card-fonts.py`: with separate
  letter-set files satori drew Ă in the wrong weight and Ț as an empty box.
- `fit.ts` (Version 96, the fit system, Robert, 12 Dec 2026; P07 "How the words fit" is the
  spec and P08 "The longest words" the stress test): measures words with the fonts' real advance
  widths in `font-widths.ts` (made by `scripts/link-cards/make-card-font-widths.py` from the same
  WOFF files; run it again whenever the fonts change) plus a 2% margin for kerning. A title steps
  down 8 px at a time on one line (large 124, normal 108, sentence 96) to 72, then takes two
  balanced lines at 84, 76 or 68, then three lines at 64 cut with "…"; a title with no spaces
  stays on one line down to 56. A quote keeps 40 letters at most (108, 96, 84 or 76 px). The
  writer line ("by @username", Version 95: always its own line) is 42, 36 or 30 px: a pen name
  then wraps to two lines, a username is cut by letters. Other lines 42 or 36, then two lines at
  36. The quiet line stays on one line, 36 down to 28 px; the facts beside the button drop last fact first (a
  lone fact cut with "…", or dropped when fewer than 12 letters fit). Tested by `fit.test.ts`.
- `card-look.ts` (Robert, 1 Jan 2027, S1-E18-60): the colors of a work's card, in two tables by the
  cover's color: one for a card that shows the cover, one for a classic's card, which shows none. The words
  on the button have the card's color. A plain cover keeps one plain card, so its real color never shows.
  Tested by `card-look.test.ts`, which measures every pair.
- `own-cover.ts`, `cover-picture.ts`, `cover-colour.ts` (S1-E18-61): the cover that a writer uploaded. The
  database sends its address (`cover.picture`) only when a visitor may see the picture. The worker opens the
  file, makes it 300 × 450 and finds the nearest of the twelve colors. A picture that can't be read, or a
  card over 600 KB, gets the automatic cover. Such a card takes up to twice as long, so it is drawn alone in
  a call, and apps may keep its picture for an hour instead of a year. When the cover may not show any more,
  the files that show it go within minutes: their names wait in `link_card_files_to_delete` until Storage
  has deleted them. Tested by `worker.test.ts`, `cover-picture.test.ts` and database test 765, with the
  covers in `test-covers/`.
- `function-files.test.ts`: every file that the function reaches is named in full, because Deno asks for it.
- `top-fit.ts` (Version 96): fits a card's words together with `fittedTop()`. The words above the
  button get 398 px (518 with no button); past that, in order, the quote and then the title lose
  a line, the story's line goes to one, the quiet line drops, the line under the title drops. The
  writer line never drops, nor do "For mature readers", "Historical text" and "Adult". Every drawing (`drawings.ts`, `more-drawings.ts`,
  `website-drawings.ts`) builds its words as `TopPart`s. Tested by `top-fit.test.ts`.
- `drawable-signs.ts` (S1-E5-56): takes invisible signs out of a card's words and writes the signs
  that the fonts lack with ones that read the same, so no empty box shows. Tested by
  `drawable-signs.test.ts`.
- `opening-line.ts` (Version 49): the classic card's quote, the first sentence of the first
  published chapter cut at a word under 60 characters. The database sends the chapter's start
  (`opening` in `link_card_story_details()`) only for classics, never a writer's text.
  A classic that isn't open in every country sends no opening (S1-E5-55).
- `brand/`: the quiet cat from the brand kit (`cat-revolver.svg`, `cat-cream.svg`), drawn big
  and cropped by every card's bottom-right corner (canvas Versions 47 and 48). The product's name comes from the
  `BRAND_NAME` secret, never from code.

Every card carries a fingerprint, `link_card_fingerprint()`, which mixes in
`link_card_drawing_version()`. Changing the drawing means bumping that version in a migration that
also marks every card stale (as `20270205101125` did), so every stored card is redrawn after the
deploy, the site, join and invite cards first. That draws every story's picture again too. When only the
website's own pictures change, leave the version alone and plan `redraw_link_pictures_once()` for
those kinds, half an hour after the deploy (as `20270205101615` did).

Set up by hand at go-live: `docs/runbooks/scheduled-jobs.md` (`run-link-card-worker`) and the
header of `index.ts`.
