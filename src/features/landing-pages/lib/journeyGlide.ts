/**
 * journeyGlide: how the About us journey's line moves (ABOUT-5b and 5e, board v10; Robert, 22 Dec
 * 2026, 20:33 and 20:45 UTC: slower and more fluid, and every stop always opens). The sums only,
 * kept apart from the browser code so they can be tested.
 *
 * The line's goal is 60% of the way down the screen. Its tip follows that goal softly, never
 * faster than 900 px a second, and rests on each dot while that stop's words unfold, so a quick
 * flick still shows stop after stop.
 * Who calls it: hooks/useJourneyGlide.ts. What it calls: nothing.
 */

/**
 * How far down the screen the line's goal sits (board v5.8). "Follow the thread" (CoverWallHero)
 * scrolls the first dot to the same height.
 */
export const journeyTipShare = 0.6;

/** The line's top speed going down, in pixels a second; going back up it may double. */
const topSpeed = 900;

/** Where the line is and what surrounds it, in pixels from the top of the journey. */
export interface JourneyTip {
  /** Where the line's tip is now. */
  tip: number;
  /** Where it is heading. */
  goal: number;
  /** The screen's top edge; the part above it needs no show. */
  screenTop: number;
}

/**
 * Where the line's goal is.
 *
 * @param listTop - the journey's top, in pixels from the top of the screen
 * @param listHeight - the journey's height
 * @param screenHeight - the screen's height
 * @returns the goal, kept inside the journey
 */
export function journeyGoal(listTop: number, listHeight: number, screenHeight: number): number {
  return Math.max(0, Math.min(listHeight, screenHeight * journeyTipShare - listTop));
}

/**
 * The line's tip one frame later.
 *
 * @param place - where the tip, its goal and the screen's top edge are
 * @param seconds - how long the frame took
 * @param isResting - true while the line rests on a dot (it may still go back up)
 * @returns the new tip
 */
export function nextTip(place: JourneyTip, seconds: number, isResting: boolean): number {
  // Step 1: never start above the screen; a jump far down draws only what is in view.
  const tip = Math.max(place.tip, Math.min(place.goal, place.screenTop));
  // Step 2: a soft step towards the goal, slower as it gets close.
  const step = (place.goal - tip) * Math.min(1, seconds * 5);
  // Step 3: hold it to the top speed down, and to twice that back up.
  const furthestDown = isResting ? 0 : topSpeed * seconds;
  return tip + Math.max(-topSpeed * 2 * seconds, Math.min(furthestDown, step));
}

/**
 * How long the line rests on a dot, in milliseconds: long enough to see the words unfold, shorter
 * when the reader is already far ahead.
 *
 * @param behind - how far the dot is behind the line's goal, in pixels
 * @returns the rest
 */
export function restOnDot(behind: number): number {
  return behind > 200 ? 180 : 400;
}
