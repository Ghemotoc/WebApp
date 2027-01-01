/**
 * The chapter editor's timer: its clock, the words written and what the buttons do (story
 * S1-E3-30; boards D29 to D32).
 *
 * It lives above the chapter (WritingTimerProvider), so going to another chapter of the story lets
 * it go on. Closing the page ends it. Nothing is sent, stored or counted anywhere.
 * Who calls it: WritingTimerProvider. What it calls: timerClock, timedWords and endTone.
 */
import { useCallback, useEffect, useRef, useState } from 'react';

import { prepareEndTone, type EndTone } from '../lib/endTone';
import { noteWords, wordsWritten, type TimedChapters } from '../lib/timedWords';
import {
  continueClock,
  endClock,
  hasRunOut,
  pauseClock,
  startClock,
  type TimerClock,
  type TimerSettings,
} from '../lib/timerClock';
import { timerRowId } from '../lib/timerIds';

/** How often a countdown looks at the clock, in milliseconds. */
const CLOCK_CHECK_MILLISECONDS = 250;

/** The timer as the button, the panel and the row read it. */
export interface WritingTimer {
  /** The clock, or null before the first start and after the row was closed. */
  clock: TimerClock | null;
  /** The words added since Start. */
  words: number;
  /** True while the words count: from Start to the end, pauses included. */
  isCounting: boolean;
  start: (settings: TimerSettings) => void;
  pause: () => void;
  goOn: () => void;
  stop: () => void;
  /** Takes the row away after the end. */
  close: () => void;
  /** Tells the timer how many words the chapter on the page has. */
  noteChapterWords: (chapterCode: string, words: number) => void;
}

/**
 * Keeps the focus when the row's buttons change at the end: a writer on Pause or Stop stays in the
 * row. Anyone else, in the text above all, is left where they are (rule 12 of the drawing).
 */
function keepFocusInRow() {
  const row = document.getElementById(timerRowId);
  if (row?.contains(document.activeElement) === true) row.focus();
}

/**
 * Runs the timer.
 *
 * @returns the timer and its actions
 */
export function useWritingTimer(): WritingTimer {
  const [clock, setClock] = useState<TimerClock | null>(null);
  const [chapters, setChapters] = useState<TimedChapters>({});
  const tone = useRef<EndTone | null>(null);
  const isCounting = clock !== null && clock.status !== 'ended';

  /** Forgets the tone; silent unless it was played first. */
  function dropTone() {
    tone.current?.drop();
    tone.current = null;
  }

  // Leaving the editor lets go of the browser's sound.
  useEffect(() => dropTone, []);

  // While a countdown runs, look at the clock and end it on time. A tab in the background is
  // looked at less often by the browser, but the time it then finds is right.
  useEffect(() => {
    if (clock === null || clock.status !== 'running') return;
    const interval = window.setInterval(() => {
      if (!hasRunOut(clock, Date.now())) return;
      keepFocusInRow();
      setClock(endClock(clock, Date.now()));
      tone.current?.play();
      tone.current = null;
    }, CLOCK_CHECK_MILLISECONDS);
    return () => window.clearInterval(interval);
  }, [clock]);

  const noteChapterWords = useCallback(
    (chapterCode: string, words: number) =>
      setChapters((before) => noteWords(before, chapterCode, words)),
    [],
  );

  return {
    clock,
    words: wordsWritten(chapters),
    isCounting,
    start: (settings) => {
      dropTone();
      if (settings.kind === 'countdown' && settings.hasSound) tone.current = prepareEndTone();
      setChapters({});
      setClock(startClock(settings, Date.now()));
    },
    pause: () => setClock((now) => now && pauseClock(now, Date.now())),
    goOn: () => setClock((now) => now && continueClock(now, Date.now())),
    stop: () => {
      keepFocusInRow();
      dropTone();
      setClock((now) => now && endClock(now, Date.now()));
    },
    close: () => setClock(null),
    noteChapterWords,
  };
}
