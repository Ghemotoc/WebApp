/**
 * The signs of a text as the card's fonts can draw them, so that no empty box stands in a link
 * picture (S1-E5-56, Oscar, 1 Jan 2027).
 *
 * Books bring signs that the fonts in fonts/ don't hold: an invisible joiner before a dash, a hyphen
 * that doesn't break, a double dash. The drawing library draws an empty box for each of them.
 *
 * Who calls it: worker.ts (drawableSigns) before a card is drawn; cards.ts and opening-line.ts
 * (fontsHold). What it calls: the letter tables in font-widths.ts.
 * The database finds the cards that were drawn before this rule with the same signs:
 * link_card_has_rare_signs().
 */
import { FONT_WIDTHS } from './font-widths.ts';

/** Signs the fonts lack, each with the sign that reads the same. */
const SAME_READING: readonly (readonly [RegExp, string])[] = [
  // Spaces of another width, and the two separators that Unicode has for lines and paragraphs.
  [/[\u2000-\u200A\u2028\u2029\u202F\u205F\u3000]/gu, ' '],
  // The hyphen, the hyphen that doesn't break and the dash as wide as a digit.
  [/[\u2010-\u2012]/gu, '-'],
  // The bar that some books print before speech, and the two long dashes.
  [/\u2015/gu, '—'],
  [/\u2E3A/gu, '——'],
  [/\u2E3B/gu, '———'],
  // Opening quotation marks in their older shapes.
  [/\u201B/gu, '‘'],
  [/\u201F/gu, '“'],
];

/** Two or three letters that old books print as one sign, such as "ﬁ". */
const JOINED_LETTERS = /[\uFB00-\uFB06]/gu;

/** Signs that show nothing by themselves: joiners, marks for the direction of text and the like. */
const INVISIBLE = /\p{Cf}/gu;

/**
 * Every letter and sign at least one font holds, by code point. The drawing library looks in the
 * other fonts when the first one lacks a sign, so one font is enough. The italic font doesn't count: it
 * only sets the end of some titles, and its extra signs would be missing everywhere else.
 */
const heldSigns: ReadonlySet<number> = new Set(
  Object.entries(FONT_WIDTHS)
    .filter(([font]) => font !== 'literata-600-italic')
    .flatMap(([, table]) => table.ranges.flatMap(([start, widths]) => widths.map((_, offset) => start + offset))),
);

/**
 * Takes invisible signs out of a text and writes the signs the fonts lack with ones that read the
 * same. Words, line breaks and accents stay as they are.
 *
 * @param text - the text, also a whole card's details as JSON
 * @returns the text for the drawing; a sign without a twin stays, and fontsHold() tells
 */
export function drawableSigns(text: string): string {
  // Step 1: an accent that is written as a second sign joins its letter, because the fonts hold them as one.
  const joined = text.normalize('NFC').replace(INVISIBLE, '');
  // Step 2: letters that are printed as one sign ("ﬁ") become the letters they stand for.
  const apart = joined.replace(JOINED_LETTERS, (letters) => letters.normalize('NFKC'));
  // Step 3: each sign the fonts lack becomes the one that reads the same.
  return SAME_READING.reduce((words, [sign, twin]) => words.replace(sign, twin), apart);
}

/**
 * Whether the card's fonts hold every sign of a text. Spaces and line breaks are never drawn.
 *
 * @param text - the words
 * @returns false when a sign would be drawn as an empty box
 */
export function fontsHold(text: string): boolean {
  return [...text].every((sign) => /\s/u.test(sign) || heldSigns.has(sign.codePointAt(0) ?? 0));
}
