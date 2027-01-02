/**
 * Makes a writer's own cover ready for a link card (S1-E18-61): reads the file, makes it as small as the
 * card shows it, finds its color and writes it as a PNG, the kind of picture that the drawing library
 * reads. Covers are kept as WebP, or as JPEG or PNG where a browser can't write WebP
 * (src/features/pictures/lib/preparePicture.ts).
 *
 * Who calls it: index.ts, for worker.ts. What it calls: cover-colour.ts and the two readers that index.ts
 * hands in: vendor/webp.js for WebP and vendor/drawing.js (resvg) for JPEG and PNG.
 * Tested by cover-picture.test.ts.
 */
import { dominantCoverColour } from './cover-colour.ts';
import type { CoverColourName } from './card-look.ts';
import type { PixelPicture } from './vendor/webp.js';

/** The size a card shows a cover at, in pixels: 2:3, as on the site. */
export const PICTURE_WIDTH = 300;
export const PICTURE_HEIGHT = 450;
/** The size of the copy that the color is worked out from. */
const COLOUR_WIDTH = 40;
const COLOUR_HEIGHT = 60;

/** A cover ready to draw. */
export interface CoverPicture {
  /** The picture as a data: address of a PNG. */
  address: string;
  /** The nearest of the twelve cover colors. */
  colour: CoverColourName;
}

/** The two readers. */
export interface PictureReaders {
  /** Reads a WebP file. */
  webp: (bytes: ArrayBuffer) => Promise<PixelPicture>;
  /** Draws an SVG and gives its pixels. It reads the JPEG or PNG inside. */
  svg: (svg: string) => Promise<PixelPicture>;
}

/**
 * The kind of picture, by the first bytes of the file and never by its name.
 *
 * @param bytes - the file
 * @returns webp, jpeg or png, or null for anything else
 */
export function pictureKind(bytes: Uint8Array): 'webp' | 'jpeg' | 'png' | null {
  const text = String.fromCharCode(...bytes.subarray(0, 12));
  if (text.startsWith('RIFF') && text.endsWith('WEBP')) return 'webp';
  if (text.startsWith('\u00ff\u00d8\u00ff')) return 'jpeg';
  if (text.startsWith('\u0089PNG\r\n\u001a\n')) return 'png';
  return null;
}

/** The part of a picture that fills a shape, cut equally at both sides, as object-cover does on the site. */
function filledPart(picture: PixelPicture, width: number, height: number) {
  const scale = Math.min(picture.width / width, picture.height / height);
  const [partWidth, partHeight] = [width * scale, height * scale];
  return { scale, left: (picture.width - partWidth) / 2, top: (picture.height - partHeight) / 2 };
}

/**
 * Makes a picture small: each new point is the average of the points it stands for, on white paper where
 * the picture is see-through.
 *
 * @param picture - the picture
 * @param width - the new width
 * @param height - the new height; the picture is cut to this shape
 * @returns the small picture
 */
export function smallCopy(picture: PixelPicture, width: number, height: number): PixelPicture {
  const { scale, left, top } = filledPart(picture, width, height);
  const data = new Uint8Array(width * height * 4);
  // The old points that one new point stands for, from and to; always at least one.
  const range = (start: number, place: number, limit: number): [number, number] => {
    const from = Math.min(Math.floor(start + place * scale), limit - 1);
    return [from, Math.min(Math.max(Math.floor(start + (place + 1) * scale), from + 1), limit)];
  };
  for (let y = 0; y < height; y += 1) {
    const [fromRow, toRow] = range(top, y, picture.height);
    for (let x = 0; x < width; x += 1) {
      const [fromColumn, toColumn] = range(left, x, picture.width);
      data.set(averagePoint(picture, [fromRow, toRow], [fromColumn, toColumn]), (y * width + x) * 4);
    }
  }
  return { data, width, height };
}

/** The average color of a block of points, on white. */
function averagePoint(picture: PixelPicture, rows: [number, number], columns: [number, number]): [number, number, number, number] {
  let [red, green, blue] = [0, 0, 0];
  for (let row = rows[0]; row < rows[1]; row += 1) {
    for (let column = columns[0]; column < columns[1]; column += 1) {
      const at = (row * picture.width + column) * 4;
      const solid = (picture.data[at + 3] ?? 255) / 255;
      const paper = 255 * (1 - solid);
      red += (picture.data[at] ?? 0) * solid + paper;
      green += (picture.data[at + 1] ?? 0) * solid + paper;
      blue += (picture.data[at + 2] ?? 0) * solid + paper;
    }
  }
  const count = (rows[1] - rows[0]) * (columns[1] - columns[0]);
  return [Math.round(red / count), Math.round(green / count), Math.round(blue / count), 255];
}

/** Bytes as base64, in pieces, because a call takes only so many values at once. */
function base64Of(bytes: Uint8Array): string {
  let text = '';
  for (let at = 0; at < bytes.length; at += 8192) text += String.fromCharCode(...bytes.subarray(at, at + 8192));
  return btoa(text);
}

/** The checksum that a PNG keeps of each of its parts (PNG specification, annex D). */
function checksum(bytes: Uint8Array): number {
  let sum = 0xffffffff;
  for (const byte of bytes) {
    sum ^= byte;
    for (let bit = 0; bit < 8; bit += 1) sum = (sum >>> 1) ^ (sum & 1 ? 0xedb88320 : 0);
  }
  return (sum ^ 0xffffffff) >>> 0;
}

/** One part of a PNG: its length, its name, what it holds and its checksum. */
function pngPart(name: string, content: Uint8Array): Uint8Array {
  const part = new Uint8Array(content.length + 12);
  const view = new DataView(part.buffer);
  view.setUint32(0, content.length);
  part.set(new TextEncoder().encode(name), 4);
  part.set(content, 8);
  view.setUint32(content.length + 8, checksum(part.subarray(4, content.length + 8)));
  return part;
}

/**
 * Writes pixels as a PNG.
 *
 * @param picture - the pixels
 * @returns the file's bytes
 */
export async function pngOf(picture: PixelPicture): Promise<Uint8Array> {
  const { width, height, data } = picture;
  // Step 1: the rows, each with a zero in front ("no filter").
  const rows = new Uint8Array((width * 4 + 1) * height);
  for (let y = 0; y < height; y += 1) rows.set(data.subarray(y * width * 4, (y + 1) * width * 4), y * (width * 4 + 1) + 1);
  // Step 2: pressed together the way PNG asks for; "deflate" is the zlib form.
  const pressed = new Response(new Blob([rows]).stream().pipeThrough(new CompressionStream('deflate')));
  const content = new Uint8Array(await pressed.arrayBuffer());
  // Step 3: the size, 8 bits a color with transparency, the rows and the end.
  const head = new Uint8Array(13);
  const view = new DataView(head.buffer);
  view.setUint32(0, width);
  view.setUint32(4, height);
  head.set([8, 6, 0, 0, 0], 8);
  const signature = new Uint8Array([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
  const parts = [signature, pngPart('IHDR', head), pngPart('IDAT', content), pngPart('IEND', new Uint8Array())];
  return new Uint8Array(await new Blob(parts as BlobPart[]).arrayBuffer());
}

/** Reads a JPEG or PNG at the card's size: resvg draws it, cut to the cover's shape, on white. */
function readWithSvg(bytes: Uint8Array, kind: 'jpeg' | 'png', readers: PictureReaders): Promise<PixelPicture> {
  const size = `width="${PICTURE_WIDTH}" height="${PICTURE_HEIGHT}"`;
  const address = `data:image/${kind};base64,${base64Of(bytes)}`;
  return readers.svg(
    `<svg xmlns="http://www.w3.org/2000/svg" ${size}><rect ${size} fill="#fff"/>`
      + `<image ${size} preserveAspectRatio="xMidYMid slice" href="${address}"/></svg>`,
  );
}

/**
 * Makes a cover ready for a card.
 *
 * @param bytes - the cover's file
 * @param readers - the readers
 * @returns the cover and its color, or null for a file that is no picture we keep
 * @throws Error when a reader can't read the file; the caller then draws the automatic cover
 */
export async function readCoverPicture(bytes: Uint8Array, readers: PictureReaders): Promise<CoverPicture | null> {
  // Step 1: the picture at the card's size.
  const kind = pictureKind(bytes);
  if (kind === null) return null;
  const read = kind === 'webp' ? await readers.webp(new Uint8Array(bytes).buffer) : await readWithSvg(bytes, kind, readers);
  const shown = smallCopy(read, PICTURE_WIDTH, PICTURE_HEIGHT);
  // Step 2: its color, from an even smaller copy.
  const colour = dominantCoverColour(smallCopy(shown, COLOUR_WIDTH, COLOUR_HEIGHT).data);
  // Step 3: the picture as the drawing library takes it.
  return { address: `data:image/png;base64,${base64Of(await pngOf(shown))}`, colour };
}
