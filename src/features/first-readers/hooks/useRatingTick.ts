/**
 * useRatingTick: whether the writer has confirmed the chapter's rating (story S1-E3-24).
 *
 * Who calls it: StartSharing and NewVersion in SharedChapter; RatingTick draws the box.
 * What it calls: nothing.
 */
import { useState } from 'react';

/** The box's id, so the focus can move there. */
export const ratingTickId = 'first-readers-rating';

/**
 * Follows the tick.
 *
 * @returns isTicked; setTicked; isMissing, true after a press without it; isConfirmed(), which moves
 *   the focus to the box while it isn't ticked
 */
export function useRatingTick() {
  const [isTicked, setTicked] = useState(false);
  const [wasSentWithout, setSentWithout] = useState(false);

  /** True once ticked; otherwise the box gets the focus and its message. */
  function isConfirmed(): boolean {
    setSentWithout(!isTicked);
    if (!isTicked) document.getElementById(ratingTickId)?.focus();
    return isTicked;
  }

  return { isTicked, setTicked, isMissing: wasSentWithout && !isTicked, isConfirmed };
}

/** What useRatingTick returns, for RatingTick. */
export type RatingTickState = ReturnType<typeof useRatingTick>;
