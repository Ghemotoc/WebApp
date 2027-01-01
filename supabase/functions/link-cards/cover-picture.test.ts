/**
 * Tests for a writer's own cover on a link card (cover-picture.ts and cover-colour.ts, S1-E18-61): the
 * six covers that Sasha chose give the color Sasha expects, whether the file is WebP, JPEG or PNG, and
 * what comes out is a PNG of 300 × 450 that the drawing library reads.
 * test-covers/ holds small copies: boat, apricots and city are made by Sasha; three-parts and gulf are
 * W. W. Denslow's pictures from 1900, characters is George Gibbs's from 1908, all three free of rights.
 */
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { beforeAll, describe, expect, it } from 'vitest';

import { dominantCoverColour } from './cover-colour.ts';
import { pictureKind, PICTURE_HEIGHT, PICTURE_WIDTH, pngOf, readCoverPicture, smallCopy, type PictureReaders } from './cover-picture.ts';
import { initRaster, Resvg } from './vendor/drawing.js';
import { initWebp, readWebp, type PixelPicture } from './vendor/webp.js';

/** Reads a file of this function. */
function ownFile(path: string): Buffer {
  return readFileSync(join(process.cwd(), 'supabase/functions/link-cards', path));
}

/** The readers, as index.ts makes them. */
const readers: PictureReaders = {
  webp: readWebp,
  svg: async (svg) => {
    const image = new Resvg(svg).render();
    return { data: image.pixels, width: image.width, height: image.height };
  },
};

/** A picture of one color. */
function plainPicture(width: number, height: number, point: [number, number, number, number]): PixelPicture {
  const data = new Uint8Array(width * height * 4);
  for (let at = 0; at < data.length; at += 4) data.set(point, at);
  return { data, width, height };
}

beforeAll(async () => {
  await initRaster(ownFile('vendor/resvg.wasm'));
  await initWebp(ownFile('vendor/webp.wasm'));
});

describe('the color of a writer’s own cover', () => {
  it.each([
    ['boat.webp', 'turquoise'],
    ['apricots.webp', 'coral'],
    ['city.webp', 'lilac'],
    ['three-parts.jpg', 'yellow'],
    ['gulf.webp', 'turquoise'],
    ['characters.png', 'ink'],
  ])('finds the color of %s: %s', async (file, colour) => {
    const picture = await readCoverPicture(ownFile(`test-covers/${file}`), readers);
    expect(picture?.colour).toBe(colour);
  });

  it('gives a black cover ink and a white one sky', () => {
    expect(dominantCoverColour(plainPicture(4, 6, [0, 0, 0, 255]).data)).toBe('ink');
    expect(dominantCoverColour(plainPicture(4, 6, [255, 255, 255, 255]).data)).toBe('sky');
    expect(dominantCoverColour(new Uint8Array())).toBe('ink');
  });
});

describe('a writer’s own cover, ready to draw', () => {
  it('becomes a PNG of 300 × 450, whatever its own shape', async () => {
    const picture = await readCoverPicture(ownFile('test-covers/gulf.webp'), readers);
    const file = Buffer.from(picture?.address.split(',')[1] ?? '', 'base64');
    expect(pictureKind(file)).toBe('png');
    expect([file.readUInt32BE(16), file.readUInt32BE(20)]).toEqual([PICTURE_WIDTH, PICTURE_HEIGHT]);
  });

  it('keeps its points when it is written and read again', async () => {
    const points = plainPicture(300, 450, [17, 216, 198, 255]);
    const address = `data:image/png;base64,${Buffer.from(await pngOf(points)).toString('base64')}`;
    const again = await readers.svg(
      `<svg xmlns="http://www.w3.org/2000/svg" width="300" height="450"><image width="300" height="450" href="${address}"/></svg>`,
    );
    expect([...again.data.slice(0, 4)]).toEqual([17, 216, 198, 255]);
  });

  it('puts a see-through picture on white, so no black shows', () => {
    expect([...smallCopy(plainPicture(10, 10, [0, 0, 0, 0]), 2, 3).data.slice(0, 4)]).toEqual([255, 255, 255, 255]);
  });

  it('refuses a file that is no WebP, JPEG or PNG', async () => {
    expect(await readCoverPicture(new TextEncoder().encode('<svg></svg>'), readers)).toBeNull();
  });
});
