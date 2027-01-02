/**
 * Writes an SVG path so that Android 8 draws it right (S1-E16-39).
 *
 * Who calls it: app-icons.ts and app-forum-looks.ts, for every shape they write into Kotlin.
 * Why: after a closed outline (`z`), SVG counts a relative move (`m`) from that outline's first
 * point. Android 8 counts it from the last corner instead, so the second book of the Library icon
 * hung out at the bottom. 120 of our icons have such a move. A move to a fixed point (`M`) means
 * the same thing on every version.
 */

/** A point on the icon's grid. */
type Point = { x: number; y: number };

/** Reads the numbers after one command letter; SVG may leave out the space before "-" or ".". */
function numbersOf(text: string): number[] {
  return (text.match(/-?(?:\d+\.?\d*|\.\d+)/g) ?? []).map(Number);
}

/** Rounds away what adding decimals leaves behind, such as 0.30000000000000004. */
function tidy(value: number): number {
  return Math.round(value * 1000) / 1000;
}

/**
 * Replaces every relative move after a closed outline by a move to the same point, written out.
 *
 * @param pathData the `d` of an SVG path.
 * @returns the same drawing; every command but those moves stays as it was.
 * @throws Error when a relative move follows an open line: that one isn't worked out here.
 */
export function fixedMoves(pathData: string): string {
  let start: Point = { x: 0, y: 0 };
  let previous = 'z';
  return pathData.replace(/([a-zA-Z])([^a-zA-Z]*)/g, (command, letter: string, rest: string) => {
    const before = previous.toLowerCase();
    previous = letter;
    if (letter !== 'M' && letter !== 'm') return command;

    const [x = 0, y = 0, ...linePoints] = numbersOf(rest);
    // Step 1: a move to a fixed point stays, and the next relative one counts from it.
    if (letter === 'M') {
      start = { x, y };
      return command;
    }
    // Step 2: a relative move counts from the first point of the outline that was just closed.
    if (before !== 'z') throw new Error(`A relative move follows an open line in "${pathData}".`);
    start = { x: tidy(start.x + x), y: tidy(start.y + y) };
    // Step 3: pairs after the first are lines in SVG, relative ones after a relative move.
    const lines = linePoints.length > 0 ? `l${linePoints.join(',')}` : '';
    return `M${start.x},${start.y}${lines}`;
  });
}
