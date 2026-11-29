/**
 * Turns the blank characters a pasted poem line starts with into the poem's own indent: plain
 * non-breaking spaces, four to a step (tester feedback, 29 Nov 2026: indents made with tabs or
 * em spaces in Scrivener and Word were lost when a poem was pasted; LAYOUTS-4 counts an indent as
 * U+00A0 characters at a line's start, four per step).
 * Who calls it: cleanPastedHtml() (formatted paste) and poemTextToParagraphs() (plain-text paste),
 * both only for a Poem chapter. What it calls: nothing.
 */

/** A non-breaking space: the character LAYOUTS-4 stores a poem's indent in. */
const NON_BREAKING_SPACE = '\u00a0';

/** Every blank character a line may start with: spaces, tabs and the typographic spaces. */
export const LEADING_BLANKS = /^[ \t\u00a0\u2000-\u200a\u202f\u205f\u3000]+/;

/**
 * How many non-breaking spaces one blank character stands for. A tab and an em space are one
 * indent step (four), an en space half a step, any other space one.
 *
 * @param character - one blank character
 * @returns its width in non-breaking spaces
 */
function widthOf(character: string): number {
  if (character === '\t' || character === '\u2003' || character === '\u3000') return 4;
  if (character === '\u2002') return 2;
  return 1;
}

/**
 * The blank characters at the start of a text, as non-breaking spaces.
 *
 * @param text - text that starts a line
 * @returns the same text, its leading blanks replaced by non-breaking spaces of the same width
 */
export function leadingBlanksAsIndent(text: string): string {
  // Step 1: find the run of blanks the line starts with; nothing to do when there is none.
  const leading = LEADING_BLANKS.exec(text)?.[0] ?? '';
  if (leading === '') return text;
  // Step 2: add up the run's width and write it back as non-breaking spaces.
  let width = 0;
  for (const character of leading) width += widthOf(character);
  return NON_BREAKING_SPACE.repeat(width) + text.slice(leading.length);
}
