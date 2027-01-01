/**
 * How a guide's blocks are laid out: the page chooses from the length of the words, and staff choose
 * nothing (story S1-E11-126; handoff "New writing guide page", part "Layout for longer content",
 * Sasha, 28 Dec 2026). The letters counted are those of the language on the page, so a German line
 * in time may stand up where the English one lies flat. Nothing is ever cut.
 *
 * Who calls it: the components in components/blocks. What it calls: nothing.
 */
import type { GuideBlock, GuideTimePoint } from '@/schemas/guideBlocks';

/** The most letters of a text that still lets a block lie side by side. */
const longest = { timeLine: 60, sceneInTwo: 700, sceneInThree: 120, rowInTwo: 160 } as const;

/** One card of the scenes block, and one row of a filled card. */
export type GuideSceneCard = Extract<GuideBlock, { type: 'scenes' }>['cards'][number];
export type GuideCardRow = Extract<GuideBlock, { type: 'filledCard' }>['rows'][number];

/**
 * Whether a line in time lies flat: 2 to 4 points with short lines. On a phone it always stands up.
 *
 * @param points - its points
 * @returns true for a flat line
 */
export function isLineFlat(points: readonly GuideTimePoint[]): boolean {
  const hasFewPoints = points.length >= 2 && points.length <= 4;
  return hasFewPoints && points.every(({ line }) => line.length <= longest.timeLine);
}

/**
 * How many scene cards stand in a row.
 *
 * @param cards - the cards
 * @returns 1 when a scene is long, or one of three is; 3 for three short ones; otherwise 2
 */
export function sceneColumns(cards: readonly Pick<GuideSceneCard, 'scene'>[]): 1 | 2 | 3 {
  const longestScene = Math.max(0, ...cards.map(({ scene }) => scene.length));
  if (longestScene > longest.sceneInTwo) return 1;
  if (cards.length !== 3) return 2;
  return longestScene <= longest.sceneInThree ? 3 : 1;
}

/**
 * Whether a filled card shows its rows two by two: every text is short and none holds a list.
 *
 * @param rows - the rows
 * @returns false when each row takes the full width
 */
export function areRowsInPairs(rows: readonly Pick<GuideCardRow, 'text'>[]): boolean {
  return rows.every(({ text }) => text.length <= longest.rowInTwo && !/^\s*[-*+]\s/m.test(text));
}

/**
 * Whether a card explains something around its scene.
 *
 * @param card - the card
 * @returns true when it has more than a title, a scene and a source
 */
export function hasExplanation(card: GuideSceneCard): boolean {
  const points = card.timePoints ?? [];
  return [card.lineBefore, card.crossedOutLine].some((line) => line) || points.length > 0;
}
