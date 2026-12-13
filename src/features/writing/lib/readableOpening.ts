/**
 * readableOpening: the kept sketch's opening as plain words for its card (13 Dec 2026).
 * Who uses it: KeptSketchCard. What it calls: nothing.
 */

/**
 * The opening as a reader sees it. A poem's first stanza holds its lines as Markdown line breaks
 * (two spaces before the new line, as the poem editor stores them; the try-it editor writes a
 * poem the same way since 13 Dec 2026), and italics keep their stars: both come off here, so
 * the quote shows the words line by line, with no Markdown marks.
 *
 * @param opening - my_kept_sketch()'s opening (bold marks and escapes already off)
 * @returns the words, with plain line breaks
 */
export function readableOpening(opening: string): string {
  // Step 1: a Markdown line break (spaces, then a new line) becomes a plain new line.
  const lines = opening.replace(/ +\n/g, '\n');
  // Step 2: italic stars or underscores around words come off, keeping the words.
  return lines.replace(/\*([^*\n]+)\*/g, '$1').replace(/(^|\s)_([^_\n]+)_(?=\s|$)/g, '$1$2');
}
