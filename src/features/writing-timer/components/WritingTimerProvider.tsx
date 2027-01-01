/**
 * WritingTimerProvider: keeps the timer above the chapter editor and says its start and end to a
 * screen reader (story S1-E3-30, rules 7 and 12 of the drawing).
 *
 * It stays on the page while the writer goes from chapter to chapter, so the timer goes on. The
 * running time is never announced, only "Timer started, 25 minutes" and the result, politely.
 * Who uses it: ChapterEditorPage. What it calls: useWritingTimer.
 */
import type { ReactNode } from 'react';

import { useTimerResult } from '../hooks/useTimerResult';
import { useWritingTimer, type WritingTimer } from '../hooks/useWritingTimer';
import { WritingTimerContext } from '../lib/writingTimerContext';
import { useTimerTranslation } from '../registerWritingTimerTranslations';

/** The words for a screen reader: they change only at the start and at the end. */
function useAnnouncement({ clock, words }: WritingTimer): string {
  const { t } = useTimerTranslation();
  const resultOf = useTimerResult();
  if (clock === null) return '';
  if (clock.status === 'ended') {
    const result = resultOf(clock, words);
    // "Time's up" only when it is; after Stop the result alone is enough.
    return clock.ranOut ? t('reader.ended', result) : `${result.minutes}, ${result.words}.`;
  }
  const { kind, minutes } = clock.settings;
  const length = kind === 'stopwatch' ? t('stopwatch') : t('counted.minutes', { count: minutes });
  return t('reader.started', { minutes: length });
}

/**
 * Renders the editor with its timer.
 *
 * @returns the children and the hidden announcement
 */
export function WritingTimerProvider({ children }: { children: ReactNode }) {
  const timer = useWritingTimer();
  const announcement = useAnnouncement(timer);
  return (
    <WritingTimerContext value={timer}>
      {children}
      <p role="status" data-testid="timer-announcement" className="sr-only">
        {announcement}
      </p>
    </WritingTimerContext>
  );
}
