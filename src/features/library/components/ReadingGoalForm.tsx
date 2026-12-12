/**
 * ReadingGoalForm: the pop-over behind "Change goal" and "Set a goal" in the Library (boards C01
 * and C08, kit .goalpop: 440 px, 8 px under its button, the pop-over shadow; NEWLOOK reading goal).
 *
 * "Pick what to read and how many" (board C08): a drop-down of the story forms (any story, Fiction,
 * Poetry, Non-fiction or Plays) and the stories a month, 1 to 50. Save goal keeps it; Cancel or
 * Escape closes the pop-over and gives the focus back to the button that opened it; Remove the goal
 * (only once one is set) deletes it, because the goal is opt-in. An empty or wrong number says what
 * is missing beside the field (DoD, useMissingField) instead of greying the button out.
 * Who shows it: ReadingGoalBox. What it calls: useSaveReadingGoal → save_reading_goal().
 */
import { useEffect, useState, type FormEvent } from 'react';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { Notice } from '@/components/ui/Notice';
import { Select } from '@/components/ui/Select';
import { TextInput } from '@/components/ui/TextInput';
import { useMissingField } from '@/lib/forms/useMissingField';

import {
  readingGoalForms,
  storiesFromTyped,
  type ReadingGoalChoice,
  type ReadingGoalForm as GoalForm,
} from '../api/readingGoal';
import { useSaveReadingGoal } from '../hooks/useReadingGoal';
import { useLibraryTranslation } from '../registerLibraryTranslations';

/** The drop-down's value for "any story". */
const anyStory = 'any';

/** The number field's id, so the "what is missing" message can move the focus there. */
const countFieldId = 'reading-goal-count';

/** What the form needs. */
interface ReadingGoalFormProps {
  /** The panel's id, named by the opening button's aria-controls. */
  id: string;
  /** The goal now, or null before the first one (the form then starts at 5 stories, board C08). */
  current: ReadingGoalChoice | null;
  /** Closes the pop-over; the box gives the focus back to its button. */
  onClose: () => void;
}

/** What the button row needs. */
interface GoalFormButtonsProps {
  hasGoal: boolean;
  isSaving: boolean;
  onCancel: () => void;
  onRemove: () => void;
}

/** Save goal, Cancel and, once a goal is set, Remove the goal. */
function GoalFormButtons({ hasGoal, isSaving, onCancel, onRemove }: GoalFormButtonsProps) {
  const { t } = useLibraryTranslation();
  return (
    <ButtonRow>
      <Button type="submit" disabled={isSaving}>
        {t('goal.save')}
      </Button>
      <Button type="button" variant="secondary" onClick={onCancel}>
        {t('goal.cancel')}
      </Button>
      {hasGoal && (
        <Button type="button" variant="text" disabled={isSaving} onClick={onRemove}>
          {t('goal.remove')}
        </Button>
      )}
    </ButtonRow>
  );
}

/**
 * Closes the pop-over on Escape, wherever the focus is inside the page (as a menu does).
 *
 * @param onClose - what closes it
 */
function useCloseOnEscape(onClose: () => void) {
  useEffect(() => {
    function handleKeyDown(event: KeyboardEvent) {
      if (event.key === 'Escape') onClose();
    }
    document.addEventListener('keydown', handleKeyDown);
    return () => document.removeEventListener('keydown', handleKeyDown);
  }, [onClose]);
}

/** The drop-down of story forms, "Any story" first. */
function FormSelect(props: { value: string; onChange: (value: string) => void }) {
  const { t } = useLibraryTranslation();
  const options = [anyStory, ...readingGoalForms].map((form) => ({
    value: form,
    label: t(`goal.forms.${form}`),
  }));
  return (
    <Select
      id="reading-goal-form"
      label={t('goal.form')}
      isLabelAbove
      placement="form"
      value={props.value}
      options={options}
      onChange={props.onChange}
    />
  );
}

/**
 * Renders the pop-over.
 *
 * @returns the panel with its form
 */
export function ReadingGoalForm({ id, current, onClose }: ReadingGoalFormProps) {
  const { t } = useLibraryTranslation();
  const save = useSaveReadingGoal();
  const [form, setForm] = useState<string>(current?.form ?? anyStory);
  const [typed, setTyped] = useState(String(current?.storiesPerMonth ?? 5));
  const count = storiesFromTyped(typed);
  const missingCount = useMissingField(count === null, countFieldId);
  useCloseOnEscape(onClose);

  /** Saves the goal, then closes the pop-over. */
  function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (count === null) return;
    const chosenForm = form === anyStory ? null : (form as GoalForm);
    save.mutate({ storiesPerMonth: count, form: chosenForm }, { onSuccess: onClose });
  }

  return (
    <div
      id={id}
      role="group"
      aria-labelledby={`${id}-heading`}
      className="tmc-goal-pop rounded-card border border-border bg-surface p-6 shadow-popover"
    >
      <form
        className="flex flex-col gap-4"
        onSubmit={missingCount.submitWhenReady(handleSubmit)}
        noValidate
      >
        <h3 id={`${id}-heading`} className="m-0 type-subheading text-ink-heading">
          {t('goal.formHeading')}
        </h3>
        <p className="m-0 type-meta text-ink-muted">{t('goal.formIntro')}</p>
        <FormSelect value={form} onChange={setForm} />
        <TextInput
          id={countFieldId}
          label={t('goal.count')}
          hint={t('goal.countHint')}
          inputMode="numeric"
          value={typed}
          onChange={(event) => setTyped(event.target.value)}
          errorMessage={missingCount.isShown ? t('goal.countMissing') : undefined}
          className="max-w-[120px]"
        />
        {save.isError && <Notice tone="error">{t('goal.saveFailed')}</Notice>}
        <GoalFormButtons
          hasGoal={current !== null}
          isSaving={save.isPending}
          onCancel={onClose}
          onRemove={() => save.mutate(null, { onSuccess: onClose })}
        />
      </form>
    </div>
  );
}
