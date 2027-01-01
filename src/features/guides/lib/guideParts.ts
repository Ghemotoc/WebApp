/**
 * The parts of a guide's visual blocks, its challenge, its example and its top picture, as the staff
 * form draws them (story S1-E11-125): for each one a list of fields, so one set of components draws
 * the six blocks and a writer meets the same field everywhere.
 *
 * Who calls it: components/staff/GuidePartFields.tsx and its neighbours, guideForm.ts (what is saved)
 * and guideTranslation.ts. The same shapes for reading are in src/schemas/guideBlocks.ts, and
 * guideParts.test.ts fails when the two name different fields.
 */
import type { GuideBlock, GuideBlockType } from '@/schemas/guideBlocks';

/** The fields of one block, card, mark or point, by name. */
export type GuidePartValue = Record<string, unknown>;

/** One field in the form. */
export type GuidePart =
  /** A text; `isLong` draws a box of several lines. */
  | { kind: 'words'; name: string; isLong?: boolean }
  /** A number or a tick box that is the same in every language. */
  | { kind: 'setting'; type: 'number' | 'switch'; name: string }
  /** A picture, the same in every language. */
  | { kind: 'picture'; name: string }
  /** A list of plain texts, such as the questions of a checklist. */
  | { kind: 'texts'; name: string }
  /** A list of items with fields of their own; a new block starts with `atStart` of them. */
  | { kind: 'items'; name: string; atStart: number; parts: GuidePart[] };

/** The points of a line in time: the same in a block, in a scene card and in the challenge. */
const timePoints = (atStart: number): GuidePart => ({
  kind: 'items',
  name: 'timePoints',
  atStart,
  parts: [
    { kind: 'words', name: 'title' },
    { kind: 'words', name: 'line', isLong: true },
    { kind: 'setting', type: 'switch', name: 'standsOut' },
  ],
});

/** The marks on a scene: a phrase from it and a note. */
const phraseMarks = (atStart: number): GuidePart => ({
  kind: 'items',
  name: 'marks',
  atStart,
  parts: [
    { kind: 'words', name: 'phrase' },
    { kind: 'words', name: 'note', isLong: true },
  ],
});

/** Where a block stands in its step. */
const afterParagraph: GuidePart = { kind: 'setting', type: 'number', name: 'afterParagraph' };

/** The fields of each block type. */
export const guideBlockParts: Record<GuideBlockType, GuidePart[]> = {
  scenes: [
    afterParagraph,
    { kind: 'words', name: 'question' },
    {
      kind: 'items',
      name: 'cards',
      atStart: 2,
      parts: [
        { kind: 'words', name: 'title' },
        { kind: 'words', name: 'lineBefore' },
        { kind: 'words', name: 'crossedOutLine' },
        { kind: 'words', name: 'scene', isLong: true },
        { kind: 'words', name: 'source' },
        timePoints(0),
        phraseMarks(0),
      ],
    },
  ],
  markedScene: [afterParagraph, { kind: 'words', name: 'scene', isLong: true }, phraseMarks(1)],
  filledCard: [
    afterParagraph,
    { kind: 'words', name: 'name' },
    { kind: 'words', name: 'line' },
    {
      kind: 'items',
      name: 'rows',
      atStart: 2,
      parts: [
        { kind: 'words', name: 'label' },
        { kind: 'words', name: 'text', isLong: true },
        { kind: 'words', name: 'chapter' },
      ],
    },
  ],
  lineInTime: [afterParagraph, timePoints(2)],
  checklist: [afterParagraph, { kind: 'texts', name: 'questions' }],
  pictureWithMarks: [
    afterParagraph,
    { kind: 'picture', name: 'picture' },
    { kind: 'words', name: 'altText', isLong: true },
    { kind: 'words', name: 'caption' },
    {
      kind: 'items',
      name: 'marks',
      atStart: 0,
      parts: [
        { kind: 'setting', type: 'number', name: 'x' },
        { kind: 'setting', type: 'number', name: 'y' },
        { kind: 'words', name: 'title' },
        { kind: 'words', name: 'note', isLong: true },
        { kind: 'words', name: 'source' },
      ],
    },
  ],
};

/** What makes the exercise a challenge, beside its title, text and minutes. */
export const challengeParts: GuidePart[] = [
  { kind: 'words', name: 'limit' },
  { kind: 'texts', name: 'rules' },
  timePoints(0),
  { kind: 'words', name: 'question', isLong: true },
  { kind: 'words', name: 'sample', isLong: true },
  { kind: 'words', name: 'explanation', isLong: true },
];

/** What the example may have beside its title, author, text and link. */
export const exampleExtraParts: GuidePart[] = [
  { kind: 'words', name: 'heading' },
  { kind: 'words', name: 'quote', isLong: true },
  { kind: 'picture', name: 'picture' },
  { kind: 'words', name: 'pictureAlt' },
];

/** The picture beside the guide's title. */
export const topPictureParts: GuidePart[] = [
  { kind: 'picture', name: 'picture' },
  { kind: 'words', name: 'pictureAlt' },
  { kind: 'words', name: 'pictureCaption' },
];

/**
 * An item with nothing written in it yet: its lists hold as many empty items as it needs.
 *
 * @param parts - the item's fields
 * @returns the item; fields without a list are left out until something is typed
 */
export function emptyItemOf(parts: GuidePart[]): GuidePartValue {
  const item: GuidePartValue = {};
  for (const part of parts) {
    if (part.kind === 'texts') item[part.name] = ['', ''];
    if (part.kind === 'items' && part.atStart > 0) {
      item[part.name] = Array.from({ length: part.atStart }, () => emptyItemOf(part.parts));
    }
  }
  return item;
}

/**
 * A new block of one type.
 *
 * @param type - for example "scenes"
 * @returns the block, ready to fill in
 */
export function emptyBlockOf(type: GuideBlockType): GuideBlock {
  return { type, ...emptyItemOf(guideBlockParts[type]) } as unknown as GuideBlock;
}

/** Whether a value is an object with fields. */
export function isPartValue(value: unknown): value is GuidePartValue {
  return typeof value === 'object' && value !== null && !Array.isArray(value);
}

/**
 * The same value without the fields nobody filled in, so an optional field left empty is not saved.
 * The items of a list keep their place, because the database names a problem by it.
 *
 * @param value - a block, a list or one field
 * @returns the value to save; undefined when nothing is left
 */
export function withoutEmptyFields(value: unknown): unknown {
  // Step 1: a list keeps every item; an empty list goes.
  if (Array.isArray(value)) {
    return value.length === 0
      ? undefined
      : value.map((item) => withoutEmptyFields(item) ?? emptyLike(item));
  }
  // Step 2: an object keeps the fields that hold something.
  if (isPartValue(value)) {
    const filled = Object.entries(value)
      .map(([name, field]) => [name, withoutEmptyFields(field)] as const)
      .filter(([, field]) => field !== undefined);
    return filled.length === 0 ? undefined : Object.fromEntries(filled);
  }
  // Step 3: a text, a number or a switch.
  return value === '' || value === null ? undefined : value;
}

/** What stands in a list for an item with nothing in it: an empty text or an object without fields. */
function emptyLike(item: unknown): unknown {
  return typeof item === 'string' ? '' : {};
}

/**
 * What is wrong with a marked phrase: it must stand in its scene exactly once, letter for letter,
 * the same rule as cms_guide_phrase_problems() in the database.
 *
 * @param scene - the scene's text
 * @param phrase - the phrase to mark
 * @returns the problem word, or null when the phrase can be marked (or is still empty)
 */
export function phraseProblemOf(scene: string, phrase: string): string | null {
  if (phrase.trim() === '') return null;
  if (/[*_]/.test(phrase)) return 'phrase_signs';
  const timesFound = scene.split(phrase).length - 1;
  if (timesFound === 0) return 'phrase_not_found';
  return timesFound === 1 ? null : 'phrase_twice';
}
