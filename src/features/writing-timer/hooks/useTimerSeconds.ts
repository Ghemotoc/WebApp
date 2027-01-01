/**
 * The seconds on the timer's row, following the clock (story S1-E3-30).
 *
 * Only the row draws itself again each second, never the whole editor.
 * Who calls it: TimerRow. What it calls: secondsShown().
 */
import { useEffect, useState } from 'react';

import { secondsShown, type TimerClock } from '../lib/timerClock';

/** Four looks a second, so the time never skips one. */
const LOOK_MILLISECONDS = 250;

/**
 * Follows the clock while it runs.
 *
 * @param clock - the timer's clock
 * @returns the seconds to show
 */
export function useTimerSeconds(clock: TimerClock): number {
  const [now, setNow] = useState(() => Date.now());
  useEffect(() => {
    if (clock.status !== 'running') return;
    const interval = window.setInterval(() => setNow(Date.now()), LOOK_MILLISECONDS);
    return () => window.clearInterval(interval);
  }, [clock]);
  // After a start or a pause, "now" may be a moment older than the clock; millisecondsRun() keeps
  // the result between 0 and the countdown's length.
  return secondsShown(clock, now);
}
