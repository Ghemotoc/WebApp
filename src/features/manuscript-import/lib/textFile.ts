/**
 * Reads the letters of a .txt or .md file (story S1-E3-31).
 *
 * Who calls it: manuscriptWorker.ts. What it calls: the browser's own TextDecoder.
 */
import { MAXIMUM_TEXT_BYTES } from './importLimits';
import { ManuscriptProblem } from './manuscriptFile';

/**
 * Turns a text file into text. Most files are UTF-8. Files from older Windows programs are not, and
 * reading them as UTF-8 would spoil every letter with an accent.
 *
 * @param bytes - the file
 * @param languageCode - the story's language, which tells the old Windows alphabets apart
 * @returns the text, with every line ending written as one "\n"
 * @throws ManuscriptProblem 'tooLong' over 25 MB
 */
export function readTextFile(bytes: Uint8Array, languageCode: string): string {
  if (bytes.length > MAXIMUM_TEXT_BYTES) throw new ManuscriptProblem('tooLong');
  return decode(bytes, languageCode).replace(/\r\n?/g, '\n');
}

/** Languages whose old Windows files use the Central European alphabet. */
const CENTRAL_EUROPEAN = ['ro', 'ron', 'pl', 'pol', 'cs', 'ces', 'sk', 'slk', 'hu', 'hun'];

/** The text of the file, in the first alphabet that fits. */
function decode(bytes: Uint8Array, languageCode: string): string {
  // Step 1: a file that says which two-byte form it has.
  if (bytes[0] === 0xff && bytes[1] === 0xfe) return new TextDecoder('utf-16le').decode(bytes);
  if (bytes[0] === 0xfe && bytes[1] === 0xff) return new TextDecoder('utf-16be').decode(bytes);
  try {
    // Step 2: UTF-8, strictly, so that a wrong guess is noticed.
    return new TextDecoder('utf-8', { fatal: true }).decode(bytes);
  } catch {
    // Step 3: not UTF-8, so an older Windows file.
    const isCentralEuropean = CENTRAL_EUROPEAN.includes(languageCode);
    const text = new TextDecoder(isCentralEuropean ? 'windows-1250' : 'windows-1252').decode(bytes);
    return ['ro', 'ron'].includes(languageCode) ? withRomanianLetters(text) : text;
  }
}

/** That alphabet only has ş and ţ with a cedilla; Romanian writes them with a comma: ș and ț. */
function withRomanianLetters(text: string): string {
  return text.replace(/ş/g, 'ș').replace(/ţ/g, 'ț').replace(/Ş/g, 'Ș').replace(/Ţ/g, 'Ț');
}
