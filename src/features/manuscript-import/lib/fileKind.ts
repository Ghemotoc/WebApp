/**
 * Finds out what a chosen file really is, from its content and not only its name (stories S1-E3-31 and S1-E3-32;
 * Sam's point 6: a renamed file must not get through).
 *
 * Who calls it: manuscriptWorker.ts. What it calls: nothing.
 */
import { ManuscriptProblem } from './manuscriptFile';

/** The kinds the import reads. Word, OpenDocument and EPUB files are zip files: zipKind.ts says which. */
export type ManuscriptKind = 'pdf' | 'zip' | 'rtf' | 'webPage' | 'markdown' | 'plain';

/** The first bytes of every zip file; .docx, .odt and .epub are zip files. */
const ZIP_START = [0x50, 0x4b, 0x03, 0x04];

/** The first bytes of an old Word file (.doc) and of a Word file with a password. */
const OLD_OFFICE_START = [0xd0, 0xcf, 0x11, 0xe0];

/** The first letters of every RTF file: {\rtf */
const RTF_START = [0x7b, 0x5c, 0x72, 0x74, 0x66];

/** The first letters of every PDF file: %PDF- */
const PDF_START = [0x25, 0x50, 0x44, 0x46, 0x2d];

/** How much of a file is searched for a zero byte, which no text has. */
const SEARCHED_BYTES = 64 * 1024;

/** Whether the file starts with these bytes. */
function startsWith(bytes: Uint8Array, start: number[]): boolean {
  return start.every((byte, index) => bytes[index] === byte);
}

/** Whether an old Office file holds the part that only a file with a password has. */
function hasPassword(bytes: Uint8Array): boolean {
  // Names in these files are written with two bytes a letter.
  const name = Array.from('EncryptedPackage').flatMap((letter) => [letter.charCodeAt(0), 0]);
  for (let place = bytes.indexOf(name[0] ?? 0); place !== -1;) {
    if (name.every((byte, index) => bytes[place + index] === byte)) return true;
    place = bytes.indexOf(name[0] ?? 0, place + 1);
  }
  return false;
}

/** Whether the file starts with the mark of two-byte text, which may hold zero bytes. */
function isTwoByteText(bytes: Uint8Array): boolean {
  return startsWith(bytes, [0xff, 0xfe]) || startsWith(bytes, [0xfe, 0xff]);
}

/**
 * The ending of a file's name.
 *
 * @param fileName - the name as the computer gives it
 * @returns the ending in small letters with its dot (".docx"), or '' without one
 */
export function fileEnding(fileName: string): string {
  return /\.[a-z0-9]{1,10}$/i.exec(fileName)?.[0].toLowerCase() ?? '';
}

/** The endings of the text files we read. */
const TEXT_KINDS: Partial<Record<string, ManuscriptKind>> = {
  '.md': 'markdown',
  '.markdown': 'markdown',
  '.txt': 'plain',
  '.html': 'webPage',
  '.htm': 'webPage',
  '.xhtml': 'webPage',
};

/** The endings of our other kinds. */
const OTHER_ENDINGS = new Set(['.docx', '.odt', '.rtf', '.epub', '.pdf', '']);

/** How a web page starts when its name says something else, as in a story saved as ".doc". */
const PAGE_START = /^\s*(?:<\?xml[^>]*>\s*)?<(?:!doctype html|html)\b/i;

/** Which kind of text a file is, or undefined when it isn't text that we know. */
function textKind(bytes: Uint8Array, ending: string): ManuscriptKind | undefined {
  // A zero byte means a program or a picture with a text file's name.
  const isText = isTwoByteText(bytes) || !bytes.subarray(0, SEARCHED_BYTES).includes(0);
  if (!isText) return undefined;
  const isPage = PAGE_START.test(new TextDecoder().decode(bytes.subarray(0, 500)));
  return TEXT_KINDS[ending] ?? (isPage ? 'webPage' : undefined);
}

/**
 * Which kind of manuscript a file is.
 *
 * @param bytes - the file
 * @param ending - the ending of its name, from fileEnding()
 * @returns the kind to read it as
 * @throws ManuscriptProblem 'password', 'kind' or 'unknown'
 */
export function manuscriptKind(bytes: Uint8Array, ending: string): ManuscriptKind {
  // Step 1: the files that say what they are. Zip files are told apart once they are opened.
  if (startsWith(bytes, PDF_START)) return 'pdf';
  if (startsWith(bytes, ZIP_START)) return 'zip';
  if (startsWith(bytes, RTF_START)) return 'rtf';
  if (startsWith(bytes, OLD_OFFICE_START)) {
    throw new ManuscriptProblem(hasPassword(bytes) ? 'password' : 'kind');
  }
  // Step 2: text, by its name or its first words.
  const kind = textKind(bytes, ending);
  if (kind !== undefined) return kind;
  // Step 3: a name that promises one of our kinds but holds something else says nothing useful.
  const hasOurEnding = TEXT_KINDS[ending] !== undefined || OTHER_ENDINGS.has(ending);
  throw new ManuscriptProblem(hasOurEnding ? 'unknown' : 'kind');
}
