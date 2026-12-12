/**
 * Unit tests for joinBubblePlan.ts: where the Join page's speech bubbles float beside the title
 * (boards H01 and H01d; join page fixes, Robert, 12 Dec 2026).
 *
 * Who runs it: `npm test`.
 * What it proves: a bubble keeps the board's place while the title is short enough, moves right
 * to stay clear of a wider line, narrows when it must, gives up floating when nothing fits, and
 * the yellow bubble drops under a lead that runs low. So no bubble ever covers a word.
 */
import { describe, expect, it } from 'vitest';

import {
  gapToTitle,
  gapUnderLead,
  planJoinBubbles,
  rightOfLinesBeside,
  type JoinBubbleInput,
  type TitleLine,
} from './joinBubblePlan';

/** The title's line height (the 88 px title on an 88 px line). */
const lineHeight = 88;

/**
 * Three title lines whose words end where given.
 *
 * @param rights - where each line's words end, top to bottom
 * @returns the measured lines
 */
function titleLines(rights: readonly number[]): TitleLine[] {
  return rights.map((right, index) => ({
    top: index * lineHeight,
    bottom: (index + 1) * lineHeight,
    right,
  }));
}

/**
 * The page's measurements, with the board's places and a two-line bubble 68 px tall.
 *
 * @param changes - what this test changes
 * @returns the plan's input
 */
function input(changes: Partial<JoinBubbleInput>): JoinBubbleInput {
  return {
    board: {
      white: { left: 460, top: 8, width: 252 },
      yellow: { left: 330, top: 392, width: 252 },
    },
    titleLines: titleLines([440, 470, 500]),
    lineHeight,
    leadBottom: 360,
    rightLimit: 728,
    boardMinHeight: 470,
    whiteHeightAt: () => 68,
    yellowHeightAt: () => 68,
    ...changes,
  };
}

describe('planJoinBubbles', () => {
  it('keeps the board’s places when the first line ends before the white bubble', () => {
    const plan = planJoinBubbles(input({}));
    expect(plan).toEqual({
      white: { left: 460, top: 8, width: 252 },
      yellow: { left: 330, top: 392, width: 252 },
      blockMinHeight: 470,
    });
  });

  it('moves the white bubble right to stay clear of a first line that runs past 460 px', () => {
    const plan = planJoinBubbles(input({ titleLines: titleLines([467, 500, 540]) }));
    expect(plan?.white.left).toBe(467 + gapToTitle);
    // It ends before the right limit, so it narrows a little.
    expect((plan?.white.left ?? 0) + (plan?.white.width ?? 0)).toBeLessThanOrEqual(728);
  });

  it('watches the second line too when a narrower bubble grows tall enough to reach it', () => {
    // A bubble narrower than 240 px wraps to four lines (130 px tall) and reaches line 2.
    const plan = planJoinBubbles(
      input({
        titleLines: titleLines([480, 520, 500]),
        whiteHeightAt: (width) => (width < 240 ? 130 : 68),
      }),
    );
    expect(plan?.white.left).toBe(480 + gapToTitle);
    expect(plan?.white.width).toBeGreaterThanOrEqual(240);
  });

  it('stops floating when no bubble 200 px wide fits beside the words', () => {
    // A Romanian first line that fills the whole block: the bubbles sit in a row instead.
    expect(planJoinBubbles(input({ titleLines: titleLines([680, 500, 500]) }))).toBeNull();
  });

  it('drops the yellow bubble under a lead that runs low, and grows the block to hold it', () => {
    const plan = planJoinBubbles(input({ leadBottom: 420 }));
    expect(plan?.yellow.top).toBe(420 + gapUnderLead);
    expect(plan?.blockMinHeight).toBe(420 + gapUnderLead + 68);
  });
});

describe('rightOfLinesBeside', () => {
  it('ignores a line whose letters start below the bubble', () => {
    // The bubble ends at 92 px: line 2's box starts at 88 px but its letters only about 95 px down.
    expect(rightOfLinesBeside(titleLines([440, 600, 600]), lineHeight, 8, 92)).toBe(440);
  });
});
