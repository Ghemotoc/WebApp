/**
 * Breaks a cover's title and writer into lines and picks their size (story S1-E5-31).
 *
 * The site lets the browser wrap the words on a cover; a canvas can't, so this does the same: lines
 * break on spaces, or after any Chinese or Japanese character. It takes the measuring as a function,
 * so the tests need no canvas.
 * Who calls it: bookCover.ts. What it calls: nothing.
 */

/** Words set on lines at one size. */
export interface CoverLines {
  size: number;
  lines: string[];
}

/** How wide a text is at a size, in the cover's pixels. */
export type MeasureText = (text: string, size: number) => number;

/** The smallest share of the first size a title may take before it stops shrinking. */
const SMALLEST_SHARE = 0.1;

/** The pieces a line can break between, each with the space before it. */
function piecesOf(text: string): string[] {
  return text
    .trim()
    .replace(/\s+/g, ' ')
    .split(/(?= )|(?=[\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}])/u);
}

/**
 * Sets a text on lines of one width.
 *
 * @param text - the title or the name
 * @param width - the line's width
 * @param measure - how wide a text is
 * @returns the lines; a word wider than the line keeps a line of its own
 */
function wrap(text: string, width: number, measure: (line: string) => number): string[] {
  const lines: string[] = [];
  let line = '';
  for (const piece of piecesOf(text)) {
    if (line !== '' && measure(line + piece) > width) {
      lines.push(line);
      line = piece.trimStart();
    } else {
      line += piece;
    }
  }
  return [...lines, line];
}

/**
 * The words at the largest size, from the first one down, at which every line fits the width and
 * the lines fit the height. The full title always shows (docs/definition-of-done.md, covers).
 *
 * @param text - the title or the name
 * @param room - the first size, the line's width, the height for the lines and a line's height
 *   as a multiple of the size
 * @param measure - how wide a text is at a size
 * @returns the size and the lines
 */
export function fitCoverLines(
  text: string,
  room: { size: number; width: number; height: number; lineHeight: number },
  measure: MeasureText,
): CoverLines {
  let size = room.size;
  while (true) {
    const lines = wrap(text, room.width, (line) => measure(line, size));
    const widest = Math.max(...lines.map((line) => measure(line, size)));
    const fits = widest <= room.width && lines.length * size * room.lineHeight <= room.height;
    // The last step is only for a word no cover could hold; it keeps the loop from running on.
    if (fits || size <= room.size * SMALLEST_SHARE) return { size, lines };
    size *= 0.97;
  }
}
