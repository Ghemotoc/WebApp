/**
 * JoinHeroWithBubbles: the Join page's left column (boards H01 and H01d, canvas V78): the
 * three-line title, the lead line and the two speech bubbles, which float over the title's right
 * side and under the lead without ever covering a word (join page fixes, Robert, 12 Dec 2026,
 * 16:21 to 16:36 UTC).
 *
 * Layout: from 1360 px a 680 px block; the title is 88/88 Literata (type-display-hero-m), 72 px
 * from 1024 px and 48 px on phones; the lead 24 px under it. useJoinBubblePlacement measures the
 * words and places the bubbles from the board's numbers (white 460/8, yellow 330/392, 252 px
 * wide); when they can't float clear of the words, and below 1360 px, they sit in a row under
 * the lead. Under 600 px the block is hidden (kept for screen readers, so the page keeps its h1).
 * Who uses it: SignUpPage (/sign-up and /join/<code>).
 * What it calls: useJoinBubblePlacement, JoinBubbles and the shared class names in joinBandStyles.
 */
import { useMemo, useRef } from 'react';

import { hasWordOf } from '@/lib/long-words';

import { type JoinBubble, JoinBubbles } from './JoinBubbles';
import {
  joinHeroBlockClasses,
  joinHeroLeadClasses,
  joinHeroLongTitleClasses,
  joinHeroTitleSmallerClasses,
} from './joinBandStyles';
import { type JoinBubbleBoard, useJoinBubblePlacement } from './useJoinBubblePlacement';

/**
 * The board's places (H01d, canvas V78; join layout brief): white at left 460, top 8; yellow at
 * left 330, top 392; each 220 px of words, so 252 px with the padding; the block at least 470 px.
 */
const joinBoard: JoinBubbleBoard = {
  white: { left: 460, top: 8, width: 252 },
  yellow: { left: 330, top: 392, width: 252 },
  minHeight: 470,
};

/** What the column takes. */
export interface JoinHeroWithBubblesProps {
  /** The title's lines, each on a line of its own ("Say hi.", "Stay up.", "Read on."). */
  titleLines: readonly string[];
  /** The line under the title. */
  lead: string;
  /** The white bubble, then the yellow one. */
  bubbles: readonly [JoinBubble, JoinBubble];
}

/**
 * Renders the column.
 *
 * @param props - see JoinHeroWithBubblesProps
 * @returns the title, the lead and the bubbles
 */
export function JoinHeroWithBubbles({ titleLines, lead, bubbles }: JoinHeroWithBubblesProps) {
  // Step 1: the elements the placement measures, kept in one stable object.
  const block = useRef<HTMLDivElement>(null);
  const title = useRef<HTMLHeadingElement>(null);
  const leadLine = useRef<HTMLParagraphElement>(null);
  const white = useRef<HTMLParagraphElement>(null);
  const yellow = useRef<HTMLParagraphElement>(null);
  const elements = useMemo(
    () => ({ block, title, lead: leadLine, white, yellow }),
    [block, title, leadLine, white, yellow],
  );
  // Step 2: plan again whenever the words change (the language menu).
  const wordsKey = [
    ...titleLines,
    lead,
    ...bubbles.flatMap((bubble) => [bubble.title, bubble.text]),
  ].join('|');
  const plan = useJoinBubblePlacement(elements, joinBoard, wordsKey);
  // "Trasnocha." is wider at 72 px than the column of a 1024 px window.
  const size = titleLines.some((line) => hasWordOf(line, 9))
    ? joinHeroLongTitleClasses
    : joinHeroTitleSmallerClasses;
  return (
    <div
      ref={block}
      className={joinHeroBlockClasses}
      style={plan === null ? undefined : { minHeight: plan.blockMinHeight }}
    >
      <h1 ref={title} className={`${size} headline-with-accent`}>
        {titleLines.map((line, index) => (
          <span key={`${index}-${line}`}>
            {index > 0 && <br />}
            {/* The last line is raspberry and italic (S1-E20-29). */}
            <span className={index === titleLines.length - 1 ? 'headline-accent' : undefined}>
              {line}
            </span>
          </span>
        ))}
      </h1>
      <p ref={leadLine} className={joinHeroLeadClasses}>
        {lead}
      </p>
      <JoinBubbles bubbles={bubbles} plan={plan} whiteRef={white} yellowRef={yellow} />
    </div>
  );
}
