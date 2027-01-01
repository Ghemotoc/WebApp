/**
 * Reads the text of an RTF file (story S1-E3-32). Our own reader: no package is needed (Sam looks at
 * every new package first).
 *
 * TextEdit, WordPad, Scrivener, Word and LibreOffice write these files. Pictures, comments, deleted
 * and hidden words, headers, footers and the author's name stay out. A file can only name fonts and
 * links; nothing in it is opened or run.
 * Who calls it: manuscriptWorker.ts. What it calls: rtfPieces.ts, rtfGroups.ts, rtfBorders.ts,
 * rtfLetters.ts and flatText.ts.
 */
import { FlatText, plainParagraph, type FlatParagraph, type ParagraphKind } from './flatText';
import { ManuscriptProblem, nothingLeftOut, type LeftOut } from './manuscriptFile';
import { hasBorder, noBorders, TITLE_NAME } from './paragraphBorders';
import { readBorder } from './rtfBorders';
import { firstGroup, GROUP_USES, KNOWN_OPTIONAL, type RtfGroup } from './rtfGroups';
import { pageOfCharset, RtfLetters, RTF_SIGNS } from './rtfLetters';
import { rtfPieces, type RtfPiece } from './rtfPieces';
import { escapeHtml } from './xmlPieces';

/** Groups inside groups go no deeper in any real file; a hostile one could fill the memory. */
const DEEPEST_GROUP = 1_000;

/** The Western alphabet, when the file names none. */
const WESTERN_PAGE = 1252;

/** A paragraph style of the file. */
interface RtfStyle {
  number: number;
  name: string;
  outline: number | null;
}

/** The names of quote styles in Word and LibreOffice. */
const QUOTE_NAMES = /^(?:quote|intense quote|quotations|block quotation|block text)$/i;

/** The names of styles for the lines of a contents list. */
const CONTENTS_NAMES = /^(?:toc \d|toc heading|contents \d|contents heading)$/i;

/** Commands that end a paragraph: a line end, and the end of a table's cell. */
const PARAGRAPH_ENDS = new Set(['par', 'cell', 'nestcell', 'row', 'nestrow', 'sect']);

/** A list item's sign when it is a bullet: no letters, or one alone, which a sign font draws. */
const BULLET = /^(?:[^\p{L}\p{N}]*|\p{L})$/u;

/** Commands that change the open group, each with what it does. */
const GROUP_SETTINGS = new Map<string, (group: RtfGroup, value: number) => void>([
  [
    'pard',
    (group) =>
      Object.assign(group, {
        style: 0,
        outline: null,
        listLevel: 0,
        borders: noBorders,
        borderSides: [],
      }),
  ],
  ['s', (group, value) => (group.style = value)],
  ['outlinelevel', (group, value) => (group.outline = value)],
  ['ilvl', (group, value) => (group.listLevel = value)],
  ['f', (group, value) => (group.font = value)],
  ['uc', (group, value) => (group.olderLetters = Math.max(0, value))],
]);

/** Whether a command with an optional number switches something on: \b does, \b0 doesn't. */
function isOn(value: number | null): boolean {
  return value !== 0;
}

/** Reads the pieces of a file one after another. */
class RtfReader {
  readonly text = new FlatText();
  readonly leftOut: LeftOut = { ...nothingLeftOut };
  /** True once the group around the whole file is closed. */
  isFinished = false;
  private group: RtfGroup = { ...firstGroup };
  private readonly outerGroups: RtfGroup[] = [];
  /** Bytes that wait to be read as letters, all with the same look and alphabet. */
  private bytes: number[] = [];
  /** How many letters for older programs still have to be passed by. */
  private lettersToSkip = 0;
  private filePage = WESTERN_PAGE;
  private firstFont = -1;
  private readonly fontPages = new Map<number, number | null>();
  private namedFont = -1;
  private readonly styles = new Map<number, RtfStyle>();
  private style: RtfStyle = { number: 0, name: '', outline: null };
  private paragraph: FlatParagraph | null = null;
  /** Paragraphs that wait until a text box inside them ends. */
  private readonly waiting: (FlatParagraph | null)[] = [];
  private listMark = '';
  /** True when the paragraph before this one has a border. */
  private isUnderBorder = false;
  private note: string | null = null;

  constructor(private readonly letters: RtfLetters) {}

  /** Reads one piece. */
  read(piece: RtfPiece) {
    if (piece.kind === 'byte') {
      this.readByte(piece.byte);
      return;
    }
    if (this.passesBy(piece)) return;
    this.flush();
    if (piece.kind === 'open') this.open();
    else if (piece.kind === 'close') this.close();
    else if (piece.kind === 'sign') this.readSign(piece.sign);
    else this.readWord(piece.word, piece.value);
  }

  /** Keeps a byte until the whole row of them can be read: some letters take two. */
  private readByte(byte: number) {
    if (this.lettersToSkip > 0) this.lettersToSkip -= 1;
    else if (this.group.use !== 'skip' && this.group.use !== 'shape') this.bytes.push(byte);
  }

  /** Whether a command is only a letter for older programs, after a Unicode letter. */
  private passesBy(piece: RtfPiece): boolean {
    if (this.lettersToSkip === 0) return false;
    // A program that forgot those letters goes on with a group or another command.
    const isLetter = piece.kind === 'sign' || (piece.kind === 'word' && RTF_SIGNS.has(piece.word));
    if (!isLetter) {
      this.lettersToSkip = 0;
      return false;
    }
    this.lettersToSkip -= 1;
    return true;
  }

  /** Reads the waiting bytes as letters. */
  private flush() {
    if (this.bytes.length === 0) return;
    const page = this.fontPages.get(this.group.font) ?? this.filePage;
    const words = this.letters.read(this.bytes, page);
    this.bytes = [];
    this.addWords(words);
  }

  /** Puts words where their group says. */
  private addWords(words: string) {
    const { group } = this;
    if (group.use === 'style') this.style.name += words;
    else if (group.use === 'instruction' && group.field !== null) group.field.instruction += words;
    else if (group.use === 'listMark') this.listMark += words;
    else if (group.use === 'text') this.addText(words);
  }

  /** Whether words stay out: hidden, deleted, or a line of a contents list. */
  private isLeftOut(instruction: string): boolean {
    const { isHidden, isDeleted } = this.group;
    if (isDeleted) this.leftOut.hasDeletedText = true;
    return isHidden || isDeleted || /^TOC\b/i.test(instruction);
  }

  /** Adds words of the text itself. */
  private addText(words: string) {
    const { isBold, isItalic } = this.group;
    const instruction = this.group.field?.instruction.trim() ?? '';
    if (this.isLeftOut(instruction)) return;
    const html = escapeHtml(words).replace(/\n/g, '<br>');
    if (this.note !== null) {
      this.note += html.replace(/<br>/g, ' ');
      return;
    }
    this.paragraph ??= this.text.startParagraph(plainParagraph);
    const address = /^HYPERLINK\s+"([^"]*)"/i.exec(instruction)?.[1] ?? '';
    this.text.addWords(this.paragraph, html, { isBold, isItalic, link: escapeHtml(address) });
  }

  /** Starts a group as a copy of the one around it. */
  private open() {
    if (this.outerGroups.length >= DEEPEST_GROUP) throw new ManuscriptProblem('broken');
    this.outerGroups.push(this.group);
    const { use } = this.group;
    this.group = { ...this.group, closes: null, isOptional: false };
    if (use === 'styles') {
      this.group.use = 'style';
      this.group.closes = 'style';
      this.style = { number: 0, name: '', outline: null };
    } else if (use === 'style') this.group.use = 'skip';
  }

  /** Ends a group. */
  private close() {
    const { closes } = this.group;
    if (closes === 'style') this.keepStyle();
    else if (closes === 'note') this.keepNote();
    else if (closes === 'box') {
      this.endParagraph();
      this.paragraph = this.waiting.pop() ?? null;
    }
    const outer = this.outerGroups.pop();
    if (outer === undefined || this.outerGroups.length === 0) this.finish();
    else this.group = outer;
  }

  /** Remembers a paragraph style; its name ends at ";". */
  private keepStyle() {
    this.style.name = this.style.name.split(';')[0]?.trim() ?? '';
    if (this.group.use === 'style') this.styles.set(this.style.number, this.style);
  }

  /** Puts a footnote into its paragraph. */
  private keepNote() {
    this.paragraph ??= this.text.startParagraph(plainParagraph);
    this.text.addNote(this.paragraph, this.note?.trim() ?? '');
    this.note = null;
  }

  /** The file ends here, whatever follows. */
  private finish() {
    this.group.use = 'text';
    this.endParagraph();
    this.isFinished = true;
  }

  /** A command of one sign. */
  private readSign(sign: string) {
    if (sign === '*') this.group.isOptional = true;
    else if (sign === '~') this.addWords('\u00a0');
    else if (sign === '_') this.addWords('\u2011');
    else if (/[{}\\]/.test(sign)) this.addWords(sign);
  }

  /** A command of letters. */
  private readWord(word: string, value: number | null) {
    const wasOptional = this.group.isOptional;
    this.group.isOptional = false;
    if (this.group.use === 'skip') return;
    if (this.startsPart(word, wasOptional) || this.readLetter(word, value ?? 0)) return;
    if (this.group.use === 'fonts') this.readFont(word, value ?? 0);
    else if (this.group.use === 'style') this.readStyle(word, value ?? 0);
    else this.readTextCommand(word, value);
  }

  /** A command in the text itself. */
  private readTextCommand(word: string, value: number | null) {
    if (word === 'par') this.keepEmptyParagraph();
    if (PARAGRAPH_ENDS.has(word)) this.endParagraph();
    else if (!this.readLook(word, value)) this.readSetting(word, value ?? 0);
  }

  /** The first command of a group may say that the group is something else than text. */
  private startsPart(word: string, wasOptional: boolean): boolean {
    if (word === 'shptxt' || word === 'footnote') {
      this.startInside(word);
      return true;
    }
    this.countLeftOut(word);
    if (this.group.use === 'shape') return true;
    if (word === 'field') this.group.field = { instruction: '' };
    const isUnknown = wasOptional && !KNOWN_OPTIONAL.has(word);
    const use = GROUP_USES.get(word) ?? (isUnknown ? 'skip' : undefined);
    if (use === undefined) return false;
    this.group.use = use;
    if (use === 'listMark') this.listMark = '';
    return true;
  }

  /** Counts pictures and comments. */
  private countLeftOut(word: string) {
    if (word === 'pict') this.leftOut.pictures += 1;
    if (word === 'annotation') this.leftOut.comments += 1;
  }

  /** A footnote or a text box: words inside a paragraph that don't belong to it. */
  private startInside(word: 'shptxt' | 'footnote') {
    if (word === 'footnote') {
      this.note = '';
      this.group.closes = 'note';
      return;
    }
    this.group.use = 'text';
    this.group.closes = 'box';
    this.waiting.push(this.paragraph);
    this.paragraph = null;
  }

  /** A sign, a line break, or a letter by its Unicode number. Returns false for other commands. */
  private readLetter(word: string, value: number): boolean {
    const sign = word === 'line' ? '\n' : RTF_SIGNS.get(word);
    if (sign !== undefined) this.addWords(sign);
    else if (word === 'u') {
      this.addWords(String.fromCharCode(value < 0 ? value + 65_536 : value));
      // Letters for older programs follow.
      this.lettersToSkip = this.group.olderLetters;
    } else return false;
    return true;
  }

  /** The list of fonts: only each font's alphabet counts. */
  private readFont(word: string, value: number) {
    if (word === 'f') this.namedFont = value;
    else if (word === 'fcharset') this.fontPages.set(this.namedFont, pageOfCharset(value));
  }

  /** The list of styles. */
  private readStyle(word: string, value: number) {
    if (word === 's') this.style.number = value;
    else if (word === 'outlinelevel') this.style.outline = value;
    // Styles for letters, tables and sections have numbers of their own; only paragraphs count.
    else if (/^(?:cs|ts|ds)$/.test(word)) this.group.use = 'skip';
  }

  /** Commands for the look of the words. Returns false for any other. */
  private readLook(word: string, value: number | null): boolean {
    const { group } = this;
    if (word === 'b') group.isBold = isOn(value);
    else if (word === 'i') group.isItalic = isOn(value);
    else if (word === 'v') group.isHidden = isOn(value);
    else if (word === 'deleted') group.isDeleted = isOn(value);
    else if (word === 'plain') {
      Object.assign(group, { isBold: false, isItalic: false, isHidden: false, isDeleted: false });
      group.font = this.firstFont;
    } else return false;
    return true;
  }

  /** Commands for the paragraph and the alphabet. */
  private readSetting(word: string, value: number) {
    if (word === 'deff') this.firstFont = value;
    else if (word === 'ansicpg') this.filePage = value;
    else if (word === 'mac') this.filePage = 10_000;
    else if (!readBorder(this.group, word, value)) GROUP_SETTINGS.get(word)?.(this.group, value);
  }

  /** An empty paragraph counts when it has a line itself, or stands under one that has. */
  private keepEmptyParagraph() {
    if (this.note !== null || this.group.isHidden || this.group.isDeleted) return;
    const isBordered = hasBorder(this.group.borders);
    if (isBordered || this.isUnderBorder) {
      this.paragraph ??= this.text.startParagraph(plainParagraph);
    }
    this.isUnderBorder = isBordered;
  }

  /** Ends the paragraph: only now it is known what it was. */
  private endParagraph() {
    if (this.note !== null) {
      this.note += ' ';
      return;
    }
    const style = this.styles.get(this.group.style);
    const isSceneBreak = style?.name === 'Horizontal Line';
    if (isSceneBreak) this.paragraph ??= this.text.startParagraph(plainParagraph);
    if (this.paragraph !== null) {
      this.paragraph.kind = this.kindOf(style, isSceneBreak);
      if (CONTENTS_NAMES.test(style?.name ?? '')) {
        this.paragraph.pieces = [];
        this.paragraph.kind = plainParagraph;
      }
    }
    this.paragraph = null;
    this.listMark = '';
  }

  /** What the paragraph was. */
  private kindOf(style: RtfStyle | undefined, isSceneBreak: boolean): ParagraphKind {
    const name = style?.name ?? '';
    const named = Number(/^heading (\d)$/i.exec(name)?.[1] ?? 0);
    const outline = this.group.outline ?? style?.outline ?? 9;
    return {
      headingLevel: outline < 9 ? outline + 1 : named,
      isQuote: QUOTE_NAMES.test(name),
      isSceneBreak,
      // LibreOffice's line style draws its line with a border, which would count twice.
      borders: isSceneBreak ? noBorders : this.bordersIn(name),
      list: this.placeInList(),
    };
  }

  /** The borders of a paragraph in this style; a title's line is decoration. */
  private bordersIn(styleName: string) {
    return TITLE_NAME.test(styleName) ? noBorders : this.group.borders;
  }

  /** Its place in a list, when a sign or a number stands in front of it. */
  private placeInList(): ParagraphKind['list'] {
    const mark = this.listMark.trim();
    if (mark === '') return null;
    return { level: this.group.listLevel + 1, isNumbered: !BULLET.test(mark), startsItem: true };
  }
}

/**
 * Reads the file.
 *
 * @param bytes - the file
 * @param languageCode - the story's language, for the letters of older Romanian files
 * @returns its text as HTML, and what was left out
 * @throws ManuscriptProblem 'broken' for a file that is cut off, 'tooLong'
 */
export function readRtf(
  bytes: Uint8Array,
  languageCode: string,
): { html: string; leftOut: LeftOut } {
  const reader = new RtfReader(new RtfLetters(languageCode));
  for (const piece of rtfPieces(bytes)) {
    reader.read(piece);
    if (reader.isFinished) break;
  }
  if (!reader.isFinished) throw new ManuscriptProblem('broken');
  // A letter that takes two numbers can come with only one of them, which no database keeps.
  const html = reader.text.toHtml().replace(/\p{Surrogate}/gu, '\ufffd');
  return { html, leftOut: reader.leftOut };
}
