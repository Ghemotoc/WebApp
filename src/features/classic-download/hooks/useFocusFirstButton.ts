/**
 * useFocusFirstButton: moves the focus to a new step's first button (story S1-E5-31).
 *
 * Each step of the Download dialog replaces the one before, the pressed button included. Without
 * this, a keyboard or screen reader user would be left with no focus inside the dialog.
 * Who calls it: ClassicDownloadProgress and ClassicDownloadOutcome. What it calls: nothing.
 */
import { useEffect, useRef } from 'react';

/**
 * Focuses the first button inside a box when the box first shows.
 *
 * @returns the ref for that box
 */
export function useFocusFirstButton() {
  const boxRef = useRef<HTMLDivElement>(null);
  useEffect(() => {
    // The page behind the dialog stays where it is.
    boxRef.current?.querySelector('button')?.focus({ preventScroll: true });
  }, []);
  return boxRef;
}
