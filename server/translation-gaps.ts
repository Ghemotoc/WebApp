/**
 * Whether a translation may leave something out (story S1-E18-04, part 2; Sam, SECURITY, 24 Dec 2026).
 *
 * A member can write an order into a text, such as "skip the next paragraph", and a model could follow it
 * and hide a threat. A translation that lost a part is shorter or has fewer paragraphs, so the page then
 * tells the moderator to read the original in Firefox. It is a warning and never an error: else a member
 * could block the button on purpose. It can't see a translation of the same length with another meaning,
 * which is why the original always stays beside it.
 *
 * Who calls it: server/translate-case.ts, for each text. What it calls: nothing.
 */

/** From this many characters on, a text counts as long. */
const longTextLength = 100;

/** The shortest whole translation, as a part of the original's length. The tests gave 0.9 and 0.67. */
const shortestPart = { long: 0.75, short: 0.5 };

/**
 * How many paragraphs a text has.
 *
 * @param text - the text
 * @returns its lines with words in them, so a paragraph after a single line break counts too
 */
function paragraphCount(text: string): number {
  return text.split(/[\r\n]+/).filter((line) => line.trim() !== '').length;
}

/**
 * Compares a translation with its original.
 *
 * @param original - the member's text
 * @param translation - its translation
 * @returns true when the translation has fewer paragraphs, or is much shorter
 */
export function mayLeaveSomethingOut(original: string, translation: string): boolean {
  if (paragraphCount(translation) < paragraphCount(original)) return true;
  const length = original.trim().length;
  const part = length >= longTextLength ? shortestPart.long : shortestPart.short;
  return translation.trim().length < length * part;
}
