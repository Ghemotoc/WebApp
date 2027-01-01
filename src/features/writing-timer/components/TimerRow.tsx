/**
 * TimerRow: the time, the words and the buttons of a started timer, between the formatting bar and
 * the text (story S1-E3-30; boards D30 to D32).
 *
 * It sticks under the editor's bar while the page scrolls. A word target adds a thin bar and "212
 * of 500 words"; once reached, a tick and "Target reached" take the bar's place. At the end the row
 * says the minutes and the words, with Start again and a cross. Below 1024 px the words stand under
 * the time and the bar is left out; on a phone "Target reached" takes their place.
 * Who uses it: ChapterEditorPage, in EditorPaper. What it calls: useTimer and useTimerSeconds.
 */
import type { ReactNode } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { CrossIcon } from '@/components/icons/CrossIcon';
import { Button } from '@/components/ui/Button';
import { cn } from '@/lib/utils';

import { useTimerResult } from '../hooks/useTimerResult';
import { useTimerSeconds } from '../hooks/useTimerSeconds';
import { clockText, wordsAroundTime } from '../lib/clockText';
import type { TimerClock } from '../lib/timerClock';
import { timerButtonId, timerRowId } from '../lib/timerIds';
import { useTimer } from '../lib/writingTimerContext';
import { useTimerTranslation } from '../registerWritingTimerTranslations';

/** Puts the words on a whole line of their own, after the buttons, on a phone. */
const phoneLine = 'max-sm:order-last max-sm:basis-full';

/** The time in large digits of one width, so the words beside it don't move each second. */
function LargeTime({ children }: { children: ReactNode }) {
  return <span className="type-subheading font-body font-semibold tabular-nums">{children}</span>;
}

/** "18:42 left", "18:42 Paused" or a stopwatch's "06:18". */
function RunningTime({ clock }: { clock: TimerClock }) {
  const { t } = useTimerTranslation();
  const time = clockText(useTimerSeconds(clock));
  let around = { before: '', after: '' };
  if (clock.status === 'paused') around.after = t('paused');
  else if (clock.settings.kind === 'countdown') {
    around = wordsAroundTime((place) => t('left', { time: place }));
  }
  return (
    <span className="inline-flex flex-wrap items-baseline gap-x-2 max-sm:min-w-0 max-sm:flex-1">
      {around.before !== '' && <span>{around.before}</span>}
      <LargeTime>{time}</LargeTime>
      {around.after !== '' && <span>{around.after}</span>}
    </span>
  );
}

/** The target's thin bar, from 1024 px; the words beside it say the same. */
function TargetBar({ share }: { share: number }) {
  return (
    <span
      aria-hidden="true"
      data-testid="timer-target-bar"
      className="hidden h-1 w-30 overflow-hidden rounded-full bg-border lg:block"
    >
      <span className="block h-full bg-ink-heading" style={{ width: `${share * 100}%` }} />
    </span>
  );
}

/** "212 words", "212 of 500 words" with its bar, or "512 words" with "Target reached". */
function RunningWords({ words, target }: { words: number; target: number | null }) {
  const { t, i18n } = useTimerTranslation();
  const format = (value: number) => new Intl.NumberFormat(i18n.language).format(value);
  if (target !== null && words < target) {
    return (
      <>
        <TargetBar share={words / target} />
        <span>{t('wordsOfTarget', { written: format(words), target: format(target) })}</span>
      </>
    );
  }
  return (
    <>
      {/* On a phone the two don't fit beside each other, and a third line would push the text down
          while somebody types. So only "Target reached" shows there; a screen reader hears both. */}
      <span className={cn(target !== null && 'max-sm:sr-only')}>
        {t('counted.words', { count: words, formatted: format(words) })}
      </span>
      {target !== null && (
        <span className="inline-flex items-center gap-1 font-semibold">
          <ActionIcon name="check" size={16} />
          {t('targetReached')}
        </span>
      )}
    </>
  );
}

/** A finished timer: "25 minutes" and "438 words written". */
function Result({ clock, words }: { clock: TimerClock; words: number }) {
  const result = useTimerResult()(clock, words);
  return (
    <>
      <span className="max-sm:min-w-0 max-sm:flex-1">
        <LargeTime>{result.minutes}</LargeTime>
      </span>
      <span className={phoneLine}>{result.words}</span>
    </>
  );
}

/** Pause or Continue with Stop; at the end Start again with the cross. */
function RowButtons({ clock, focusText }: { clock: TimerClock; focusText: () => void }) {
  const { t } = useTimerTranslation();
  const timer = useTimer();
  if (clock.status === 'ended') {
    return (
      <>
        <Button
          key="again"
          variant="secondary"
          size="small"
          onClick={() => {
            timer.start(clock.settings);
            focusText();
          }}
        >
          {t('startAgain')}
        </Button>
        <Button
          key="close"
          variant="secondary"
          size="small"
          className="w-9 px-0"
          aria-label={t('reader.close')}
          onClick={() => {
            timer.close();
            document.getElementById(timerButtonId)?.focus();
          }}
        >
          <CrossIcon size={18} />
        </Button>
      </>
    );
  }
  const isPaused = clock.status === 'paused';
  return (
    <>
      <Button
        key="pause"
        variant="secondary"
        size="small"
        onClick={isPaused ? timer.goOn : timer.pause}
      >
        {t(isPaused ? 'continue' : 'pause')}
      </Button>
      <Button key="stop" variant="secondary" size="small" onClick={timer.stop}>
        {t('stop')}
      </Button>
    </>
  );
}

/**
 * Renders the row.
 *
 * @param props.focusText - puts the cursor back in the chapter's text
 * @returns the row, or nothing while no timer was started
 */
export function TimerRow({ focusText }: { focusText: () => void }) {
  const { t } = useTimerTranslation();
  const { clock, words } = useTimer();
  if (clock === null) return null;
  return (
    <div
      id={timerRowId}
      role="group"
      aria-label={t('button')}
      // The Timer button and the end of the time may bring the focus here.
      tabIndex={-1}
      // Under the 64 px bar from 1024 px, and under header A (60 px) below it.
      className="sticky top-[calc(var(--reader-bar-top)+60px)] z-10 flex min-h-14 items-center gap-x-4 gap-y-1 border-b border-hairline bg-surface px-4 py-2 type-body text-ink-heading max-sm:flex-wrap max-lg:rounded-t-card sm:px-6 lg:top-16"
    >
      <ActionIcon name="timer" size={20} className="shrink-0" />
      {/* On a phone this box gives way, so the words get a line of their own under the buttons:
          the row is as high with "Target reached" as before it. */}
      <div className="flex min-w-0 flex-1 flex-col max-sm:contents lg:flex-row lg:flex-wrap lg:items-center lg:gap-x-4">
        {clock.status === 'ended' ? (
          <Result clock={clock} words={words} />
        ) : (
          <>
            <RunningTime clock={clock} />
            <span
              className={cn('inline-flex flex-wrap items-center gap-x-3 tabular-nums', phoneLine)}
            >
              <RunningWords words={words} target={clock.settings.wordTarget} />
            </span>
          </>
        )}
      </div>
      <div className="flex shrink-0 gap-2">
        <RowButtons clock={clock} focusText={focusText} />
      </div>
    </div>
  );
}
