/**
 * writtenInBoxes: the words a writer typed in a recipe's or a how-to guide's boxes (S1-E3-30).
 *
 * The chapter's own text (recipeMarkdown.ts, howToMarkdown.ts) also holds the headings the site
 * adds, such as "Ingredients", so the first word typed would count as three or four. The writing
 * timer counts only what the writer wrote.
 * Who calls it: ChapterEditorPage, for the writing timer. What it calls: nothing.
 */

/** The parts of the fields that are picked or measured, or name a picture: not written words. */
const notWritten = new Set(['unit', 'difficulty', 'allergens', 'diet', 'picture']);

/**
 * Joins every written text in the fields, one to a line.
 *
 * @param fields - the boxes as they are saved, or a part of them
 * @returns the text, empty when nothing is written
 */
export function writtenInBoxes(fields: unknown): string {
  if (typeof fields === 'string') return fields;
  if (typeof fields !== 'object' || fields === null) return '';
  // A list and a row work the same way: each of their parts is read in turn.
  return Object.entries(fields)
    .filter(([name]) => !notWritten.has(name))
    .map(([, part]) => writtenInBoxes(part))
    .filter((text) => text !== '')
    .join('\n');
}
