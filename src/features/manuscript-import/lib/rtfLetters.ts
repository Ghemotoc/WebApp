/**
 * The letters of an RTF file (story S1-E3-32).
 *
 * RTF is older than Unicode. A letter with an accent is often one or two bytes in the alphabet of
 * its font, and some signs are written as words (\emdash).
 * Who calls it: rtfText.ts. What it calls: the browser's own TextDecoder.
 */

/** Signs that RTF writes as a word. */
export const RTF_SIGNS = new Map([
  ['tab', '\t'],
  ['emdash', '—'],
  ['endash', '–'],
  ['emspace', '\u2003'],
  ['enspace', '\u2002'],
  ['qmspace', '\u2005'],
  ['bullet', '•'],
  ['lquote', '‘'],
  ['rquote', '’'],
  ['ldblquote', '“'],
  ['rdblquote', '”'],
  ['zwj', '\u200d'],
  ['zwnj', '\u200c'],
  ['ltrmark', '\u200e'],
  ['rtlmark', '\u200f'],
]);

/** The alphabet that each charset number of a font means. */
const CHARSET_PAGES: Partial<Record<number, number>> = {
  77: 10000,
  128: 932,
  129: 949,
  134: 936,
  136: 950,
  161: 1253,
  162: 1254,
  163: 1258,
  177: 1255,
  178: 1256,
  186: 1257,
  204: 1251,
  222: 874,
  238: 1250,
};

/** The names browsers use for the alphabets that aren't called "windows-" and the number. */
const PAGE_NAMES: Partial<Record<number, string>> = {
  932: 'shift_jis',
  936: 'gbk',
  949: 'euc-kr',
  950: 'big5',
  10000: 'macintosh',
  65001: 'utf-8',
};

/**
 * The alphabet of a font.
 *
 * @param charset - the number after \fcharset
 * @returns the number of its alphabet, or null when the file's own one counts
 */
export function pageOfCharset(charset: number): number | null {
  return CHARSET_PAGES[charset] ?? null;
}

/** Turns bytes into letters, and keeps the decoders it has made. */
export class RtfLetters {
  private readonly decoders = new Map<number, TextDecoder>();

  constructor(private readonly languageCode: string) {}

  /**
   * Reads some bytes.
   *
   * @param bytes - the bytes, in the order of the file
   * @param page - the number of their alphabet
   * @returns the letters
   */
  read(bytes: number[], page: number): string {
    let decoder = this.decoders.get(page);
    if (decoder === undefined) {
      decoder = makeDecoder(page);
      this.decoders.set(page, decoder);
    }
    const letters = decoder.decode(Uint8Array.from(bytes));
    // The old alphabet only has ş and ţ with a cedilla; Romanian writes them with a comma.
    return page === 1250 && ['ro', 'ron'].includes(this.languageCode)
      ? letters.replace(/[şţŞŢ]/g, (letter) => ROMANIAN_LETTERS[letter] ?? letter)
      : letters;
  }
}

/** The right form of the four Romanian letters. */
const ROMANIAN_LETTERS: Partial<Record<string, string>> = { ş: 'ș', ţ: 'ț', Ş: 'Ș', Ţ: 'Ț' };

/** A decoder for an alphabet; one the browser doesn't know is read as the Western one. */
function makeDecoder(page: number): TextDecoder {
  try {
    return new TextDecoder(PAGE_NAMES[page] ?? `windows-${page}`);
  } catch {
    return new TextDecoder('windows-1252');
  }
}
