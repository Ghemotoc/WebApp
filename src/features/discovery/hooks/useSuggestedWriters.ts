/**
 * useSuggestedWriters: the two lists of the Read page's writers' box (user story 1.4, board A04),
 * worked out in one place (AUDIT-3).
 *
 * Who calls it: ReadWritersBox (to draw the lists) and ReadSideColumn (to know whether the box
 * draws anything, so the row of cards gets the right number of columns).
 * What it calls: useWritersToFollow → writers_to_follow_now() and useRisingWriters →
 * rising_writers(). TanStack Query shares the answers, so the two callers fetch once.
 */
import type { RisingWriter } from '../api/risingWriters';

import { useRisingWriters } from './useRisingWriters';
import { useWritersToFollow } from './useWritersToFollow';

/** How many writers each list shows (board A04 draws three in each). */
const writersPerList = 3;

/** The two lists, already cut to length. */
export interface SuggestedWriters {
  /** "To follow this week": staff's picks, or the week's most followed writers. */
  toFollow: RisingWriter[];
  /** "New and rising", less anyone already in the first list. */
  rising: RisingWriter[];
  /** True when at least one list has somebody, so the box is drawn. */
  hasAny: boolean;
}

/**
 * Reads both lists and keeps anyone from showing twice.
 *
 * @returns the two lists and whether either has somebody
 * Errors: none of its own; a failed read gives an empty list, so the box is simply not drawn.
 */
export function useSuggestedWriters(): SuggestedWriters {
  const toFollow = useWritersToFollow().writers.slice(0, writersPerList);
  const allRising = useRisingWriters().writers;
  // Step 1: New and rising leaves out anyone already in To follow this week.
  const shownHandles = new Set(toFollow.map((writer) => writer.handle));
  const rising = allRising
    .filter((writer) => !shownHandles.has(writer.handle))
    .slice(0, writersPerList);
  // Step 2: the box is drawn only when somebody is in either list.
  return { toFollow, rising, hasAny: toFollow.length > 0 || rising.length > 0 };
}
