/**
 * Supabase Edge Function link-cards: draws the link preview cards (NEWLOOK-13b, boards P02, P03
 * and P07; Robert, 11 Dec 2026, 07:01 UTC: "Supabase, on each change"). The logic is in
 * worker.ts (what to draw and keep), drawings.ts and cards.ts (what a card holds), all shared
 * with the tests; this file only wires in the drawing library, the fonts, the logo and the
 * secrets.
 *
 * Who calls it: the database, every 2 minutes while a card is due (run_link_card_worker(), job
 * run-link-card-worker, through pg_net) with the worker key. Nobody else.
 *
 * Set up by hand at go-live (docs/runbooks/scheduled-jobs.md):
 * 1. `npx supabase functions deploy link-cards --no-verify-jwt` (the worker key is the check, not
 *    a user's session; config.toml says the same for local runs and lists the static files);
 * 2. `npx supabase secrets set LINK_CARD_WORKER_KEY=… BRAND_NAME=…` (the product name lives only
 *    in settings and secrets, CLAUDE.md "Names and domains are settings");
 * 3. the Vault secrets link_card_worker_url (this function's address) and link_card_worker_key
 *    (the same key). Until both are set the job does nothing and pages keep the colour square.
 * Supabase gives every Edge Function SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY.
 *
 * Fonts: Inter 400 and 600, Literata 600 and Funnel Display 700 as WOFF files in fonts/ (the
 * drawing library reads TTF, OTF and WOFF, not WOFF2), from Fontsource, SIL Open Font Licence
 * (fonts/OFL-*.txt). The logo is the site's emblem (public/brand), copied to brand/.
 */
// @ts-expect-error Deno resolves npm: imports; the repository's type check (Node) can't.
import { ImageResponse } from 'npm:@vercel/og@^0';

import englishWords from '../../../src/locales/en/linkCards.json' with { type: 'json' };
import romanianWords from '../../../src/locales/ro/linkCards.json' with { type: 'json' };

import { CARD_HEIGHT, CARD_WIDTH } from './cards.ts';
import type { CardBrand, CardNode, CardWords } from './cards.ts';
import { handleLinkCards } from './worker.ts';

/** The parts of Deno's global this file uses (declared here so the repository's type check reads it). */
declare const Deno: {
  serve: (handler: (request: Request) => Promise<Response>) => void;
  env: { get: (name: string) => string | undefined };
  readFile: (path: string | URL) => Promise<Uint8Array>;
};

/** The card words of each language: the locale files, so staff copy changes reach the cards too. */
const cardWordsByLanguage: Record<'ro' | 'en', CardWords> = { en: englishWords, ro: romanianWords };

/** One font as the drawing library takes it. */
interface CardFont {
  name: string;
  data: ArrayBuffer;
  weight: 400 | 600 | 700;
  style: 'normal';
}

/** The font files: family, file prefix and weight; each in every letter set it has. */
const fontFiles: Array<{ name: string; prefix: string; weight: 400 | 600 | 700; sets: string[] }> = [
  { name: 'Inter', prefix: 'inter', weight: 400, sets: ['latin', 'latin-ext', 'cyrillic', 'cyrillic-ext', 'greek', 'greek-ext', 'vietnamese'] },
  { name: 'Inter', prefix: 'inter', weight: 600, sets: ['latin', 'latin-ext', 'cyrillic', 'cyrillic-ext', 'greek', 'greek-ext', 'vietnamese'] },
  { name: 'Literata', prefix: 'literata', weight: 600, sets: ['latin', 'latin-ext', 'cyrillic', 'cyrillic-ext', 'greek', 'greek-ext', 'vietnamese'] },
  { name: 'Funnel Display', prefix: 'funnel-display', weight: 700, sets: ['latin', 'latin-ext'] },
];

/**
 * Reads one static file of this function. Deployed functions find them beside this file; the
 * plain relative path is the fallback some runtimes use.
 *
 * @param relativePath - the path inside this folder, such as "fonts/inter-latin-400-normal.woff"
 * @returns the bytes
 */
async function readOwnFile(relativePath: string): Promise<Uint8Array> {
  try {
    return await Deno.readFile(new URL(`./${relativePath}`, import.meta.url));
  } catch {
    return Deno.readFile(`./${relativePath}`);
  }
}

/** Every font, read once per instance (they stay in memory between calls). */
let loadedFonts: Promise<CardFont[]> | null = null;

/**
 * Reads the fonts on first use.
 *
 * @returns the fonts for the drawing library
 */
function cardFonts(): Promise<CardFont[]> {
  if (loadedFonts === null) {
    const reads = fontFiles.flatMap((family) =>
      family.sets.map(async (set): Promise<CardFont> => {
        const bytes = await readOwnFile(`fonts/${family.prefix}-${set}-${family.weight}-normal.woff`);
        const data = bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength) as ArrayBuffer;
        return { name: family.name, data, weight: family.weight, style: 'normal' };
      }),
    );
    loadedFonts = Promise.all(reads);
  }
  return loadedFonts;
}

/**
 * The brand the cards carry: the name from the BRAND_NAME secret and the emblem by day and on
 * the deep plum card. Null while the secret is unset, so the worker answers "not set up".
 *
 * @returns the brand, or null
 */
async function cardBrand(): Promise<CardBrand | null> {
  const name = (Deno.env.get('BRAND_NAME') ?? '').trim();
  if (name === '') return null;
  const toDataAddress = (bytes: Uint8Array) => `data:image/svg+xml;base64,${btoa(String.fromCharCode(...bytes))}`;
  const [light, dark] = await Promise.all([readOwnFile('brand/emblem-light.svg'), readOwnFile('brand/emblem-dark.svg')]);
  return { name, logo: toDataAddress(light), logoOnDark: toDataAddress(dark) };
}

/**
 * Draws one card's tree as a 1200 × 630 PNG.
 *
 * @param tree - the card from drawings.ts
 * @returns the PNG bytes
 */
async function drawCard(tree: CardNode): Promise<Uint8Array> {
  const image = new ImageResponse(tree, { width: CARD_WIDTH, height: CARD_HEIGHT, fonts: await cardFonts() });
  return new Uint8Array(await image.arrayBuffer());
}

Deno.serve(async (request) =>
  handleLinkCards(request, {
    supabaseUrl: Deno.env.get('SUPABASE_URL') ?? '',
    serviceRoleKey: Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '',
    workerKey: Deno.env.get('LINK_CARD_WORKER_KEY'),
    brand: await cardBrand().catch(() => null),
    wordsByLanguage: cardWordsByLanguage,
    draw: drawCard,
    newName: () => crypto.randomUUID(),
  }),
);
