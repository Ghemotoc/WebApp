/**
 * useJoinBubblePlacement: measures the Join page's title, lead line and speech bubbles in the
 * browser and asks joinBubblePlan where the bubbles may float (boards H01 and H01d; join page
 * fixes, Robert, 12 Dec 2026).
 *
 * When it floats them: only from 1360 px, where the 680 px left block and the 480 px card fit side
 * by side (the brief), and only when planJoinBubbles finds places that cover no word. Otherwise it
 * answers null and the bubbles sit in a row under the lead line. It measures again when the block
 * changes size, when the fonts finish loading, when the window crosses 1360 px and when the words
 * change (the language menu).
 * Who calls it: JoinHeroWithBubbles. What it calls: planJoinBubbles.
 */
import { type RefObject, useLayoutEffect, useState } from 'react';

import {
  type BubbleSpot,
  type JoinBubblePlan,
  planJoinBubbles,
  type TitleLine,
} from './joinBubblePlan';

/** The elements the hook measures. */
export interface JoinBubbleElements {
  block: RefObject<HTMLDivElement | null>;
  title: RefObject<HTMLHeadingElement | null>;
  lead: RefObject<HTMLParagraphElement | null>;
  white: RefObject<HTMLParagraphElement | null>;
  yellow: RefObject<HTMLParagraphElement | null>;
}

/** The board's places and the block's least height (H01d, canvas V78). */
export interface JoinBubbleBoard {
  white: BubbleSpot;
  yellow: BubbleSpot;
  minHeight: number;
}

/** From this window width the bubbles may float (the 680 px block and the 480 px card fit). */
const floatingQuery = '(min-width: 1360px)';

/**
 * How far right of the block a bubble may reach: the board's own bubble passes the 680 px block by
 * 32 px; this allows 48 px, which still leaves 16 px of the 64 px gap before the card.
 */
const reachPastBlock = 48;

/**
 * How tall a bubble is at a given width: sets the width for a moment, reads the height and puts
 * the width back, all before the browser paints, so nothing flickers.
 *
 * @param bubble - the bubble's element
 * @returns a function from a width to the bubble's height there
 */
function heightAtWidth(bubble: HTMLElement): (width: number) => number {
  return (width) => {
    const before = bubble.style.width;
    bubble.style.width = `${width}px`;
    const height = bubble.offsetHeight;
    bubble.style.width = before;
    return height;
  };
}

/**
 * The title's lines as the browser broke them, measured from the block's top left corner.
 *
 * @param title - the h1
 * @param lineHeight - the h1's line height in pixels
 * @param blockBox - the block's box on the screen
 * @returns one entry for each line, top to bottom
 */
function measureTitleLines(title: HTMLElement, lineHeight: number, blockBox: DOMRect): TitleLine[] {
  const blockTop = blockBox.top;
  const blockLeft = blockBox.left;
  const range = document.createRange();
  range.selectNodeContents(title);
  const lines = new Map<number, TitleLine>();
  for (const rect of Array.from(range.getClientRects())) {
    if (rect.width === 0) continue;
    // Each word box is taller than the line; its middle is the line's middle.
    const middle = Math.round(rect.top + rect.height / 2 - blockTop);
    const line = lines.get(middle) ?? {
      top: middle - lineHeight / 2,
      bottom: middle + lineHeight / 2,
      right: 0,
    };
    line.right = Math.max(line.right, rect.right - blockLeft);
    lines.set(middle, line);
  }
  return [...lines.values()].sort((first, second) => first.top - second.top);
}

/**
 * Takes the measurements and plans the bubbles.
 *
 * @param elements - the measured elements
 * @param board - the board's places
 * @returns the plan, or null when the bubbles should sit in a row
 */
function measureAndPlan(
  elements: JoinBubbleElements,
  board: JoinBubbleBoard,
): JoinBubblePlan | null {
  const block = elements.block.current;
  const title = elements.title.current;
  const lead = elements.lead.current;
  const white = elements.white.current;
  const yellow = elements.yellow.current;
  if (block === null || title === null || lead === null || white === null || yellow === null)
    return null;
  // Browsers without line measuring (the unit tests' jsdom) keep the bubbles in a row.
  if (typeof document.createRange !== 'function') return null;
  // A line height the browser can't give in pixels ("normal") can't be planned around either.
  const lineHeight = Number.parseFloat(getComputedStyle(title).lineHeight);
  if (!Number.isFinite(lineHeight)) return null;
  const blockBox = block.getBoundingClientRect();
  return planJoinBubbles({
    board,
    titleLines: measureTitleLines(title, lineHeight, blockBox),
    lineHeight,
    leadBottom: lead.getBoundingClientRect().bottom - blockBox.top,
    rightLimit: block.offsetWidth + reachPastBlock,
    boardMinHeight: board.minHeight,
    whiteHeightAt: heightAtWidth(white),
    yellowHeightAt: heightAtWidth(yellow),
  });
}

/**
 * Whether two plans place everything the same, so an unchanged plan doesn't redraw the page.
 *
 * @returns true when they match
 */
function samePlan(first: JoinBubblePlan | null, second: JoinBubblePlan | null): boolean {
  return JSON.stringify(first) === JSON.stringify(second);
}

/**
 * Plans the bubbles and keeps the plan up to date.
 *
 * @param elements - refs to the block, the title, the lead and the two bubbles
 * @param board - the board's places
 * @param wordsKey - changes whenever the words change, so the plan is made again
 * @returns the plan, or null while the bubbles sit in a row
 */
export function useJoinBubblePlacement(
  elements: JoinBubbleElements,
  board: JoinBubbleBoard,
  wordsKey: string,
): JoinBubblePlan | null {
  const [plan, setPlan] = useState<JoinBubblePlan | null>(null);
  useLayoutEffect(() => {
    // Step 1: without these browser features (unit tests), the bubbles stay in a row.
    if (typeof window.matchMedia !== 'function' || typeof ResizeObserver === 'undefined') return;
    const wide = window.matchMedia(floatingQuery);
    let isCurrent = true;
    // Step 2: measure and plan, keeping the old plan when nothing moved.
    function update() {
      if (!isCurrent) return;
      const next = wide.matches ? measureAndPlan(elements, board) : null;
      setPlan((previous) => (samePlan(previous, next) ? previous : next));
    }
    update();
    // Step 3: plan again when the block resizes, the window crosses 1360 px or the fonts arrive.
    const observer = new ResizeObserver(update);
    if (elements.block.current !== null) observer.observe(elements.block.current);
    wide.addEventListener('change', update);
    void document.fonts?.ready.then(update);
    return () => {
      isCurrent = false;
      observer.disconnect();
      wide.removeEventListener('change', update);
    };
  }, [elements, board, wordsKey]);
  return plan;
}
