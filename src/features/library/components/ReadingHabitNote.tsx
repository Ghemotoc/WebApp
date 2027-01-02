/**
 * ReadingHabitNote: "Reading days", the private reading streak in the Library (bundle IDEAS-1,
 * part b; idea IDEA-20261031-13, Robert's comments of 31 Oct 2026; redrawn to board C01-Library
 * in READSET-2, Robert, 28 Nov 2026).
 *
 * - Off (the start): the heading "Keep a private reading streak" ("Reading days" under 18), a
 *   short line on what it does and "Turn it on". Nothing is counted until then.
 * - On (board C01 of the website new look, NEWLOOK-6): a bordered box with "Reading days" and
 *   "Change target" at the top right (Settings › Reading, where the target, the reminder and
 *   "Turn off and delete the minutes" live since READSET-1), the last seven days as bars
 *   (ReadingDaysChart), today's line ("Done · 20 of 20 minutes today") and the line that only the
 *   reader sees it, which keeps how long the minutes are kept (docs/board-fixes.md).
 * Only the reader sees it: it is never a public badge (criterion 1). No advert sits beside it.
 * Who uses it: LibraryPage, beside the reading goal on the Shelves tab. What it calls: useReadingHabit
 * (my_reading_habit() and start_reading_habit()) and ReadingDaysChart.
 */
import { Link } from 'react-router';

import { Button } from '@/components/ui/Button';
import { FactTip } from '@/components/ui/FactTip';
import { MetaLine, type MetaFact } from '@/components/ui/MetaLine';
import { Notice } from '@/components/ui/Notice';
import { useMyAgeBand } from '@/features/account/hooks/useMyAgeBand';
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
  return [{ text: t('habit.done'), kind: 'state' }, { text: minutesLine }];
}

/** The note's body while the streak is on. */
function HabitOn({ habit }: { habit: ReadingHabit }) {
  const { t } = useLibraryTranslation();
  const todayFacts = useTodayFacts(habit);
  return (
    <>
      <ReadingDaysChart days={habit.lastSevenDays} target={habit.target} />
      <div className="flex flex-col gap-1">
        <MetaLine facts={todayFacts} />
        {/* "Private" with who sees it and how long the minutes stay in the i (Version 41, C01). */}
        <FactTip
          className="text-ink-muted"
          fact={t('habit.privateFact')}
          text={t('habit.privateTip')}
          buttonLabel={t('habit.privateTipLabel')}
        />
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
  const isAdult = useMyAgeBand() === '18_plus';
  if (loadFailed) return <Notice tone="error">{t('habit.loadFailed')}</Notice>;
  if (habit === undefined) return null;
  // The heading invites while the streak is off, and names it once it is on (board New-Library).
  // Under 18 there is no streak, so it is never promised (S1-E20-30).
  const heading = habit === null && isAdult ? t('habit.offHeading') : t('habit.heading');
  return (
    <section
      id="reading-days"
      aria-labelledby="reading-days-heading"
      className="flex min-w-0 flex-col items-stretch gap-3 rounded-card border border-hairline bg-paper p-6"
    >
      <div className="flex flex-wrap items-baseline justify-between gap-x-4 gap-y-1">
        <h2 id="reading-days-heading" className="m-0 type-subheading">
          {heading}
        </h2>
        {habit !== null && (
          <Link
            to="/settings#reading-days"
            className="type-meta font-semibold text-link no-underline hover:underline"
          >
            {t('habit.changeTarget')}
          </Link>
        )}
      </div>
      {habit === null ? <HabitOff start={readingHabit.start} /> : <HabitOn habit={habit} />}
    </section>
  );
}
