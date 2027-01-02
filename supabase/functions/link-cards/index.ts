/**
 * Supabase Edge Function link-cards: draws the link preview cards (NEWLOOK-13b, boards P02, P03
 * and P07; Robert, 11 Dec 2026, 07:01 UTC: "Supabase, on each change"). The logic is in
 * worker.ts (what to draw and keep), drawings.ts and cards.ts (what a card holds), all shared
 * with the tests; this file only wires in the drawing library, the fonts, the cat and the
 * secrets.
 *
 * The drawing library is vendor/drawing.js (satori draws the tree as SVG, resvg turns the SVG into
 * a PNG) with its two wasm files, built by scripts/link-cards/build-drawing-bundle.sh. It replaced
 * `npm:@vercel/og` on 12 Dec 2026 (LINKCARDS-DEPLOY): Supabase's deploy refused the function with
 * @vercel/og at more than its 5 MB limit; this way the whole function is about 2.4 MB.
 *
 * Who calls it: the database, every 2 minutes while a card is due and no batch is running
 * (run_link_card_worker(), job run-link-card-worker, through pg_net) with the worker key, and
 * the function itself for the next batch after a full one. It answers at once (202) and draws
 * afterwards (EdgeRuntime.waitUntil), so pg_net never waits on a drawing. Nobody else.
 *
 * Set up (docs/runbooks/scheduled-jobs.md):
 * 1. deployed by Supabase's GitHub integration when main changes, with verify_jwt = false (the
 *    worker key is the check, not a user's session) and the static files from config.toml;
 * 2. by hand once: `npx supabase secrets set LINK_CARD_WORKER_KEY=… BRAND_NAME=…` (the product name lives only
 *    in settings and secrets, CLAUDE.md "Names and domains are settings");
 * 3. by hand once, after the first deploy: the Vault secrets link_card_worker_url (this function's address) and link_card_worker_key
 *    (the same key). Until both are set the job does nothing and pages keep the colour square.
 * Supabase gives every Edge Function SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY.
 *
 * Fonts: Inter 400 and 600 and Literata 600, upright and italic, as WOFF files in fonts/, one a
 * weight with every letter set merged in (the drawing library reads TTF, OTF and WOFF, not
 * WOFF2; scripts/link-cards/merge-card-fonts.py), from Fontsource, SIL Open Font Licence
 * (fonts/OFL-*.txt). The brand is the quiet cat from the brand kit, in brand/.
 */
import { initLayout, initRaster, Resvg, satori } from './vendor/drawing.js';

import { initWebp, readWebp } from './vendor/webp.js';

import { cardWordsByLanguage } from './card-words.ts';
import { CARD_HEIGHT, CARD_WIDTH } from './cards.ts';
import type { CardBrand, CardNode } from './cards.ts';
import { readCoverPicture, type CoverPicture } from './cover-picture.ts';
import type { DrawingFont } from './vendor/drawing.js';
import type { PixelPicture } from './vendor/webp.js';
import { CARDS_A_CALL, CARDS_FIRST_CALL, handleLinkCards } from './worker.ts';

/** The parts of Deno's global this file uses (declared here so the repository's type check reads it). */
declare const Deno: {
  serve: (handler: (request: Request) => Promise<Response>) => void;
  env: { get: (name: string) => string | undefined };
  readFile: (path: string | URL) => Promise<Uint8Array>;
};

/** One font as the drawing library takes it. */
type CardFont = DrawingFont;

/**
 * The font files: family, file, weight and style. Each is ONE file holding every letter set
 * (latin, latin-ext, cyrillic, greek, vietnamese), merged by
 * scripts/link-cards/merge-card-fonts.py: given separate letter-set files the drawing library
 * fell back between them letter by letter, drawing Ă in the wrong weight and Ț as a box.
 */
const fontFiles: Array<{ name: string; file: string; weight: 400 | 600; style: 'normal' | 'italic' }> = [
  { name: 'Inter', file: 'inter-400', weight: 400, style: 'normal' },
  { name: 'Inter', file: 'inter-600', weight: 600, style: 'normal' },
  { name: 'Literata', file: 'literata-600', weight: 600, style: 'normal' },
  // For the colored end of a headline and the directions of a play. It holds the Latin letters only.
  { name: 'Literata', file: 'literata-600-italic', weight: 600, style: 'italic' },
];

/**
 * Reads one static file of this function. Deployed functions find them beside this file; the
 * plain relative path is the fallback some runtimes use.
 *
 * @param relativePath - the path inside this folder, such as "fonts/inter-400.woff"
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
    const reads = fontFiles.map(async (family): Promise<CardFont> => {
      const bytes = await readOwnFile(`fonts/${family.file}.woff`);
      const data = bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength) as ArrayBuffer;
      return { name: family.name, data, weight: family.weight, style: family.style };
    });
    loadedFonts = Promise.all(reads);
  }
  return loadedFonts;
}

/**
 * The brand the cards carry: the name from the BRAND_NAME secret (for the alt texts and a class
 * card's title) and the quiet cat, revolver on light cards and cream on dark ones. Null while the secret is unset, so the worker answers "not set up".
 *
 * @returns the brand, or null
 */
async function cardBrand(): Promise<CardBrand | null> {
  const name = (Deno.env.get('BRAND_NAME') ?? '').trim();
  if (name === '') return null;
  const toDataAddress = (bytes: Uint8Array) => `data:image/svg+xml;base64,${btoa(String.fromCharCode(...bytes))}`;
  const [mark, markOnDark] = await Promise.all([
    readOwnFile('brand/cat-revolver.svg'),
    readOwnFile('brand/cat-cream.svg'),
  ]);
  return {
    name,
    mark: toDataAddress(mark),
    markOnDark: toDataAddress(markOnDark),
  };
}

/** The brand, read once for each running copy of the function rather than for every call. */
const brandOnce = cardBrand().catch(() => null);

/** The two wasm engines, started once per running copy of the function. */
let startedEngines: Promise<void> | null = null;

/**
 * Starts satori's layout engine (vendor/yoga.wasm) and resvg's renderer (vendor/resvg.wasm) on
 * first use. Both are static files of this function, so nothing is fetched from the internet.
 * If starting fails, the next card tries again rather than every card failing for good.
 *
 * @returns when both are ready
 */
function drawingEngines(): Promise<void> {
  if (startedEngines === null) {
    startedEngines = (async () => {
      const [yogaWasm, resvgWasm] = await Promise.all([
        readOwnFile('vendor/yoga.wasm'),
        readOwnFile('vendor/resvg.wasm'),
      ]);
      await Promise.all([initLayout(yogaWasm), initRaster(resvgWasm)]);
    })().catch((problem: unknown) => {
      startedEngines = null;
      throw problem;
    });
  }
  return startedEngines;
}

/**
 * Draws one card's tree as a 1200 × 630 PNG.
 *
 * @param tree - the card from drawings.ts
 * @returns the PNG bytes
 */
async function drawCard(tree: CardNode): Promise<Uint8Array> {
  // Step 1: make sure both wasm engines are running (only the first card waits for this).
  await drawingEngines();
  // Step 2: lay the card out and draw it as SVG, with the fonts from fonts/.
  const svg = await satori(tree, { width: CARD_WIDTH, height: CARD_HEIGHT, fonts: await cardFonts() });
  // Step 3: turn the SVG into a 1200 px wide PNG, then free the renderer's wasm memory, because
  // one copy of the function draws many cards in a row.
  const renderer = new Resvg(svg, { fitTo: { mode: 'width', value: CARD_WIDTH } });
  try {
    const image = renderer.render();
    const png = image.asPng();
    image.free();
    return png;
  } finally {
    renderer.free();
  }
}

/** The WebP reader, started the first time that a card shows a writer's own cover. */
let startedWebp: Promise<void> | null = null;

/**
 * Starts the reader for WebP covers (vendor/webp.wasm, a static file of this function) on first use. If
 * starting fails, the next cover tries again.
 *
 * @returns when it is ready
 */
function webpReader(): Promise<void> {
  startedWebp ??= readOwnFile('vendor/webp.wasm').then(initWebp).catch((problem: unknown) => {
    startedWebp = null;
    throw problem;
  });
  return startedWebp;
}

/**
 * Draws an SVG and gives its points: how a JPEG or PNG cover is read.
 *
 * @param svg - the SVG with the picture inside
 * @returns the points
 */
async function pixelsOfSvg(svg: string): Promise<PixelPicture> {
  await drawingEngines();
  const renderer = new Resvg(svg);
  try {
    const image = renderer.render();
    // A copy, because freeing the picture also frees its points.
    const picture = { data: new Uint8Array(image.pixels), width: image.width, height: image.height };
    image.free();
    return picture;
  } finally {
    renderer.free();
  }
}

/**
 * Makes a writer's own cover ready for a card (S1-E18-61).
 *
 * @param bytes - the cover's file
 * @returns the small picture and its color, or null for a file that is no picture we keep
 */
function readCover(bytes: Uint8Array): Promise<CoverPicture | null> {
  return readCoverPicture(bytes, {
    webp: async (file) => {
      await webpReader();
      return readWebp(file);
    },
    svg: pixelsOfSvg,
  });
}

/** The Edge Runtime's hook for work after the answer (Supabase background tasks). */
const edgeRuntime = (globalThis as { EdgeRuntime?: { waitUntil: (task: Promise<unknown>) => void } }).EdgeRuntime;

/** True until this copy of the function has served its first call (a cold copy draws fewer cards). */
let isFreshCopy = true;

/**
 * Asks this function for the next batch. The call answers at once (202), so this waits only for
 * that answer, not for the drawing.
 *
 * @param supabaseUrl - the project's address
 * @param workerKey - the worker key
 * @returns the answer
 */
function callNextBatch(supabaseUrl: string, workerKey: string): Promise<Response> {
  return fetch(`${supabaseUrl}/functions/v1/link-cards`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${workerKey}`, 'Content-Type': 'application/json' },
    body: '{}',
  });
}

Deno.serve(async (request) => {
  const supabaseUrl = Deno.env.get('SUPABASE_URL') ?? '';
  const workerKey = Deno.env.get('LINK_CARD_WORKER_KEY');
  const batchSize = isFreshCopy ? CARDS_FIRST_CALL : CARDS_A_CALL;
  isFreshCopy = false;
  return handleLinkCards(request, {
    supabaseUrl,
    serviceRoleKey: Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '',
    workerKey,
    brand: await brandOnce,
    wordsByLanguage: cardWordsByLanguage,
    draw: drawCard,
    readCover,
    newName: () => crypto.randomUUID(),
    batchSize,
    runLater: edgeRuntime === undefined ? undefined : (task) => edgeRuntime.waitUntil(task),
    callNext: () => callNextBatch(supabaseUrl, workerKey ?? ''),
  });
});
