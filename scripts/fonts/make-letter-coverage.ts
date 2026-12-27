/**
 * Writes down which letters each PDF font can draw (story S1-E5-31), in
 * src/lib/book-file/pdf/letterCoverage.json.
 *
 * Why a list: a PDF prints an empty box for a letter its font doesn't have, so the maker looks
 * every letter up before it starts and loads only the fonts a book needs.
 * The form is short: ranges of letter numbers in base 36, "w-3p" for 32 to 133, with spaces between.
 * Who calls it: `npm run fonts:letters` after a font file changes; letterCoverage.test.ts fails
 * until the list matches the files. What it calls: fontkit, the font reader pdfmake also uses.
 */
import { readdirSync, readFileSync, writeFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import * as fontkit from 'fontkit';

/** Where the font files are. */
export const fontFolder = path.resolve(import.meta.dirname, '../../src/lib/book-file/pdf/fonts');
/** Where the list goes. */
export const coverageFile = path.resolve(fontFolder, '../letterCoverage.json');

/** The first letter that prints: a space. */
const firstPrintedLetter = 32;

/** One range as text: a single letter, or its first and last. */
function rangeText([first, last]: [number, number]): string {
  return first === last ? first.toString(36) : `${first.toString(36)}-${last.toString(36)}`;
}

/**
 * The letters of one font file as ranges.
 *
 * @param fileName - a file in the font folder
 * @returns the ranges, as they stand in the list
 */
function lettersOf(fileName: string): string {
  const font = fontkit.create(readFileSync(path.join(fontFolder, fileName)));
  if (!('characterSet' in font)) throw new Error(`${fileName} holds more than one font.`);
  const letters = [...new Set(font.characterSet)]
    .filter((letter) => letter >= firstPrintedLetter)
    .sort((one, other) => one - other);
  const ranges: [number, number][] = [];
  for (const letter of letters) {
    const last = ranges.at(-1);
    if (last?.[1] === letter - 1) last[1] = letter;
    else ranges.push([letter, letter]);
  }
  return ranges.map(rangeText).join(' ');
}

/**
 * The whole list, by font name (the file name without ".ttf").
 *
 * @returns the list as it is written to the file
 */
export function letterCoverage(): Record<string, string> {
  const files = readdirSync(fontFolder)
    .filter((name) => name.endsWith('.ttf'))
    .sort();
  return Object.fromEntries(files.map((name) => [name.replace(/\.ttf$/, ''), lettersOf(name)]));
}

// Write the file only when someone runs this script, not when a test imports it.
if (process.argv[1] === fileURLToPath(import.meta.url)) {
  writeFileSync(coverageFile, `${JSON.stringify(letterCoverage(), null, 2)}\n`);
  console.log(`Wrote ${path.relative(process.cwd(), coverageFile)}.`);
}
