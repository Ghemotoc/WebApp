/**
 * The emoji font for PDF files: Noto Emoji (SIL Open Font License 1.1, src/lib/pdf/fonts/OFL.txt),
 * a black-and-white emoji font. Roboto, the PDF's text font, has no emoji, so without it a
 * writer's 🌙 printed as an empty box (tester feedback, 29 Nov 2026; Robert agreed the same day).
 * The font file is part of this module, which loadPdfMake() imports only when someone makes a PDF,
 * so no other page downloads it.
 * Who calls it: loadPdfMake(). What it calls: nothing; the font file arrives inlined by Vite.
 */
import { EMOJI_FONT } from './emojiFontName';
import emojiFontDataUrl from './fonts/NotoEmoji-Regular.ttf?inline';

/** The file name the font has inside pdfmake's own file store. */
const EMOJI_FONT_FILE = 'NotoEmoji-Regular.ttf';

/**
 * The emoji font as pdfmake wants it: its file (base64) and the family that points to it. The font
 * has one style, so bold and italic emoji use the same file.
 *
 * @returns the file to add to pdfmake's store and the font family to add to its fonts
 * @throws when the inlined file isn't a base64 data address (a broken build)
 */
export function emojiFontForPdfMake() {
  // Step 1: Vite inlines the file as "data:font/ttf;base64,…"; pdfmake wants only the base64.
  const comma = emojiFontDataUrl.indexOf(',');
  if (!emojiFontDataUrl.startsWith('data:') || comma === -1) {
    throw new Error('The emoji font for PDF files is missing from the build.');
  }
  const base64 = emojiFontDataUrl.slice(comma + 1);
  // Step 2: one file for every style.
  const family = {
    normal: EMOJI_FONT_FILE,
    bold: EMOJI_FONT_FILE,
    italics: EMOJI_FONT_FILE,
    bolditalics: EMOJI_FONT_FILE,
  };
  return { files: { [EMOJI_FONT_FILE]: base64 }, fonts: { [EMOJI_FONT]: family } };
}
