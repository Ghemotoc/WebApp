# link-cards

The Edge Function that draws the link preview cards (NEWLOOK-13b; boards P02 to P04 and P07;
Robert, 11 Dec 2026: "Supabase, on each change").

- `index.ts`: Deno wiring only: the drawing library, the fonts, the cat and the secrets.
- `vendor/`: the drawing library, small enough for Supabase's 5 MB upload (LINKCARDS-DEPLOY):
  `drawing.js` (satori draws a card's tree as SVG, resvg turns it into a PNG) and its two wasm
  files, made by `scripts/link-cards/build-drawing-bundle.sh`; never edit them by hand
  (`vendor/README.md`). It replaced `npm:@vercel/og`, whose packages took the function over 5 MB.
- `worker.ts`: what a run does: claim the due cards, draw, check, upload, save, delete unused and
  withdrawn files. Tested by `worker.test.ts` with a fake drawing and a fake fetch.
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
  (large 100, normal 84, sentence 72, then 76, 68, 60), breaks it into two balanced lines and
  only then cuts it with "…". Quotes break at the comma, colon or semicolon nearest the middle.
  Tested by `fit.test.ts`.
- `opening-line.ts` (Version 49): the classic card's quote, the first sentence of the first
  published chapter cut at a word under 60 characters. The database sends the chapter's start
  (`opening` in `link_card_story_details()`) only for classics, never a writer's text.
- `brand/`: the quiet cat from the brand kit (`cat-revolver.svg`, `cat-cream.svg`), drawn big
  and cropped by every card's bottom-right corner (canvas Versions 47 and 48). The product's name comes from the
  `BRAND_NAME` secret, never from code.

Set up by hand at go-live: `docs/runbooks/scheduled-jobs.md` (`run-link-card-worker`) and the
header of `index.ts`.
