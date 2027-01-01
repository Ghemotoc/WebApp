/**
 * Tests for the link cards' drawing library, vendor/drawing.js (LINKCARDS-DEPLOY, 12 Dec 2026).
 *
 * Why: the function used to draw with npm:@vercel/og, which took it over Supabase's 5 MB upload
 * limit, so the deploy from main skipped it and shared links showed no card. These tests prove the
 * small vendored bundle draws a real card in Node (as index.ts does in Deno: satori to SVG, resvg
 * to PNG, wasm from vendor/), and that the deployed function stays well under 5 MB.
 *
 * Who runs it: Vitest's "scripts" project (vite.config.ts), on every pull request.
 */
import { readdirSync, readFileSync, statSync } from 'node:fs';
import { join } from 'node:path';
import { beforeAll, describe, expect, it } from 'vitest';

import englishWords from '../../../src/locales/en/linkCards.json';
import romanianWords from '../../../src/locales/ro/linkCards.json';

import { CARD_HEIGHT, CARD_WIDTH } from './cards.ts';
import type { CardBrand, StoryCardDetails } from './cards.ts';
import { classicCard, storyCard } from './drawings.ts';
import { withDrawableSigns } from './worker.ts';
import { initLayout, initRaster, Resvg, satori } from './vendor/drawing.js';
import type { DrawingFont } from './vendor/drawing.js';

/** This function's folder. */
const functionFolder = join(process.cwd(), 'supabase/functions/link-cards');

/** Reads a file of this function as bytes. */
function ownFile(relativePath: string): Buffer {
  return readFileSync(join(functionFolder, relativePath));
}

/** The card fonts, as index.ts gives them to satori. */
function cardFonts(): DrawingFont[] {
  const asArrayBuffer = (bytes: Buffer) =>
    bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength) as ArrayBuffer;
  return [
    { name: 'Inter', data: asArrayBuffer(ownFile('fonts/inter-400.woff')), weight: 400, style: 'normal' },
    { name: 'Inter', data: asArrayBuffer(ownFile('fonts/inter-600.woff')), weight: 600, style: 'normal' },
    { name: 'Literata', data: asArrayBuffer(ownFile('fonts/literata-600.woff')), weight: 600, style: 'normal' },
  ];
}

/** A brand like index.ts makes from the BRAND_NAME secret and the cat files. */
const testBrand: CardBrand = {
  name: 'Brand',
  mark: `data:image/svg+xml;base64,${ownFile('brand/cat-revolver.svg').toString('base64')}`,
  markOnDark: `data:image/svg+xml;base64,${ownFile('brand/cat-cream.svg').toString('base64')}`,
};

/** A Romanian story with ș and ț in its title, the letters that once drew as boxes. */
const romanianStory: StoryCardDetails = {
  kind: 'story',
  language: 'ro',
  title: 'Fata din turnul de sare și țărmul pierdut',
  writer: '@lia.writes',
  blurb: null,
  rating: '13_plus',
  category_slug: 'fiction',
  genre: 'Fantasy',
  completion: 'ongoing',
  chapter_count: 15,
  year: null,
  cover: { kind: 'automatic', background: null, style: null },
};

/**
 * Draws one card's tree the way index.ts does.
 *
 * @param tree - the card
 * @returns the PNG bytes
 */
async function drawLikeTheFunction(tree: unknown): Promise<Uint8Array> {
  const svg = await satori(tree, { width: CARD_WIDTH, height: CARD_HEIGHT, fonts: cardFonts() });
  const renderer = new Resvg(svg, { fitTo: { mode: 'width', value: CARD_WIDTH } });
  const image = renderer.render();
  const png = image.asPng();
  image.free();
  renderer.free();
  return png;
}

/** A PNG's width and height, read from its IHDR header. */
function pngSize(png: Uint8Array): { width: number; height: number } {
  const header = Buffer.from(png);
  return { width: header.readUInt32BE(16), height: header.readUInt32BE(20) };
}

/** The bytes Supabase uploads: every file the function ships, tests and notes left out. */
function deployedBytes(folder: string): number {
  let total = 0;
  for (const entry of readdirSync(folder)) {
    const path = join(folder, entry);
    if (statSync(path).isDirectory()) {
      total += deployedBytes(path);
    } else if (!entry.endsWith('.test.ts') && !entry.endsWith('.md') && !entry.endsWith('.d.ts')) {
      total += statSync(path).size;
    }
  }
  return total;
}

describe('the link cards drawing library', () => {
  beforeAll(async () => {
    await initLayout(ownFile('vendor/yoga.wasm'));
    await initRaster(ownFile('vendor/resvg.wasm'));
  });

  it('draws a Romanian story card as a 1200 × 630 PNG', async () => {
    const png = await drawLikeTheFunction(storyCard(romanianStory, romanianWords, testBrand));
    expect(Array.from(png.slice(0, 4))).toEqual([0x89, 0x50, 0x4e, 0x47]);
    expect(pngSize(png)).toEqual({ width: CARD_WIDTH, height: CARD_HEIGHT });
    // A blank card compresses to a few KB; words, a cover and the cat make a real one bigger.
    expect(png.length).toBeGreaterThan(20_000);
  });

  it('draws a classic card with its opening quote', async () => {
    const classic: StoryCardDetails = {
      ...romanianStory,
      kind: 'classic',
      language: 'en',
      title: 'Pride and Prejudice',
      writer: 'Jane Austen',
      year: 1813,
      opening: 'It is a truth universally acknowledged, that a single man in possession of a good fortune, must be in want of a wife.',
    };
    const png = await drawLikeTheFunction(classicCard(classic, englishWords, testBrand));
    expect(pngSize(png)).toEqual({ width: CARD_WIDTH, height: CARD_HEIGHT });
    expect(png.length).toBeGreaterThan(20_000);
  });

  it('draws the same picture with and without an invisible joiner in the opening (S1-E5-56)', async () => {
    const book = (opening: string): StoryCardDetails => ({
      ...romanianStory,
      kind: 'classic',
      language: 'en',
      title: 'Wuthering Heights',
      writer: 'Emily Brontë',
      year: 1847,
      opening,
    });
    const draw = (details: StoryCardDetails) => {
      const ready = withDrawableSigns({ card_id: 'card-1', version: 'v1', details });
      return drawLikeTheFunction(classicCard(ready.details as StoryCardDetails, englishWords, testBrand));
    };
    const clean = await draw(book('1801.—I have just returned from a visit to my landlord.'));
    const joined = await draw(book('1801.\u2060—I have just returned from a visit to my landlord.'));
    expect(Buffer.from(joined).equals(Buffer.from(clean))).toBe(true);
  });
});

describe('the link-cards function deploy', () => {
  it('stays under 4 MB, well inside Supabase’s 5 MB upload limit', () => {
    expect(deployedBytes(functionFolder)).toBeLessThan(4 * 1024 * 1024);
  });

  it('imports no npm: or jsr: package, which Supabase would bundle whole', () => {
    const sources = readdirSync(functionFolder).filter((name) => name.endsWith('.ts') && !name.endsWith('.test.ts'));
    for (const name of sources) {
      const text = readFileSync(join(functionFolder, name), 'utf8');
      expect(text, name).not.toMatch(/from\s+['"](npm|jsr):/);
    }
  });

  it('is switched on in config.toml and ships the wasm files', () => {
    const config = readFileSync(join(process.cwd(), 'supabase/config.toml'), 'utf8');
    const section = (config.split('[functions.link-cards]')[1] ?? '').split('\n[')[0];
    expect(section).toMatch(/^enabled = true$/m);
    expect(section).toContain('./functions/link-cards/vendor/*.wasm');
  });
});
