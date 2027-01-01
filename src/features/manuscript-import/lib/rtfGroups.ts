/**
 * What an RTF file's groups hold, and which of them are text (story S1-E3-32).
 *
 * A group is everything between "{" and "}". Its first command says what it is: a picture, a
 * header, the list of fonts. Commands inside a group end with it.
 * Who calls it: rtfText.ts. What it calls: nothing.
 */
import { noBorders, type BorderSide, type ParagraphBorders } from './paragraphBorders';

/** What the words of a group are for. */
export type GroupUse =
  | 'text'
  /** Left out, with everything inside. */
  | 'skip'
  /** A drawing, which is left out except for the text box in it. */
  | 'shape'
  | 'fonts'
  | 'styles'
  /** One style in the list of styles. */
  | 'style'
  /** What a field does, such as HYPERLINK and its address. */
  | 'instruction'
  /** The sign or number in front of a list item. */
  | 'listMark';

/** A field: a link, a contents list, a page number. */
export interface RtfField {
  instruction: string;
}

/** A group while it is open. Every group starts as a copy of the one around it. */
export interface RtfGroup {
  use: GroupUse;
  /** True after "\*": a reader that doesn't know the next command leaves the group out. */
  isOptional: boolean;
  /** What has to happen when it closes. */
  closes: 'note' | 'box' | 'style' | null;
  isBold: boolean;
  isItalic: boolean;
  isHidden: boolean;
  isDeleted: boolean;
  /** The number of the font, which names the alphabet. */
  font: number;
  /** How many letters follow each Unicode letter for older programs. */
  olderLetters: number;
  style: number;
  /** 0 for a Heading 1, or null. */
  outline: number | null;
  listLevel: number;
  /** The borders of the paragraph, and the sides that the next border command is about. */
  borders: ParagraphBorders;
  borderSides: readonly BorderSide[];
  field: RtfField | null;
}

/** The group around the whole file. */
export const firstGroup: RtfGroup = {
  use: 'text',
  isOptional: false,
  closes: null,
  isBold: false,
  isItalic: false,
  isHidden: false,
  isDeleted: false,
  font: -1,
  olderLetters: 1,
  style: 0,
  outline: null,
  listLevel: 0,
  borders: noBorders,
  borderSides: [],
  field: null,
};

/** The commands that say what their group is. Every other group is text, or unknown after "\*". */
export const GROUP_USES = new Map<string, GroupUse>([
  ['fonttbl', 'fonts'],
  ['stylesheet', 'styles'],
  ['fldinst', 'instruction'],
  ['listtext', 'listMark'],
  ['pntext', 'listMark'],
  ['shpinst', 'shape'],
  // The same picture once more, for older programs, comes in nonshppict and shprslt.
  ['nonshppict', 'skip'],
  ['shprslt', 'skip'],
  ['pict', 'skip'],
  ['annotation', 'skip'],
  ['colortbl', 'skip'],
  ['info', 'skip'],
  ['header', 'skip'],
  ['headerl', 'skip'],
  ['headerr', 'skip'],
  ['headerf', 'skip'],
  ['footer', 'skip'],
  ['footerl', 'skip'],
  ['footerr', 'skip'],
  ['footerf', 'skip'],
  ['ftnsep', 'skip'],
  ['ftnsepc', 'skip'],
  ['ftncn', 'skip'],
  ['aftnsep', 'skip'],
  ['aftnsepc', 'skip'],
  ['aftncn', 'skip'],
  ['tc', 'skip'],
  ['xe', 'skip'],
  ['template', 'skip'],
]);

/** Groups that are read as text although "\*" stands before them. */
export const KNOWN_OPTIONAL = new Set(['shppict']);
