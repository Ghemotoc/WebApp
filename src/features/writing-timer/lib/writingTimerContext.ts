/**
 * Hands the editor's timer to the parts that show it (story S1-E3-30).
 *
 * Who gives it: WritingTimerProvider. Who reads it: TimerButton, TimerRow and useTimedWords.
 */
import { createContext, useContext } from 'react';

import type { WritingTimer } from '../hooks/useWritingTimer';

/** The timer; null outside the chapter editor. */
export const WritingTimerContext = createContext<WritingTimer | null>(null);

/**
 * The timer of the editor around this component.
 *
 * @returns the timer
 * @throws an Error outside WritingTimerProvider, which is a mistake in the code
 */
export function useTimer(): WritingTimer {
  const timer = useContext(WritingTimerContext);
  if (timer === null) throw new Error('The writing timer needs WritingTimerProvider around it.');
  return timer;
}
