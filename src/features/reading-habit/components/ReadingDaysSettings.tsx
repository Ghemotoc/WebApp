/**
 * ReadingDaysSettings: "Reading days" in Settings › Reading (bundle READSET-1, board
 * J34-SettingsReading): the private reading streak's target, reminder and "Turn off and delete
 * the minutes", moved here from the Library (the board's "How it acts" note). The Library keeps
 * the chart, today's line and a link here (READSET-2).
 *
 * While the streak is off (the start), a short line and "Turn it on"; nothing is counted until
 * then (IDEAS-1, part b, criterion 1). Once it is on, the form (ReadingDaysForm) and the delete
 * link, which asks once before anything is deleted. Only the member sees any of it.
 * Who shows it: ReadingSettingsGroup. What it calls: useReadingHabit (my_reading_habit() and its
 * start, save and stop changes), ReadingDaysForm and TurnOffMinutes.
 */
import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { useLibraryTranslation } from '@/features/library/registerLibraryTranslations';
import { useSettingsReadingTranslation } from '@/features/reading/registerSettingsReadingTranslations';

import type { ReadingHabit } from '../api/readingHabit';
import { useReadingHabit } from '../hooks/useReadingHabit';

import { ReadingDaysForm } from './ReadingDaysForm';
import { TurnOffMinutes } from './TurnOffMinutes';

/** The section's body while the streak is off: what it does and "Turn it on". */
function ReadingDaysOff({ start }: { start: ReturnType<typeof useReadingHabit>['start'] }) {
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

/** The section's body while the streak is on: what it keeps, the form and the delete link. */
function ReadingDaysOn(props: {
  habit: ReadingHabit;
  save: ReturnType<typeof useReadingHabit>['save'];
  stop: ReturnType<typeof useReadingHabit>['stop'];
}) {
  const { t } = useSettingsReadingTranslation();
  return (
    <>
      <p className="m-0 type-body text-ink-muted">{t('days.intro')}</p>
      <ReadingDaysForm habit={props.habit} save={props.save} />
      <TurnOffMinutes stop={props.stop} />
    </>
  );
}

/**
 * Renders the section.
 *
 * @returns the "Reading days" section, or a plain line when it couldn't be loaded
 */
export function ReadingDaysSettings() {
  const { t } = useLibraryTranslation();
  const { t: tSettings } = useSettingsReadingTranslation();
  const readingHabit = useReadingHabit();
  const { habit, loadFailed } = readingHabit;
  return (
    <section
      id="reading-days"
      aria-labelledby="settings-reading-days-heading"
      className="flex scroll-mt-24 flex-col gap-4 border-t border-hairline pt-6"
    >
      <h2 id="settings-reading-days-heading" className="m-0 type-heading text-ink-heading">
        {tSettings('days.heading')}
      </h2>
      {loadFailed && <Notice tone="error">{t('habit.loadFailed')}</Notice>}
      {habit === null && <ReadingDaysOff start={readingHabit.start} />}
      {habit !== null && habit !== undefined && (
        <ReadingDaysOn habit={habit} save={readingHabit.save} stop={readingHabit.stop} />
      )}
    </section>
  );
}
