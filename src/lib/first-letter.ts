/**
 * first-letter: the first letter of a name as a reader of its alphabet sees it (S1-E18-52). In
 * Hindi, Bengali and Thai one letter on the page is often several characters in the text: क्षमा
 * starts with क्ष, and Thai writes the vowel of แก้ว before its consonant. Cutting after the first
 * character left half a letter in the circle.
 *
 * Who calls it: everything that draws the first letter of a name or title (initialsOf,
 * faceLettersOf, DrawnCover, NameCard and the small circles). What it calls: nothing.
 * The apps follow the same rule in FirstLetter.kt; both are tested with the cases in
 * contracts/rule-cases/first-letter.json.
 */

/** Accents, vowel signs and other marks that are drawn on the letter before them. */
const mark = /\p{M}/u;

/** The Thai and Lao vowels that are written before the consonant they belong to. */
const vowelBeforeLetter = /[\u0E40-\u0E44\u0EC0-\u0EC4]/;

/**
 * The signs that join a consonant to the next one in Devanagari, Bengali, Gurmukhi, Gujarati,
 * Odia, Telugu, Kannada and Malayalam. Tamil has the sign too, but draws its letters apart.
 */
const joinsNextLetter = /[\u094D\u09CD\u0A4D\u0ACD\u0B4D\u0C4D\u0CCD\u0D4D]/;

/** The invisible joiner, which holds together Sinhala letters and emoji such as a family. */
const joiner = '\u200D';

/** The invisible sign that keeps two letters apart; it is part of the letter before it. */
const nonJoiner = '\u200C';

/** The skin colours that follow an emoji. */
const skinColour = /[\u{1F3FB}-\u{1F3FF}]/u;

/** Whether a character is drawn with the one before it. */
function isDrawnWithTheOneBefore(next: string): boolean {
  return mark.test(next) || next === joiner || next === nonJoiner || skinColour.test(next);
}

/** Whether a character holds on to the letter after it. */
function holdsTheNext(last: string): boolean {
  return last === joiner || joinsNextLetter.test(last) || vowelBeforeLetter.test(last);
}

/**
 * The first letter of a text, with everything that is drawn with it.
 *
 * @param text - a name, a word or a title
 * @returns the letter as it stands in the text, or "" for an empty text
 */
export function firstLetterOf(text: string): string {
  const characters = Array.from(text.trim());
  let letter = characters[0] ?? '';
  let last = letter;
  for (const next of characters.slice(1)) {
    // A joining sign at the end of a word joins nothing to the space after it.
    const isJoined = holdsTheNext(last) && next.trim() !== '';
    if (!isJoined && !isDrawnWithTheOneBefore(next)) break;
    letter += next;
    last = next;
  }
  return letter;
}
