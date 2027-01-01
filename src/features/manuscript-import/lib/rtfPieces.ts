/**
 * Cuts an RTF file into its smallest pieces, in one pass (story S1-E3-32).
 *
 * RTF is text with three signs: "{" and "}" around a group, and "\" before a command such as \b or
 * \par. Every byte is looked at once, and pictures inside the file are only passed by.
 * Who calls it: rtfText.ts. What it calls: nothing.
 */

/** A piece of the file. */
export type RtfPiece =
  | { kind: 'open' }
  | { kind: 'close' }
  /** A command with its number, or null without one. */
  | { kind: 'word'; word: string; value: number | null }
  /** A letter in the alphabet of its font. */
  | { kind: 'byte'; byte: number; isHex: boolean }
  /** A command of one sign: \~, \*, \-. */
  | { kind: 'sign'; sign: string };

const BACKSLASH = 0x5c;
const OPEN = 0x7b;
const CLOSE = 0x7d;
const MINUS = 0x2d;
const QUOTE = 0x27;
const SPACE = 0x20;
const LINE_FEED = 0x0a;
const RETURN = 0x0d;

/** No command is longer; the rest of a longer one is read as letters. */
const LONGEST_WORD = 32;

/** No number has more digits. */
const LONGEST_NUMBER = 10;

/** Whether a byte is a to z or A to Z. */
function isLetter(byte: number): boolean {
  return (byte >= 0x61 && byte <= 0x7a) || (byte >= 0x41 && byte <= 0x5a);
}

/** Whether a byte is 0 to 9. */
function isDigit(byte: number): boolean {
  return byte >= 0x30 && byte <= 0x39;
}

/** Reads the file from its first byte to its last. */
class RtfCutter {
  private place = 0;

  constructor(private readonly bytes: Uint8Array) {}

  /** The byte here, or -1 at the end. */
  private get here(): number {
    return this.bytes[this.place] ?? -1;
  }

  /** The next piece, or null at the end. */
  next(): RtfPiece | null {
    for (;;) {
      const byte = this.here;
      if (byte === -1) return null;
      this.place += 1;
      if (byte === OPEN) return { kind: 'open' };
      if (byte === CLOSE) return { kind: 'close' };
      if (byte === BACKSLASH) return this.command();
      // Line ends only keep the file's own lines short; they aren't text.
      if (byte !== LINE_FEED && byte !== RETURN && byte !== 0) {
        return { kind: 'byte', byte, isHex: false };
      }
    }
  }

  /** What follows a backslash. */
  private command(): RtfPiece {
    const first = this.here;
    if (isLetter(first)) return this.word();
    this.place += 1;
    if (first === QUOTE) {
      const digits = String.fromCharCode(...this.bytes.subarray(this.place, this.place + 2));
      this.place += 2;
      const byte = /^[\da-f]{2}$/i.test(digits) ? Number.parseInt(digits, 16) : SPACE;
      return { kind: 'byte', byte, isHex: true };
    }
    // A backslash at the end of a line is a new paragraph (TextEdit writes it so).
    if (first === LINE_FEED || first === RETURN) return { kind: 'word', word: 'par', value: null };
    return { kind: 'sign', sign: String.fromCharCode(Math.max(first, 0)) };
  }

  /** The number after a command, or null without one. */
  private number(): number | null {
    const isNegative = this.here === MINUS && isDigit(this.bytes[this.place + 1] ?? -1);
    if (isNegative) this.place += 1;
    let digits = '';
    while (isDigit(this.here) && digits.length < LONGEST_NUMBER) {
      digits += String.fromCharCode(this.here);
      this.place += 1;
    }
    if (digits === '') return null;
    return isNegative ? -Number(digits) : Number(digits);
  }

  /** A command of letters with its number. */
  private word(): RtfPiece {
    let word = '';
    while (isLetter(this.here) && word.length < LONGEST_WORD) {
      word += String.fromCharCode(this.here);
      this.place += 1;
    }
    const value = this.number();
    // One space only ends the command.
    if (this.here === SPACE) this.place += 1;
    // \bin is followed by so many bytes of a picture, which may look like anything.
    if (word === 'bin' && value !== null && value > 0) this.place += value;
    return { kind: 'word', word, value };
  }
}

/**
 * Cuts a file into pieces.
 *
 * @param bytes - the file
 * @yields its pieces in order
 */
export function* rtfPieces(bytes: Uint8Array): Generator<RtfPiece> {
  const cutter = new RtfCutter(bytes);
  for (let piece = cutter.next(); piece !== null; piece = cutter.next()) yield piece;
}
