/**
 * Writes a finished timer's result: "25 minutes" and "438 words written" (story S1-E3-30, board
 * D31). Nothing about a target, reached or not (rule 9 of the drawing).
 *
 * Who calls it: TimerRow and WritingTimerProvider. What it calls: minutesRun().
 */
import { minutesRun, type TimerClock } from '../lib/timerClock';
import { useTimerTranslation } from '../registerWritingTimerTranslations';

/**
 * Gives the function that writes the result.
 *
 * @returns resultOf(clock, words), which returns the minutes and the words as text
 */
export function useTimerResult() {
  const { t, i18n } = useTimerTranslation();
  return (clock: TimerClock, words: number) => {
    const minutes = minutesRun(clock);
    return {
      minutes: minutes === 0 ? t('underAMinute') : t('counted.minutes', { count: minutes }),
      words: t('counted.wordsWritten', {
        count: words,
        formatted: new Intl.NumberFormat(i18n.language).format(words),
      }),
    };
  };
}
