/**
 * useJourneyStops: which stops of the About us journey are open (ABOUT-5b and 5e, board v10;
 * Robert, 22 Dec 2026, 20:33 and 20:45 UTC).
 *
 * Opened stops stay open: closing the one above pulled the page up under the reader. Only the
 * first (age 14) is open at the start. The line opens each stop once (useJourneyGlide); a click
 * opens or closes one at any time and stops nothing else from opening.
 * Who calls it: JourneyBlock. What it calls: React state only.
 */
import { useCallback, useState } from 'react';

/** Which stops are open, and which opened with the show (their dot swells once). */
interface JourneyStops {
  open: ReadonlySet<number>;
  arrived: ReadonlySet<number>;
}

/** The journey before the line reaches it: only the first stop is open. */
const freshStops: JourneyStops = { open: new Set([0]), arrived: new Set() };

/**
 * Keeps the open stops.
 *
 * @returns the open and arrived stops, a click handler and what the line's glide calls
 */
export function useJourneyStops() {
  const [stops, setStops] = useState<JourneyStops>(freshStops);
  const toggle = useCallback((position: number) => {
    setStops((current) => {
      const open = new Set(current.open);
      if (!open.delete(position)) open.add(position);
      return { ...current, open };
    });
  }, []);
  const onArrive = useCallback((position: number) => {
    setStops((current) => ({
      open: new Set([...current.open, position]),
      arrived: new Set([...current.arrived, position]),
    }));
  }, []);
  const onPassed = useCallback((positions: number[]) => {
    setStops((current) => ({ ...current, open: new Set([...current.open, ...positions]) }));
  }, []);
  const onRestart = useCallback(() => setStops(freshStops), []);
  return { stops, toggle, onArrive, onPassed, onRestart };
}
