/**
 * joinBubblePlan: where the Join page's two speech bubbles float beside the big title, worked out
 * from what the browser measured (boards H01 and H01d, canvas V78; join page fixes, Robert,
 * 12 Dec 2026, 16:21 to 16:36 UTC: "the first bubble overlaps the end of 'Read more.'").
 *
 * Why it measures instead of using the board's numbers alone: the board puts the white bubble at
 * 460 px, which only clears "Read more." in the board's own rendering of the font. The live font
 * draws the line a few pixels wider, and the Romanian title wraps differently, so fixed numbers
 * let the bubble sit on the words. The rule is: start from the board's place, move right just
 * enough to stay 8 px clear of every title line beside the bubble, narrow the bubble if it must
 * (never under 200 px), and give up floating (the bubbles then sit in a row under the lead, as
 * below 1360 px) when even that doesn't fit. The yellow bubble keeps the board's place unless the
 * lead runs lower, and then sits 16 px under it. So a bubble never covers a word, at any width.
 * Who calls it: useJoinBubblePlacement, with the measurements it takes in the browser.
 * What it calls: nothing (plain arithmetic, tested in joinBubblePlan.test.ts).
 */

/** A bubble's place inside the left block, in pixels from its top left corner. */
export interface BubbleSpot {
  left: number;
  top: number;
  width: number;
}

/** One line of the title, measured inside the left block. */
export interface TitleLine {
  /** The top and bottom of the line box (the line height). */
  top: number;
  bottom: number;
  /** Where the line's words end on the right. */
  right: number;
}

/** What the plan needs from the page. */
export interface JoinBubbleInput {
  /** The board's places for the white and the yellow bubble (H01d: 460/8/252 and 330/392/252). */
  board: { white: BubbleSpot; yellow: BubbleSpot };
  /** The title's lines, top to bottom. */
  titleLines: readonly TitleLine[];
  /** The title's line height, to tell how much of a line box its letters fill. */
  lineHeight: number;
  /** The bottom of the lead line under the title. */
  leadBottom: number;
  /** The furthest right a bubble may reach (the block's width plus most of the gap to the card). */
  rightLimit: number;
  /** The board's least height for the block (H01d: 470 px). */
  boardMinHeight: number;
  /** How tall each bubble is at a given width (the browser lays its words out to tell). */
  whiteHeightAt: (width: number) => number;
  yellowHeightAt: (width: number) => number;
}

/** Where both bubbles go, and how tall the block must be to hold them. */
export interface JoinBubblePlan {
  white: BubbleSpot;
  yellow: BubbleSpot;
  blockMinHeight: number;
}

/** The space kept between a bubble and the title's words (a spacing step). */
export const gapToTitle = 8;

/** The space between the lead line and the yellow bubble when the lead runs low. */
export const gapUnderLead = 16;

/** The narrowest a bubble may become before it stops floating. */
export const narrowestBubble = 200;

/** How much a bubble narrows on each try. */
const narrowingStep = 4;

/**
 * The empty strip above a line's tallest letters, as a share of the line height: with the 88 px
 * title on an 88 px line, capitals and tall letters start about 10 px down, so a bubble whose
 * bottom stops above that hasn't reached the line's words.
 */
const emptyShareAboveLetters = 0.08;

/**
 * Where the words of the lines beside a bubble end, so the bubble can start after them.
 *
 * @param lines - the title's lines
 * @param lineHeight - the title's line height
 * @param top - the bubble's top
 * @param bottom - the bubble's bottom
 * @returns the furthest right any of those lines reaches, or 0 when none is beside it
 */
export function rightOfLinesBeside(
  lines: readonly TitleLine[],
  lineHeight: number,
  top: number,
  bottom: number,
): number {
  let furthest = 0;
  for (const line of lines) {
    // A line is beside the bubble when its letters (not just its empty top strip) meet it.
    const lettersTop = line.top + lineHeight * emptyShareAboveLetters;
    const meets = lettersTop < bottom && line.bottom > top;
    if (meets) furthest = Math.max(furthest, line.right);
  }
  return furthest;
}

/**
 * Places the white bubble: the widest it can be, from the board's width down to 200 px, that
 * starts clear of the title and ends before the right limit.
 *
 * @param input - the page's measurements
 * @returns the white bubble's place, or null when no width fits
 */
export function placeWhiteBubble(input: JoinBubbleInput): BubbleSpot | null {
  const { board, titleLines, lineHeight, rightLimit } = input;
  const top = board.white.top;
  for (let width = board.white.width; width >= narrowestBubble; width -= narrowingStep) {
    // Step 1: how tall the bubble is at this width, so we know which lines sit beside it.
    const bottom = top + input.whiteHeightAt(width);
    // Step 2: start at the board's place, or just after the words beside it if they reach further.
    const wordsEnd = rightOfLinesBeside(titleLines, lineHeight, top, bottom);
    const left = Math.max(board.white.left, wordsEnd + gapToTitle);
    // Step 3: it fits when it ends before the right limit.
    if (left + width <= rightLimit) return { left, top, width };
  }
  return null;
}

/**
 * Plans both bubbles.
 *
 * @param input - the page's measurements
 * @returns the plan, or null when the bubbles should sit in a row under the lead instead
 */
export function planJoinBubbles(input: JoinBubbleInput): JoinBubblePlan | null {
  // Step 1: the white bubble beside the first line, clear of the words.
  const white = placeWhiteBubble(input);
  if (white === null) return null;
  // Step 2: the yellow bubble at the board's place, or under the lead when the lead runs lower.
  const yellowWidth = Math.min(
    input.board.yellow.width,
    input.rightLimit - input.board.yellow.left,
  );
  if (yellowWidth < narrowestBubble) return null;
  const yellowTop = Math.max(input.board.yellow.top, input.leadBottom + gapUnderLead);
  const yellow = { left: input.board.yellow.left, top: yellowTop, width: yellowWidth };
  // Step 3: the block grows to hold the yellow bubble, which floats outside the normal flow.
  const yellowBottom = yellowTop + input.yellowHeightAt(yellowWidth);
  return { white, yellow, blockMinHeight: Math.max(input.boardMinHeight, yellowBottom) };
}
