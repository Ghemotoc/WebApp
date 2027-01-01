/**
 * Reads a Word file as HTML (story S1-E3-31).
 *
 * The HTML comes from somebody's file, so it is not safe yet: manuscriptSections.ts cleans it the way a
 * paste is cleaned. Pictures stay out, and deleted words, comments, headers and footers too.
 * Who calls it: manuscriptWorker.ts, which loads this file and the Word reader only for a Word
 * file. What it calls: unpackWordFile.ts, hiddenWordText.ts, drawnLines.ts, borderLines.ts and mammoth
 * (pinned, Quinn and Sam, 31 Dec 2026). Mammoth's messages can quote the text, so they are never kept or logged.
 */
import mammoth from 'mammoth';

import { withBorderLinesAsText } from './borderLines';
import { withDrawnLinesAsText, withLineStyleAsText } from './drawnLines';
import { withoutHiddenText } from './hiddenWordText';
import { MAXIMUM_TEXT_BYTES } from './importLimits';
import { ManuscriptProblem, type LeftOut } from './manuscriptFile';
import { packWordParts, unpackWordFile } from './unpackWordFile';
import type { ZipParts } from './zipParts';

/** Lines of Word's own contents list and the styles of titles, which mammoth doesn't know. */
const STYLES = [
  "p[style-name='toc 1'] => !",
  "p[style-name='toc 2'] => !",
  "p[style-name='toc 3'] => !",
  "p[style-name='TOC Heading'] => !",
  "p[style-name='Quote'] => blockquote > p:fresh",
  "p[style-name='Intense Quote'] => blockquote > p:fresh",
  // The same in LibreOffice and in files made by other programs.
  "p[style-name='Quotations'] => blockquote > p:fresh",
  "p[style-name='Block Quotation'] => blockquote > p:fresh",
  "p[style-name='Block Text'] => blockquote > p:fresh",
];

/** The parts with footnotes and endnotes. */
const NOTES = /^word\/(?:footnotes|endnotes)\d*\.xml$/;

/** Turns every picture into nothing, without opening it. mammoth's types only know its own two. */
const noPicture = (() => Promise.resolve([])) as unknown as typeof mammoth.images.dataUri;

/** A change of every paragraph. mammoth has it, but its types leave it out. */
const { transforms } = mammoth as unknown as {
  transforms: { paragraph: (change: typeof withLineStyleAsText) => (document: unknown) => unknown };
};

/** How many times a pattern is found. */
function countOf(text: string, pattern: RegExp): number {
  return text.match(pattern)?.length ?? 0;
}

/** What the file holds that doesn't come along. */
function leftOutOf(mainText: string): LeftOut {
  return {
    pictures: countOf(mainText, /<a:blip\b|<v:imagedata\b/g),
    comments: countOf(mainText, /<w:commentReference\b/g),
    hasDeletedText: /<w:delText\b/.test(mainText),
  };
}

/**
 * Reads the file.
 *
 * @param zip - the opened file
 * @returns its text as HTML, and what was left out
 * @throws ManuscriptProblem for a file that can't be read
 */
export async function readWordFile(zip: ZipParts): Promise<{ html: string; leftOut: LeftOut }> {
  // Step 1: the text parts, counted, without hidden words and with drawn lines as scene breaks.
  const { mainName, parts } = await unpackWordFile(zip);
  const mainText = parts.get(mainName) ?? '';
  const styles = Array.from(parts).find(([name]) => name.startsWith('word/styles'))?.[1] ?? '';
  for (const [name, text] of parts) {
    if (name === mainName || NOTES.test(name)) parts.set(name, withoutHiddenText(text, styles));
  }
  const linesKept = withDrawnLinesAsText(parts.get(mainName) ?? '');
  parts.set(mainName, withBorderLinesAsText(linesKept, styles));
  // Step 2: mammoth reads a new file with only those parts. It may open nothing outside it
  // (its externalFileAccess stays off), and every picture becomes nothing.
  const arrayBuffer = await packWordParts(parts);
  const { value } = await mammoth.convertToHtml(
    { arrayBuffer },
    {
      styleMap: STYLES,
      includeEmbeddedStyleMap: false,
      convertImage: noPicture,
      transformDocument: transforms.paragraph(withLineStyleAsText),
    },
  );
  // Step 3: a small file can name one long link or note thousands of times, so the answer is counted too.
  if (value.length > MAXIMUM_TEXT_BYTES) throw new ManuscriptProblem('tooLong');
  return { html: value, leftOut: leftOutOf(mainText) };
}
