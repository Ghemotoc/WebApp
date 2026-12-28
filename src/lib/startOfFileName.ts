/**
 * Cuts a file's name so that every system can save the file (stories S1-E5-31 and S1-E17-37).
 *
 * Who calls it: `classicFileName()` for a classic's EPUB or PDF and `atlasPdfFileName()` for the
 * Story Atlas PDF. It calls nothing.
 */

/** Long enough for any title a shelf can show. */
const mostLettersInName = 100;
/**
 * Many systems save no file when its name is over 255 bytes, and a Chinese or Bengali letter takes
 * 3 (found in WebKit, 28 Dec 2026). 200 leaves room for the ending and for a browser's " (1)".
 */
const mostBytesInName = 200;
/** One letter with the marks that belong to it, such as a Bengali letter with its vowel sign. */
const letterWithItsMarks = /\P{Mark}\p{Mark}*/gu;

/** How many bytes a text takes in a file's name. */
function bytesOf(text: string): number {
  return new TextEncoder().encode(text).length;
}

/**
 * The start of a name, cut between two letters and never inside one.
 *
 * @param name - the name, without its ending
 * @param wordsAfter - words that must stay whole after it, such as " Atlas 30 Nov 2026"
 * @returns at most 100 letters of the name, and 200 bytes together with the words after it, with no
 *   space or dot at the end
 */
export function startOfFileName(name: string, wordsAfter = ''): string {
  const letters = (name.match(letterWithItsMarks) ?? []).slice(0, mostLettersInName);
  let start = '';
  let bytes = bytesOf(wordsAfter);
  for (const letter of letters) {
    // Stop before the first letter that no longer fits.
    bytes += bytesOf(letter);
    if (bytes > mostBytesInName) break;
    start += letter;
  }
  // A cut can leave a space or a dot at the end, which Windows refuses.
  return start.replace(/[. ]+$/, '');
}
