/**
 * ReadingDaysForm: the reading streak's daily target, reminder time and reminder switch in
 * Settings › Reading (bundle READSET-1, board J34-SettingsReading; they move here from the
 * Library, which keeps the chart and a "Change in Settings" link, READSET-2).
 *
 * The board draws no Save button, so each change saves on its own: a field when the member leaves
 * it, the switch when it is pressed. Before saving, the same checks as before run (target 1 to 600
 * or empty; a reminder needs a target and a time; quiet hours for under-18s, Q50;
 * lib/habitChoices.ts), and the database checks them again. A line under the form says what to
 * fix, that the save failed, or "Saved.", read out politely by screen readers.
 * Who shows it: ReadingDaysSettings. What it calls: checkHabitForm and the save mutation from
 * useReadingHabit.
 */
import { useRef, useState } from 'react';

import { Switch } from '@/components/ui/Switch';
import { TextInput } from '@/components/ui/TextInput';
import { useLibraryTranslation } from '@/features/library/registerLibraryTranslations';
import { useSettingsReadingTranslation } from '@/features/reading/registerSettingsReadingTranslations';

import { quietHoursRefusal, type ReadingHabit } from '../api/readingHabit';
import type { useReadingHabit } from '../hooks/useReadingHabit';
import { checkHabitForm, type HabitForm, type HabitProblem } from '../lib/habitChoices';

/** What the form needs. */
interface ReadingDaysFormProps {
  habit: ReadingHabit;
  save: ReturnType<typeof useReadingHabit>['save'];
}

/** The form's first values, from what is saved. */
function formFrom(habit: ReadingHabit): HabitForm {
  return {
    target: habit.target === null ? '' : String(habit.target),
    remindersOn: habit.remindersOn,
    reminderTime: habit.reminderTime ?? '',
  };
}

/** True when two sets of values are the same, so there is nothing new to save. */
function isSameForm(first: HabitForm, second: HabitForm): boolean {
  return (
    first.target.trim() === second.target.trim() &&
    first.remindersOn === second.remindersOn &&
    first.reminderTime === second.reminderTime
  );
}

/**
 * The key of the line under the form: a problem to fix, a refused save, "Saved." or nothing.
 *
 * @returns a key under library:habit, or null for no line
 */
function resultKey(problem: HabitProblem | null, save: ReadingDaysFormProps['save']) {
  if (problem !== null) return problem;
  if (save.isError) {
    return save.error.message === quietHoursRefusal ? 'quietHoursError' : 'saveFailed';
  }
  if (save.isSuccess) return 'saved';
  return null;
}

/** The reminder's switch with its name and hint, the switch at the row's end (board J34). */
function ReminderRow(props: { isOn: boolean; onToggle: () => void }) {
  const { t } = useLibraryTranslation();
  const { t: tSettings } = useSettingsReadingTranslation();
  return (
    <div className="flex items-center justify-between gap-4 border-t border-hairline pt-4">
      <span className="flex min-w-0 flex-col gap-1">
        <span aria-hidden="true" className="type-label font-semibold text-ink-heading">
          {t('habit.remindMe')}
        </span>
        <span id="reading-days-remind-hint" className="type-meta text-ink-muted">
          {tSettings('days.remindHint')}
        </span>
      </span>
      <Switch
        label={t('habit.remindMe')}
        isOn={props.isOn}
        onToggle={props.onToggle}
        describedBy="reading-days-remind-hint"
      />
    </div>
  );
}

/** The daily target and the reminder's time side by side, then the target's hint. */
function TargetAndTime(props: {
  form: HabitForm;
  setForm: (form: HabitForm) => void;
  onLeave: () => void;
}) {
  const { t } = useLibraryTranslation();
  const { t: tSettings } = useSettingsReadingTranslation();
  return (
    <>
      <div className="flex flex-wrap gap-4">
        <div className="w-[216px] max-w-full">
          <TextInput
            id="reading-days-target"
            inputMode="numeric"
            label={t('habit.target')}
            value={props.form.target}
            aria-describedby="reading-days-target-hint"
            onChange={(event) => props.setForm({ ...props.form, target: event.target.value })}
            onBlur={props.onLeave}
          />
        </div>
        <div className="w-[216px] max-w-full">
          <TextInput
            id="reading-days-time"
            type="time"
            label={t('habit.reminderTime')}
            value={props.form.reminderTime}
            onChange={(event) => props.setForm({ ...props.form, reminderTime: event.target.value })}
            onBlur={props.onLeave}
          />
        </div>
      </div>
      <p id="reading-days-target-hint" className="m-0 -mt-2 type-meta text-ink-muted">
        {tSettings('days.targetHint')}
      </p>
    </>
  );
}

/**
 * Renders the target, time and reminder, each saving on its own.
 *
 * @returns the form
 */
export function ReadingDaysForm({ habit, save }: ReadingDaysFormProps) {
  const { t } = useLibraryTranslation();
  const [form, setForm] = useState<HabitForm>(() => formFrom(habit));
  const [problem, setProblem] = useState<HabitProblem | null>(null);
  // What was last sent, so leaving a field without changing it saves nothing.
  const [lastSent, setLastSent] = useState<HabitForm>(() => formFrom(habit));
  // The saves in line: each waits for the one before, so an older save can never land after a
  // newer one and undo it (leaving the target and then the time sends two saves close together).
  const saveQueue = useRef<Promise<void>>(Promise.resolve());
  // Checks a set of values and saves them, or says what to fix first.
  const commit = (next: HabitForm) => {
    if (isSameForm(next, lastSent)) return;
    const checked = checkHabitForm(next, habit.isUnder18);
    if ('problem' in checked) {
      setProblem(checked.problem);
      return;
    }
    setProblem(null);
    setLastSent(next);
    // Sends it after any save still on its way. A refused save is forgotten, so leaving
    // the field again tries once more; the refusal itself shows through save.isError.
    saveQueue.current = saveQueue.current.then(() =>
      save.mutateAsync(checked.choices).then(
        () => undefined,
        () => setLastSent(formFrom(habit)),
      ),
    );
  };
  const toggleReminder = () => {
    const next = { ...form, remindersOn: !form.remindersOn };
    setForm(next);
    commit(next);
  };
  const lineKey = resultKey(problem, save);
  // A problem or a refusal is shown in the warning colour; "Saved." stays quiet.
  const isTrouble = lineKey !== null && lineKey !== 'saved';
  return (
    <form className="flex flex-col gap-4" noValidate onSubmit={(event) => event.preventDefault()}>
      <TargetAndTime form={form} setForm={setForm} onLeave={() => commit(form)} />
      <ReminderRow isOn={form.remindersOn} onToggle={toggleReminder} />
      <p
        role="status"
        className={`m-0 min-h-5 type-meta ${isTrouble ? 'text-destructive' : 'text-ink-muted'}`}
      >
        {lineKey === null ? '' : t(`habit.${lineKey}`)}
      </p>
    </form>
  );
}
