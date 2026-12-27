/**
 * Makes a book's words ready for the PDF's fonts (story S1-E5-31; Bella's font rules of
 * 26 December 2026).
 *
 * A web browser hides or repairs a few letters that a PDF would print as an empty box: joining
 * marks nobody sees, old one-piece Arabic letters and the signs for a repeated line of music.
 * Who calls it: planForPdf(). What it calls: nothing.
 */

/** Marks that print nothing: line-break hints, direction marks, byte-order marks and look signs. */
const invisibleMarks =
  /[\u00ad\u200b\u200e\u200f\u202a-\u202e\u2060-\u2069\ufeff]|[\ufe00-\ufe0f]/gu;
/** Control letters other than a new line; a tab becomes a space first. */
// eslint-disable-next-line no-control-regex
const controlLetters = /[\u0000-\u0009\u000b-\u001f\u007f-\u009f]/g;
/** Arabic letters in their old one-piece forms; today's fonts join the plain letters themselves. */
const oldArabicForms = /[\ufb50-\ufd3d\ufd50-\ufdfb\ufe70-\ufefc]/g;

/**
 * Cleans one piece of text.
 *
 * @param text - words as the reader shows them
 * @returns the same words, in letters the fonts know
 */
export function cleanPdfText(text: string): string {
  return text
    .replace(/\t/g, ' ')
    .replace(controlLetters, '')
    .replace(invisibleMarks, '')
    .replace(oldArabicForms, (letter) => letter.normalize('NFKC'))
    .replace(/\u{1D106}/gu, '|:')
    .replace(/\u{1D107}/gu, ':|')
    .normalize('NFC');
}
