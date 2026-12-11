# link-cards

The Edge Function that draws the link preview cards (NEWLOOK-13b; boards P02 to P04 and P07;
Robert, 11 Dec 2026: "Supabase, on each change").

- `index.ts`: Deno wiring only: the drawing library (satori through `npm:@vercel/og`), the fonts,
  the emblem and the secrets.
- `worker.ts`: what a run does: claim the due cards, draw, check, upload, save, delete unused and
  withdrawn files. Tested by `worker.test.ts` with a fake drawing and a fake fetch.
- `drawings.ts` (story, classic, writer), `more-drawings.ts` (chapter, public space, thread,
  private space, class), `website-drawings.ts` (site, help page, guide, landing page, join,
  invitation; board P05), `card-parts.ts` (the shared pieces) and `cards.ts` (types, colours,
  words): what each card holds, as plain trees, so Vitest checks the P07 rules without drawing.
  `website-words.ts` picks a website card's words the same way the page heads do
  (`src/lib/searchWords.ts`). Tested by `cards.test.ts`, `more-drawings.test.ts` and
  `website-drawings.test.ts`.
- `fonts/`: Inter 400 and 600, Literata 600 and Funnel Display 700 as WOFF (satori can't read
  WOFF2), from Fontsource, under the SIL Open Font Licence (`fonts/OFL-*.txt`). Each weight is one
  file with every letter set merged in by `scripts/link-cards/merge-card-fonts.py`: with separate
  letter-set files satori drew Ă in the wrong weight and Ț as an empty box.
- `brand/`: the emblem, copied from `public/brand` (the site card's wordmark), and the quiet cat
  (`cat-revolver.svg`, `cat-cream.svg`), drawn big and cropped by every card's bottom-right corner except the site card (canvas Version 47). The product's name comes from the
  `BRAND_NAME` secret, never from code.

Set up by hand at go-live: `docs/runbooks/scheduled-jobs.md` (`run-link-card-worker`) and the
header of `index.ts`.
