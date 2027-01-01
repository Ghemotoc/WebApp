/**
 * Reads the letters of a .txt, .md or .html file (stories S1-E3-31 and S1-E3-32).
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
 * @param isWebPage - true for a web page, which can name its own alphabet
 * @returns the text, with every line ending written as one "\n"
 * @throws ManuscriptProblem 'tooLong' over 25 MB
 */
export function readTextFile(bytes: Uint8Array, languageCode: string, isWebPage = false): string {
  if (bytes.length > MAXIMUM_TEXT_BYTES) throw new ManuscriptProblem('tooLong');
  return decode(bytes, languageCode, isWebPage ? alphabetOfPage(bytes) : '').replace(
    /\r\n?/g,
    '\n',
  );
}

/** Languages whose old Windows files use the Central European alphabet. */
const CENTRAL_EUROPEAN = ['ro', 'ron', 'pl', 'pol', 'cs', 'ces', 'sk', 'slk', 'hu', 'hun'];

/** The alphabet a web page names near its start (charset=…), or ''. */
function alphabetOfPage(bytes: Uint8Array): string {
  const start = new TextDecoder('windows-1252').decode(bytes.subarray(0, 4_096));
  return /\bcharset\s*=\s*["']?\s*([\w-]{1,40})/i.exec(start)?.[1] ?? '';
}

/** A decoder for a named alphabet, or null when the browser doesn't know it. */
function decoderNamed(name: string): TextDecoder | null {
  try {
    return name === '' ? null : new TextDecoder(name);
  } catch {
    return null;
  }
}

/** The text of the file, in the first alphabet that fits. */
function decode(bytes: Uint8Array, languageCode: string, pageAlphabet: string): string {
  // Step 1: a file that says which two-byte form it has.
  if (bytes[0] === 0xff && bytes[1] === 0xfe) return new TextDecoder('utf-16le').decode(bytes);
  if (bytes[0] === 0xfe && bytes[1] === 0xff) return new TextDecoder('utf-16be').decode(bytes);
  try {
    // Step 2: UTF-8, strictly, so that a wrong guess is noticed.
    return new TextDecoder('utf-8', { fatal: true }).decode(bytes);
  } catch {
    // Step 3: not UTF-8, so the alphabet a web page names, or else an older Windows file.
    const named = decoderNamed(pageAlphabet);
    if (named !== null && named.encoding !== 'utf-8') return named.decode(bytes);
    const isCentralEuropean = CENTRAL_EUROPEAN.includes(languageCode);
    const text = new TextDecoder(isCentralEuropean ? 'windows-1250' : 'windows-1252').decode(bytes);
    return ['ro', 'ron'].includes(languageCode) ? withRomanianLetters(text) : text;
  }
}

/** That alphabet only has ş and ţ with a cedilla; Romanian writes them with a comma: ș and ț. */
function withRomanianLetters(text: string): string {
  return text.replace(/ş/g, 'ș').replace(/ţ/g, 'ț').replace(/Ş/g, 'Ș').replace(/Ţ/g, 'Ț');
}
