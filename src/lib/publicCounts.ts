/**
 * publicCounts: when a number is shown to readers (S1-E20-02, story DS-2 of the design review,
 * 31 Dec 2026: "A count shows from the first one, and for forums from five threads on.").
 *
 * A page shows what is there and never a zero. The writer's own pages don't ask here: a writer
 * sees exact numbers, zero included.
 * Who calls it: the story page, the profile, the cards and rows of stories and writers, and
 * Together. It calls nothing.
 */

/** A forum says how many threads and posts it has from this many threads on. */
export const fewestThreadsToCount = 5;

/**
 * Whether readers see a count: from the first one.
 *
 * @param count - the number; null or undefined when it isn't known
 * @returns true when there is at least one
 */
export function hasSome(count: number | null | undefined): count is number {
  return typeof count === 'number' && count > 0;
}

/**
 * Whether a forum says how many threads and posts it has.
 *
 * @param threadCount - the forum's threads
 * @returns true from five threads on
 */
export function forumShowsCounts(threadCount: number): boolean {
  return threadCount >= fewestThreadsToCount;
}
