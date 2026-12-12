/**
 * useSecondsLeft: whole seconds until a moment, ticking every second, for "Send a new code in
 * 0:42" (SOCIAL-2, boards H05b and H05c).
 *
 * Why a hook: a component must not read the clock while it renders (React's purity rule), so the
 * count is state, moved on by a timer that stops at zero.
 * Who calls it: LogInLinkSent and LogInCodeStep.
 */
import { useEffect, useState } from 'react';

/**
 * Counts down to a moment.
 *
 * @param untilMs - the moment (milliseconds since 1970), or null for none
 * @returns the seconds left, 0 once it has passed or when there is none
 */
export function useSecondsLeft(untilMs: number | null): number {
  const [secondsLeft, setSecondsLeft] = useState(0);
  useEffect(() => {
    // Step 1: work the count out now, then once a second until it reaches zero.
    const update = () => {
      const left = untilMs === null ? 0 : Math.ceil((untilMs - Date.now()) / 1000);
      setSecondsLeft(Math.max(0, left));
      return left;
    };
    if (update() <= 0) return undefined;
    const timer = setInterval(() => {
      if (update() <= 0) clearInterval(timer);
    }, 1000);
    // Step 2: a new moment, or leaving the page, stops the old timer.
    return () => clearInterval(timer);
  }, [untilMs]);
  return secondsLeft;
}
