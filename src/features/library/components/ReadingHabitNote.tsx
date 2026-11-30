/**
 * ReadingHabitNote: "Reading days", the private reading streak in the Library (bundle IDEAS-1,
 * part b; idea IDEA-20261031-13, Robert's comments of 31 Oct 2026; redrawn to board C01-Library
 * in READSET-2, Robert, 28 Nov 2026).
 *
 * - Off (the start): the heading "Keep a private reading streak", a short line on what it does
 *   and "Turn it on". Nothing is counted until then.
 * - On: "Reading days", the line that only the reader sees it, the last seven days as bars
 *   (ReadingDaysChart), today's line ("Done · Minutes read today: 20 of 20 · Today's target
 *   reached") and the plan ("Target: 20 minutes a day. Reminder at 19:30.") with "Change in
 *   Settings", which opens Settings › Reading. The target, the reminder and "Turn off and delete
 *   the minutes" live there since READSET-1.
 * Only the reader sees it: it is never a public badge (criterion 1). No advert sits beside it.
 * Who uses it: LibraryPage, beside OfflineReadingNote. What it calls: useReadingHabit
 * (my_reading_habit() and start_reading_habit()) and ReadingDaysChart.
 */
import { Link } from 'react-router';

import { Button } from '@/components/ui/Button';
import { MetaLine, type MetaFact } from '@/components/ui/MetaLine';
import { Notice } from '@/components/ui/Notice';
import type { ReadingHabit } from '@/features/reading-habit/api/readingHabit';
import { useReadingHabit } from '@/features/reading-habit/hooks/useReadingHabit';

import { useLibraryTranslation } from '../registerLibraryTranslations';

import { ReadingDaysChart } from './ReadingDaysChart';

/**
 * Today's facts: "Done" first when the target is reached, then the minutes, then the target line.
 *
 * @returns the facts for the meta line
 */
function useTodayFacts(habit: ReadingHabit): MetaFact[] {
  const { t } = useLibraryTranslation();
  if (habit.target === null) {
    return [{ text: t('habit.todayMinutes', { count: habit.minutesToday }) }];
  }
  const minutesLine = t('habit.todayOf', { minutes: habit.minutesToday, target: habit.target });
  if (habit.minutesToday < habit.target) return [{ text: minutesLine }];
  return [
    { text: t('habit.done'), kind: 'state' },
    { text: minutesLine },
    { text: t('habit.targetReached') },
  ];
}

/** The plan in words, with the way to change it: "Target: 20 minutes a day. Reminder at 19:30." */
function PlanLine({ habit }: { habit: ReadingHabit }) {
  const { t } = useLibraryTranslation();
  const target =
    habit.target === null
      ? t('habit.planNoTarget')
      : t('habit.planTarget', { count: habit.target });
  // The reminder is named only while it is on and has a time.
  const hasReminder = habit.remindersOn && habit.reminderTime !== null;
  const reminder = hasReminder ? ` ${t('habit.planReminder', { time: habit.reminderTime })}` : '';
  return (
    <p className="m-0 type-meta text-ink-muted">
      {target}
      {reminder}{' '}
      <Link to="/settings#reading-days" className="text-link underline">
        {t('habit.changeInSettings')}
      </Link>
    </p>
  );
}

/** The note's body while the streak is on. */
function HabitOn({ habit }: { habit: ReadingHabit }) {
  const { t } = useLibraryTranslation();
  const todayFacts = useTodayFacts(habit);
  return (
    <>
      <p className="m-0 type-body text-ink-muted">{t('habit.privateNote')}</p>
      <ReadingDaysChart days={habit.lastSevenDays} target={habit.target} />
      <div className="flex flex-col gap-2">
        <MetaLine facts={todayFacts} />
        <PlanLine habit={habit} />
      </div>
    </>
  );
}

/** The note's body while the streak is off. */
function HabitOff({ start }: { start: ReturnType<typeof useReadingHabit>['start'] }) {
  const { t } = useLibraryTranslation();
  return (
    <>
      <p className="m-0 type-body text-ink-muted">{t('habit.offBody')}</p>
      {start.isError && <Notice tone="error">{t('habit.changeFailed')}</Notice>}
      <div>
        <Button variant="secondary" disabled={start.isPending} onClick={() => start.mutate()}>
          {t('habit.turnOn')}
        </Button>
      </div>
    </>
  );
}

/**
 * Renders the note.
 *
 * @returns the section, or nothing while loading
 */
export function ReadingHabitNote() {
  const { t } = useLibraryTranslation();
  const readingHabit = useReadingHabit();
  const { habit, loadFailed } = readingHabit;
  if (loadFailed) return <Notice tone="error">{t('habit.loadFailed')}</Notice>;
  if (habit === undefined) return null;
  // The heading invites while the streak is off, and names it once it is on (board New-Library).
  const heading = habit === null ? t('habit.offHeading') : t('habit.heading');
  return (
    <section
      id="reading-days"
      aria-labelledby="reading-days-heading"
      className="flex min-w-0 flex-col items-start gap-4"
    >
      <h2 id="reading-days-heading" className="m-0 type-heading">
        {heading}
      </h2>
      {habit === null ? <HabitOff start={readingHabit.start} /> : <HabitOn habit={habit} />}
    </section>
  );
}
