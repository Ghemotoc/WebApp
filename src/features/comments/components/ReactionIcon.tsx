/**
 * ReactionIcon: one of the six reactions to a comment (story S1-E6-02), from Phosphor since S1-E16-63.
 *
 * "Wow" is our own drawing, because Phosphor has no surprised face (DESIGN, 1 Jan 2027). The apps read
 * its path from this file (scripts/contracts/app-icons.ts), so `wowPath` keeps its name.
 * The interface shows no emoji (the story's note). Hidden from screen readers: the button around the
 * icon carries the reaction's name.
 * Who uses it: CommentReactions. What it calls: PhosphorIcon.
 */
import { PhosphorIcon } from '@/components/icons/PhosphorIcon';
import { reactionDrawings } from '@/components/icons/phosphor/reactionDrawings';

import type { ReactionKind } from '../api/reactions';

/** The drawing of each reaction that Phosphor has. */
const drawings = {
  heart: reactionDrawings.reactionHeart,
  fire: reactionDrawings.reactionFire,
  laugh: reactionDrawings.reactionLaugh,
  sad: reactionDrawings.reactionSad,
  star: reactionDrawings.reactionStar,
} as const;

/** The surprised face, as lines on a grid of 24: the head, the open mouth and the eyes. */
const wowPath =
  'M22 12a10 10 0 1 1-20 0 10 10 0 1 1 20 0M14 15.5a2 2 0 1 1-4 0 2 2 0 1 1 4 0M9 9h.01M15 9h.01';

/**
 * Draws one reaction in the current text color.
 *
 * @param props.kind - which reaction
 * @param props.size - width and height in pixels: 16 on a chip, 18 in the picker (the board)
 * @returns the SVG element
 */
export function ReactionIcon({ kind, size }: { kind: ReactionKind; size: 16 | 18 }) {
  if (kind !== 'wow') return <PhosphorIcon drawing={drawings[kind]} size={size} />;
  return (
    <svg
      width={size}
      height={size}
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      // As thick as Phosphor's bold lines beside it: 24 on a grid of 256 is 2.25 on a grid of 24.
      strokeWidth="2.25"
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
      focusable="false"
    >
      <path d={wowPath} />
    </svg>
  );
}
