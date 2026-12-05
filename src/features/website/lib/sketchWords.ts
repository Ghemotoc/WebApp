/**
 * sketchWords: the word count under the landing page's small editor (NEWLOOK-3b; board A02, "a
 * word count"). Kept apart from the component so it can be tested on its own.
 * Who calls it: LandingWriteSketch. It calls nothing.
 */

/**
 * Counts the words typed: runs of characters separated by spaces or line breaks.
 *
 * @param text - the story text
 * @returns how many words it holds, 0 for empty or blank text
 */
export function countSketchWords(text: string): number {
  const trimmed = text.trim();
  return trimmed === '' ? 0 : trimmed.split(/\s+/).length;
}
