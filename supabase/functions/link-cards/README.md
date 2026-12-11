# link-cards

The Edge Function that draws the link preview cards (NEWLOOK-13b; boards P02, P03 and P07;
Robert, 11 Dec 2026: "Supabase, on each change").

- `index.ts`: Deno wiring only: the drawing library (satori through `npm:@vercel/og`), the fonts,
  the emblem and the secrets.
- `worker.ts`: what a run does: claim the due cards, draw, check, upload, save, delete unused and
  withdrawn files. Tested by `worker.test.ts` with a fake drawing and a fake fetch.
- `drawings.ts` and `cards.ts`: what each card holds, as plain trees, so Vitest checks the P07
  rules without drawing. Tested by `cards.test.ts`.
- `fonts/`: Inter 400 and 600, Literata 600 and Funnel Display 700 as WOFF (satori can't read
  WOFF2), from Fontsource, under the SIL Open Font Licence (`fonts/OFL-*.txt`).
- `brand/`: the emblem, copied from `public/brand`. The product's name comes from the
  `BRAND_NAME` secret, never from code.

Set up by hand at go-live: `docs/runbooks/scheduled-jobs.md` (`run-link-card-worker`) and the
header of `index.ts`.
