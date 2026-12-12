/**
 * WritingDaysSettings: "Writing days" in Settings › Reading, at /settings#writing-days
 * (NEWLOOK-3c). Boards A01 and A03 send "Change target" to J34, which draws only Reading days, so
 * this section follows Reading days in the same style (logged in docs/board-fixes.md).
 *
 * Three choices, each saved as soon as it changes (the board draws no Save button for its
 * sections): the writing days a week (none or 1 to 7), the writing month's goal (5,000, 15,000 or
 * 50,000 words, board A10) and, from 18 only, a streak with two rest days a week (handover
 * Features tab). Under 18 a line says there is no streak, as the Library's reading days do (board
 * C01). Only the member sees any of it; the database checks the age again.
 * Who shows it: ReadingSettingsGroup. What it calls: useWritingDays and useSaveWritingHabit.
 */
import { Notice } from '@/components/ui/Notice';
import { Select } from '@/components/ui/Select';
import { Switch } from '@/components/ui/Switch';
import { useSettingsReadingTranslation } from '@/features/reading/registerSettingsReadingTranslations';
import { dateLocaleFor } from '@/lib/romania-time';

import { monthGoalChoices, type WritingDays, type WritingHabitChange } from '../api/writingDays';
import { useSaveWritingHabit, useWritingDays } from '../hooks/useWritingDays';

/** The value the target's drop-down uses for "no target". */
const noTarget = 'none';

/**
 * The line under the section after a change: a refusal, "Saved." or nothing.
 *
 * @returns the line's text
 */
function statusLine(isError: boolean, isSuccess: boolean, t: (key: string) => string): string {
  if (isError) return t('writing.saveFailed');
  if (isSuccess) return t('writing.saved');
  return '';
}

/** The three choices as they are saved now. */
function changeFrom(days: WritingDays): WritingHabitChange {
  return {
    daysPerWeek: days.daysPerWeek,
    monthGoal: days.monthGoal,
    showsStreak: days.showsStreak,
  };
}

/** The two drop-downs: days a week and the month's goal. */
function TargetFields(props: { days: WritingDays; onSave: (change: WritingHabitChange) => void }) {
  const { t, i18n } = useSettingsReadingTranslation();
  const numbers = new Intl.NumberFormat(dateLocaleFor(i18n.language));
  const saved = changeFrom(props.days);
  const dayOptions = [1, 2, 3, 4, 5, 6, 7].map((count) => ({
    value: String(count),
    label: t('writing.daysOption', { count }),
  }));
  return (
    <div className="flex flex-wrap gap-4">
      <Select
        id="writing-days-target"
        label={t('writing.target')}
        isLabelVisible
        placement="form"
        value={saved.daysPerWeek === null ? noTarget : String(saved.daysPerWeek)}
        options={[{ value: noTarget, label: t('writing.noTarget') }, ...dayOptions]}
        onChange={(value) =>
          props.onSave({ ...saved, daysPerWeek: value === noTarget ? null : Number(value) })
        }
      />
      <Select
        id="writing-days-goal"
        label={t('writing.goal')}
        isLabelVisible
        placement="form"
        value={String(saved.monthGoal)}
        options={monthGoalChoices.map((goal) => ({
          value: String(goal),
          label: t('writing.goalOption', { words: numbers.format(goal) }),
        }))}
        onChange={(value) => props.onSave({ ...saved, monthGoal: Number(value) })}
      />
    </div>
  );
}

/** The streak's switch from 18, or the line saying there is none under 18. */
function StreakRow(props: { days: WritingDays; onSave: (change: WritingHabitChange) => void }) {
  const { t } = useSettingsReadingTranslation();
  if (!props.days.canShowStreak) {
    return <p className="m-0 type-meta text-ink-muted">{t('writing.noStreakUnder18')}</p>;
  }
  const saved = changeFrom(props.days);
  return (
    <div className="flex items-center justify-between gap-4 border-t border-hairline pt-4">
      <span className="flex min-w-0 flex-col gap-1">
        <span aria-hidden="true" className="type-label font-semibold text-ink-heading">
          {t('writing.streak')}
        </span>
        <span id="writing-days-streak-hint" className="type-meta text-ink-muted">
          {t('writing.streakHint')}
        </span>
      </span>
      <Switch
        label={t('writing.streak')}
        isOn={saved.showsStreak}
        describedBy="writing-days-streak-hint"
        onToggle={() => props.onSave({ ...saved, showsStreak: !saved.showsStreak })}
      />
    </div>
  );
}

/**
 * Renders the section.
 *
 * @returns the "Writing days" section
 */
export function WritingDaysSettings() {
  const { t } = useSettingsReadingTranslation();
  const { days, loadFailed } = useWritingDays();
  const save = useSaveWritingHabit();
  const onSave = (change: WritingHabitChange) => save.mutate(change);
  return (
    <section
      id="writing-days"
      aria-labelledby="settings-writing-days-heading"
      className="flex scroll-mt-24 flex-col gap-4 border-t border-hairline pt-6"
    >
      <h2 id="settings-writing-days-heading" className="m-0 type-heading text-ink-heading">
        {t('writing.heading')}
      </h2>
      <p className="m-0 type-body text-ink-muted">{t('writing.intro')}</p>
      {loadFailed && <Notice tone="error">{t('writing.loadFailed')}</Notice>}
      {days !== null && <TargetFields days={days} onSave={onSave} />}
      {days !== null && <StreakRow days={days} onSave={onSave} />}
      <p role="status" className="m-0 min-h-5 type-meta text-ink-muted">
        {statusLine(save.isError, save.isSuccess, t)}
      </p>
    </section>
  );
}
