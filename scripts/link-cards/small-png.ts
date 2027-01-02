/**
 * Writes a flat drawing as a small PNG file (S1-E18-65). The link pictures have few colors, so a list of
 * the colors and one number for each point takes a third of the room, and not one point changes.
 *
 * Who calls it: draw-page-pictures.ts. What it calls: Node's zlib.
 */
import { crc32, deflateSync } from 'node:zlib';

/** A PNG holds at most this many colors in a list. */
const MOST_LISTED_COLOURS = 256;

/** One part of a PNG file: its length, its name, its bytes and their check number. */
function part(name: string, bytes: Uint8Array): Buffer {
  const named = Buffer.concat([Buffer.from(name, 'latin1'), bytes]);
  const length = Buffer.alloc(4);
  length.writeUInt32BE(bytes.length);
  const check = Buffer.alloc(4);
  check.writeUInt32BE(crc32(named));
  return Buffer.concat([length, named, check]);
}

/**
 * Lists the colors of a picture and numbers its points.
 *
 * @param pixels - four numbers a point: red, green, blue and how solid it is (always fully here)
 * @returns the colors as red, green and blue, and each point's number; null for too many colors
 */
function numberedColours(pixels: Uint8Array): { colours: number[]; points: Uint8Array } | null {
  const numbers = new Map<number, number>();
  const colours: number[] = [];
  const points = new Uint8Array(pixels.length / 4);
  for (let at = 0; at < points.length; at += 1) {
    const [red = 0, green = 0, blue = 0] = pixels.subarray(at * 4, at * 4 + 3);
    const colour = red * 65536 + green * 256 + blue;
    let number = numbers.get(colour);
    if (number === undefined) {
      if (numbers.size === MOST_LISTED_COLOURS) return null;
      number = numbers.size;
      numbers.set(colour, number);
      colours.push(red, green, blue);
    }
    points[at] = number;
  }
  return { colours, points };
}

/**
 * Turns points into a PNG file.
 *
 * @param picture - the points, four numbers each, and the size
 * @returns the file's bytes
 */
export function smallPng(picture: { pixels: Uint8Array; width: number; height: number }): Buffer {
  const { pixels, width, height } = picture;
  const listed = numberedColours(pixels);
  // Step 1: one byte a point with a list of colors, or three bytes a point without one.
  const points = listed?.points ?? pixels.filter((_, index) => index % 4 !== 3);
  const rowLength = listed === null ? width * 3 : width;
  const rows = Buffer.alloc((rowLength + 1) * height);
  for (let row = 0; row < height; row += 1) {
    rows.set(points.subarray(row * rowLength, (row + 1) * rowLength), row * (rowLength + 1) + 1);
  }
  // Step 2: the head of the file: the size, eight bits, and whether the colors are in a list.
  const head = Buffer.alloc(13);
  head.writeUInt32BE(width, 0);
  head.writeUInt32BE(height, 4);
  head.set([8, listed === null ? 2 : 3, 0, 0, 0], 8);
  const colourList = listed === null ? [] : [part('PLTE', Uint8Array.from(listed.colours))];
  const start = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
  const end = part('IEND', new Uint8Array());
  return Buffer.concat([
    start,
    part('IHDR', head),
    ...colourList,
    part('IDAT', deflateSync(rows, { level: 9 })),
    end,
  ]);
}
