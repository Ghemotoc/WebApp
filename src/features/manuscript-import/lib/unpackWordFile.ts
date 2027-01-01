/**
 * Unpacks the text parts of a Word file, counting as it goes (story S1-E3-31; Sam's points 2 to 5).
 *
 * A .docx is a zip file, and a zip file can lie about its size. So each part is counted while it is
 * unpacked, and the work stops at the limit. Only the parts with text are opened: the document, its
 * styles, lists, notes and links. Pictures, macros and zips inside the zip are never unpacked. The
 * Word reader then gets a new zip file that holds only the counted parts, so nothing in the file
 * can lead it to another one.
 * Who calls it: readWordFile.ts. What it calls: jszip.
 */
import JSZip from 'jszip';

import { MAXIMUM_PARTS, MAXIMUM_TEXT_BYTES } from './importLimits';
import { ManuscriptProblem } from './manuscriptFile';

/** The list of links at the front of the file, which names the main text. */
const FRONT_LINKS = '_rels/.rels';

/** The only parts that are ever opened beside the main text. */
const TEXT_PARTS =
  /^(\[Content_Types\]\.xml|_rels\/\.rels|word\/(styles|numbering|footnotes|endnotes)\d*\.xml|word\/_rels\/(document\d*|footnotes\d*|endnotes\d*)\.xml\.rels)$/;

/** The main text of a Word file, as Word, Google Docs, LibreOffice and Pages name it. */
const MAIN_TEXT = /^word\/document\d*\.xml$/;

/** The text parts of a Word file. */
export interface WordParts {
  /** The name of the main text's part. */
  mainName: string;
  /** Every opened part by its name. */
  parts: Map<string, string>;
}

/**
 * Unpacks one part and counts its bytes while they come out.
 *
 * @param file - the part
 * @param bytesLeft - how many bytes the whole file may still give
 * @returns the part's bytes
 */
function unpackPart(file: JSZip.JSZipObject, bytesLeft: number): Promise<Uint8Array> {
  return new Promise((resolve, reject) => {
    const pieces: Uint8Array[] = [];
    let size = 0;
    // jszip's own stream; its types leave it out.
    const stream = (
      file as unknown as { internalStream: (type: string) => PartStream }
    ).internalStream('uint8array');
    stream.on('data', (piece) => {
      size += piece.length;
      if (size > bytesLeft) {
        stream.pause();
        reject(new ManuscriptProblem('tooLong'));
        return;
      }
      pieces.push(piece);
    });
    stream.on('error', () => reject(new ManuscriptProblem('broken')));
    stream.on('end', () => resolve(joinPieces(pieces, size)));
    stream.resume();
  });
}

/** What jszip's stream offers. */
interface PartStream {
  on(event: 'data', listener: (piece: Uint8Array) => void): PartStream;
  on(event: 'error' | 'end', listener: () => void): PartStream;
  pause(): PartStream;
  resume(): PartStream;
}

/** Puts the pieces of a part behind each other. */
function joinPieces(pieces: Uint8Array[], size: number): Uint8Array {
  const whole = new Uint8Array(size);
  let place = 0;
  for (const piece of pieces) {
    whole.set(piece, place);
    place += piece.length;
  }
  return whole;
}

/**
 * The text of a part. Word never defines its own entities, so a part that does is refused; so is one
 * that isn't UTF-8, because the check can't read it.
 */
function partText(bytes: Uint8Array): string {
  const text = new TextDecoder('utf-8', { fatal: true }).decode(bytes);
  if (/<!(DOCTYPE|ENTITY)/i.test(text)) throw new ManuscriptProblem('broken');
  return text;
}

/** Opens the zip file; a locked one gets its own message. */
async function openZip(bytes: Uint8Array): Promise<JSZip> {
  try {
    return await JSZip.loadAsync(bytes);
  } catch (error) {
    const isLocked = error instanceof Error && /encrypted/i.test(error.message);
    throw new ManuscriptProblem(isLocked ? 'password' : 'broken');
  }
}

/** The name of the main text, read from the links at the front of the file. */
function mainTextName(frontLinks: string): string {
  const link = (frontLinks.match(/<Relationship\b[^>]*>/g) ?? []).find((tag) =>
    /Type="[^"]*\/officeDocument"/.test(tag),
  );
  const name = /Target="\/?([^"]*)"/.exec(link ?? '')?.[1] ?? '';
  // A main text in any other place, such as among the pictures, is not a Word file we open.
  if (!MAIN_TEXT.test(name)) throw new ManuscriptProblem('broken');
  return name;
}

/** Opens the parts with text one after another, with one count for all of them. */
async function openTextParts(zip: JSZip): Promise<Map<string, string>> {
  const parts = new Map<string, string>();
  let bytesLeft = MAXIMUM_TEXT_BYTES;
  for (const name of Object.keys(zip.files)) {
    const file = zip.file(name);
    if (file === null || !(TEXT_PARTS.test(name) || MAIN_TEXT.test(name))) continue;
    const part = await unpackPart(file, bytesLeft);
    bytesLeft -= part.length;
    parts.set(name, partText(part));
  }
  return parts;
}

/**
 * Unpacks a Word file's text parts.
 *
 * @param bytes - the file
 * @returns the parts
 * @throws ManuscriptProblem 'kind' for another zip file or a Word file with macros, 'password',
 *   'broken' or 'tooLong'
 */
export async function unpackWordFile(bytes: Uint8Array): Promise<WordParts> {
  // Step 1: how many parts there are, before any is opened.
  const zip = await openZip(bytes);
  const names = Object.keys(zip.files);
  if (names.length > MAXIMUM_PARTS) throw new ManuscriptProblem('tooLong');
  if (!names.includes('[Content_Types].xml')) throw new ManuscriptProblem('kind');
  // Step 2: open the parts with text.
  const parts = await openTextParts(zip);
  // Step 3: which part is the main text. A spreadsheet or slides have none, and a file with macros
  // is another kind.
  const kinds = parts.get('[Content_Types].xml') ?? '';
  if (!kinds.includes('wordprocessingml.document.main')) throw new ManuscriptProblem('kind');
  const mainName = mainTextName(parts.get(FRONT_LINKS) ?? '');
  if (!parts.has(mainName)) throw new ManuscriptProblem('broken');
  return { mainName, parts };
}

/**
 * Packs the opened parts into a new Word file for the Word reader.
 *
 * @param parts - the parts, after hidden text was taken out
 * @returns the new file
 */
export function packWordParts(parts: Map<string, string>): Promise<ArrayBuffer> {
  const zip = new JSZip();
  for (const [name, text] of parts) zip.file(name, text);
  return zip.generateAsync({ type: 'arraybuffer', compression: 'STORE' });
}
