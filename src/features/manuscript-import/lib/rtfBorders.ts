/**
 * Reads the borders of a paragraph in an RTF file (follow-up of story S1-E3-32).
 *
 * "\brdrb\brdrs\brdrw15" means: the border at the bottom, single, 15 wide. First comes the side, and
 * the commands after it say how it looks. Tables and pages have borders with the same looks.
 * Who calls it: rtfText.ts. What it calls: nothing.
 */
import type { BorderSide, ParagraphBorders } from './paragraphBorders';
import type { RtfGroup } from './rtfGroups';

/** The sides that a command names. */
const SIDE_COMMANDS = new Map<string, readonly BorderSide[]>([
  ['brdrt', ['top']],
  ['brdrb', ['bottom']],
  ['brdrl', ['left']],
  ['brdrr', ['right']],
  ['box', ['top', 'bottom', 'left', 'right']],
]);

/** Borders of a row, a cell, a page, some letters, or between paragraphs: none of ours. */
const OTHER_BORDER = /^(?:(?:tr|cl|pg|ts)brdr|chbrdr$|brdrbtw$|brdrbar$)/;

/** What a look is made of besides its kind: its width, color, distance and effects. */
const BORDER_DETAIL = /^(?:brdrw|brdrcf|brsp|brdrframe|brdrsh|brdrart)$/;

/** Writes the same look on some sides. */
function withLook(borders: ParagraphBorders, sides: readonly BorderSide[], look: string) {
  return { ...borders, ...Object.fromEntries(sides.map((side) => [side, look])) };
}

/**
 * Reads a command about borders.
 *
 * @param group - the open group, which remembers the side that was named last
 * @param word - the command
 * @param value - its number
 * @returns false for a command that says nothing about borders
 */
export function readBorder(group: RtfGroup, word: string, value: number): boolean {
  const sides = SIDE_COMMANDS.get(word);
  if (sides !== undefined) group.borderSides = sides;
  else if (OTHER_BORDER.test(word)) group.borderSides = [];
  else if (BORDER_DETAIL.test(word)) addDetail(group, `${word}${value}`);
  else if (word.startsWith('brdr')) {
    const isNone = word === 'brdrnone' || word === 'brdrnil';
    group.borders = withLook(group.borders, group.borderSides, isNone ? '' : word);
  } else return false;
  return true;
}

/** Adds a detail to the look, so two lines count as one only when they look the same. */
function addDetail(group: RtfGroup, detail: string) {
  const [side] = group.borderSides;
  const look = side === undefined ? '' : group.borders[side];
  // Without a kind there is no line to describe. No real look is longer than this.
  if (look === '' || look.length > 100) return;
  group.borders = withLook(group.borders, group.borderSides, `${look} ${detail}`);
}
