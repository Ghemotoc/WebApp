/**
 * Loads the PDF library and only the fonts one book needs (story S1-E5-31).
 *
 * Nothing here is downloaded before a reader presses Download and picks PDF. A Romanian novel loads
 * three fonts of about 270 KB each; a Hebrew one adds its own. The fonts are ours, from our own
 * address, like every other file of the site.
 * Who calls it: bookFileToPdf(). What it calls: pdfmake, fontkit (for right-to-left and Thai books)
 * and the font files.
 */
import type { TCreatedPdf, TDocumentDefinitions } from 'pdfmake/interfaces';

import { measurerOf, type MeasureText } from './measuredLines';
import { filesOfFont, fileOfRun, type PdfFontFile, type PdfFontName } from './pdfFonts';

/** The parts of pdfmake used here. */
interface PdfMakeLibrary {
  addFonts: (fonts: Record<string, Record<string, string>>) => void;
  addVirtualFileSystem: (files: Record<string, { data: Uint8Array }>) => void;
  setUrlAccessPolicy: (callback: (url: string) => boolean) => void;
  createPdf: (definition: TDocumentDefinitions) => TCreatedPdf;
}

/** Fetches one font file. The tests read it from the disk instead. */
export type FontLoader = (file: PdfFontFile) => Promise<Uint8Array>;

/** Where the build puts each font file. */
const fontAddresses = import.meta.glob<string>('./fonts/*.ttf', {
  query: '?url',
  import: 'default',
  eager: true,
});

/** Font files fetched before, so a second download doesn't ask for them again. */
const fetchedFonts = new Map<PdfFontFile, Promise<Uint8Array>>();

/** Fetches a font from our own site. */
async function fetchFont(file: PdfFontFile): Promise<Uint8Array> {
  const address = fontAddresses[`./fonts/${file}.ttf`];
  if (address === undefined) throw new Error(`The PDF font ${file} is missing from the build.`);
  const answer = await fetch(address);
  if (!answer.ok) throw new Error(`The PDF font ${file} didn't load.`);
  return new Uint8Array(await answer.arrayBuffer());
}

/** The usual loader: each file once. A failed file is forgotten, so Try again asks for it anew. */
export const loadFontFromSite: FontLoader = (file) => {
  const before = fetchedFonts.get(file);
  if (before !== undefined) return before;
  const loading = fetchFont(file).catch((error: unknown) => {
    fetchedFonts.delete(file);
    throw error;
  });
  fetchedFonts.set(file, loading);
  return loading;
};

/** The font files a book needs, loaded side by side. */
export async function loadFontFiles(
  fonts: PdfFontName[],
  loadFont: FontLoader,
): Promise<Map<PdfFontFile, Uint8Array>> {
  const files = fonts.flatMap(filesOfFont);
  const loaded = await Promise.all(files.map((file) => loadFont(file)));
  return new Map(files.map((file, index) => [file, loaded[index] ?? new Uint8Array()]));
}

/**
 * The function that measures words, for a book whose lines are broken here.
 *
 * @param files - the book's font files
 * @returns the measurer
 */
export async function loadMeasurer(files: Map<PdfFontFile, Uint8Array>): Promise<MeasureText> {
  const fontkit = await import('fontkit');
  const fonts = [...files].map(([file, bytes]) => {
    // fontkit's types ask for Node's Buffer; in the browser it reads any bytes.
    const font = fontkit.create(bytes as Parameters<typeof fontkit.create>[0]);
    if (!('layout' in font)) throw new Error(`The PDF font ${file} holds more than one font.`);
    return [file, font] as const;
  });
  return measurerOf(new Map(fonts));
}

/** A module's default export when the bundler wraps it in one, or the module itself. */
function unwrapModule<Value>(loaded: unknown): Value {
  if (typeof loaded === 'object' && loaded !== null && 'default' in loaded) {
    return (loaded as { default: Value }).default;
  }
  return loaded as Value;
}

/** A family for pdfmake: its four forms, each a file. */
function familyOf(font: PdfFontName): Record<string, string> {
  return {
    normal: fileOfRun(font, false, false),
    bold: fileOfRun(font, true, false),
    italics: fileOfRun(font, false, true),
    bolditalics: fileOfRun(font, true, true),
  };
}

/**
 * Builds the file.
 *
 * @param definition - the pages
 * @param fonts - the font names the pages use
 * @param files - those fonts' files
 * @returns the .pdf file's bytes
 * @throws when the library can't load or can't build the file
 */
export async function buildBookPdf(
  definition: TDocumentDefinitions,
  fonts: PdfFontName[],
  files: Map<PdfFontFile, Uint8Array>,
): Promise<Uint8Array> {
  // Step 1: the library, with this book's fonts and no way to the network.
  const library = unwrapModule<PdfMakeLibrary>(await import('pdfmake/build/pdfmake'));
  library.addVirtualFileSystem(
    Object.fromEntries([...files].map(([file, data]) => [file, { data }])),
  );
  library.addFonts(Object.fromEntries(fonts.map((font) => [font, familyOf(font)])));
  library.setUrlAccessPolicy(() => false);
  // Step 2: the file.
  return new Uint8Array(await library.createPdf(definition).getBuffer());
}
