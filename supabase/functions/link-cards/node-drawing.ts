/**
 * Draws a link picture on a developer's computer or in a test, with the same library and fonts as the
 * Edge Function (S1-E18-65). index.ts does the same inside the function, where files are read by Deno.
 *
 * Who calls it: scripts/link-cards/draw-page-pictures.ts and the drawing tests. The function never does.
 * What it calls: vendor/drawing.js and the files in fonts/ and brand/, read from the repository's root.
 */
import { readFileSync } from 'node:fs';
import { join } from 'node:path';

import { CARD_HEIGHT, CARD_WIDTH, type CardBrand, type CardNode } from './cards.ts';
import { initLayout, initRaster, Resvg, satori, type DrawingFont, type RenderedImage } from './vendor/drawing.js';

/** Reads a file of the function. */
function ownFile(path: string): Buffer {
  return readFileSync(join(process.cwd(), 'supabase/functions/link-cards', path));
}

/** One font as the drawing library takes it. */
function fontFile(name: string, file: string, weight: 400 | 600, style: 'normal' | 'italic' = 'normal'): DrawingFont {
  const bytes = ownFile(`fonts/${file}.woff`);
  const data = bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength) as ArrayBuffer;
  return { name, data, weight, style };
}

/**
 * The brand with its real cats.
 *
 * @param name - the site's name
 * @returns the brand for a drawing
 */
export function brandFromFiles(name: string): CardBrand {
  const addressOf = (file: string) => `data:image/svg+xml;base64,${ownFile(`brand/${file}`).toString('base64')}`;
  return { name, mark: addressOf('cat-revolver.svg'), markOnDark: addressOf('cat-cream.svg') };
}

/**
 * Starts the drawing library.
 *
 * @returns a function that turns a picture's tree into a picture of 1200 × 630 (its asPng() gives a file)
 * Errors: throws when a font or an engine can't be read.
 */
export async function startDrawing(): Promise<(tree: CardNode) => Promise<RenderedImage>> {
  await Promise.all([initLayout(ownFile('vendor/yoga.wasm')), initRaster(ownFile('vendor/resvg.wasm'))]);
  const fonts = [
    fontFile('Inter', 'inter-400', 400),
    fontFile('Inter', 'inter-600', 600),
    fontFile('Literata', 'literata-600', 600),
    fontFile('Literata', 'literata-600-italic', 600, 'italic'),
  ];
  return async (tree) => {
    const svg = await satori(tree, { width: CARD_WIDTH, height: CARD_HEIGHT, fonts });
    return new Resvg(svg, { fitTo: { mode: 'width', value: CARD_WIDTH } }).render();
  };
}
