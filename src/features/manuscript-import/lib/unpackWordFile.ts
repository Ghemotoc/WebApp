/**
 * Takes the text parts out of a Word file (story S1-E3-31; Sam's points 2 to 5).
 *
 * Only the parts with text are opened: the document, its styles, lists, notes and links. Pictures,
 * macros and zips inside the zip are never unpacked. The Word reader then gets a new zip file that
 * holds only the counted parts, so nothing in the file can lead it to another one.
 * Who calls it: readWordFile.ts. What it calls: zipParts.ts and jszip.
 */
import JSZip from 'jszip';

import { ManuscriptProblem } from './manuscriptFile';
import { WORD_CONTENTS } from './zipKind';
import type { ZipParts } from './zipParts';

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

/** Opens the parts with text one after another. Word never writes a DOCTYPE, so one is refused. */
async function openTextParts(zip: ZipParts): Promise<Map<string, string>> {
  const parts = new Map<string, string>();
  for (const name of zip.names) {
    if (!zip.has(name) || !(TEXT_PARTS.test(name) || MAIN_TEXT.test(name))) continue;
    const text = await zip.textOf(name);
    if (/<!DOCTYPE/i.test(text)) throw new ManuscriptProblem('broken');
    parts.set(name, text);
  }
  return parts;
}

/**
 * Unpacks a Word file's text parts.
 *
 * @param zip - the opened file
 * @returns the parts
 * @throws ManuscriptProblem 'kind' for another Office file or a Word file with macros, 'broken' or
 *   'tooLong'
 */
export async function unpackWordFile(zip: ZipParts): Promise<WordParts> {
  // Step 1: open the parts with text.
  const parts = await openTextParts(zip);
  // Step 2: which part is the main text. A spreadsheet or slides have none, and a file with macros
  // is another kind.
  const kinds = parts.get(WORD_CONTENTS) ?? '';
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
