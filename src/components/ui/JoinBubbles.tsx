/**
 * JoinBubbles: the two speech bubbles beside the Join title (boards H01 and H01d, kit `.hjbub`;
 * join layout brief, Robert, 12 Dec 2026, 07:34 UTC; join page fixes, 16:21 to 16:36 UTC).
 *
 * What it draws: a white bubble and a yellow one, each a bold first line and a plain second, in
 * the speech-bubble shape (16 px corners with a 4 px tail corner at the bottom left) with the
 * pop-over shadow, 252 px wide (the board's 220 px of words plus 16 px padding each side). With a
 * plan (useJoinBubblePlacement, from 1360 px when they fit) they float at the planned places
 * over the title's right side and under the lead; without one they sit in a row under the lead
 * line, and under 600 px they stack at full width.
 * Who uses it: JoinHeroWithBubbles. What it calls: nothing.
 */
import type { CSSProperties, RefObject } from 'react';

import { cn } from '@/lib/utils';

import type { BubbleSpot, JoinBubblePlan } from './joinBubblePlan';

/** One bubble: its bold first line and the line under it. */
export interface JoinBubble {
  title: string;
  text: string;
}

/** The bubble's box: in a row (252 px from 600 px, full width below), or floating when planned. */
const bubbleClasses =
  'm-0 flex flex-col rounded-card rounded-bl-tail px-4 py-3 type-body shadow-popover';

/** The width a bubble takes in the row, the same as the board's floating width. */
const rowWidthClasses = 'w-full min-[600px]:w-[252px]';

/**
 * The inline place of a floating bubble.
 *
 * @param spot - the planned place, or undefined in the row
 * @returns the left, top and width, or nothing
 */
function placeStyle(spot: BubbleSpot | undefined): CSSProperties | undefined {
  if (spot === undefined) return undefined;
  return { left: spot.left, top: spot.top, width: spot.width };
}

/**
 * Renders the two bubbles.
 *
 * @param props.bubbles - the white bubble, then the yellow one
 * @param props.plan - where they float, or null to sit in a row
 * @param props.whiteRef - the white bubble's element, for measuring
 * @param props.yellowRef - the yellow bubble's element, for measuring
 * @returns the bubbles
 */
export function JoinBubbles({
  bubbles,
  plan,
  whiteRef,
  yellowRef,
}: {
  bubbles: readonly [JoinBubble, JoinBubble];
  plan: JoinBubblePlan | null;
  whiteRef: RefObject<HTMLParagraphElement | null>;
  yellowRef: RefObject<HTMLParagraphElement | null>;
}) {
  const [white, yellow] = bubbles;
  const isFloating = plan !== null;
  // Floating bubbles leave the normal flow; in the row they wrap, 16 px apart.
  const placeClasses = isFloating ? 'absolute' : rowWidthClasses;
  return (
    <div
      data-join-bubbles={isFloating ? 'floating' : 'row'}
      className={isFloating ? 'contents' : 'flex flex-wrap items-start gap-4'}
    >
      <p
        ref={whiteRef}
        className={cn(bubbleClasses, placeClasses, 'bg-paper text-ink')}
        style={placeStyle(plan?.white)}
      >
        <strong className="font-semibold text-ink-heading">{white.title}</strong>
        {white.text}
      </p>
      <p
        ref={yellowRef}
        className={cn(bubbleClasses, placeClasses, 'bg-card-yellow text-on-card')}
        style={placeStyle(plan?.yellow)}
      >
        <strong className="font-semibold">{yellow.title}</strong>
        {yellow.text}
      </p>
    </div>
  );
}
