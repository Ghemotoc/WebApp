/**
 * MoodPickerField: the story's moods, at most two, ticked from twelve chips (MOODS-1; Robert,
 * 17 Dec 2026, proposal 3 of the genres and tags doc). Moods are picked, never typed, so every
 * story uses the same words people search with ("sad", "cosy", "scary").
 *
 * Who shows it: NewStoryBasicsStep (the wizard's step 2, poems included: "sad poems" is a
 * search) and CategoryTagsSection (story settings). What it calls: useMoods for the list.
 * Each chip shows the mood's line icon (MoodIcon) before its name. The chips are toggle buttons (Chip: aria-pressed and a tick, never colour alone). While two are
 * ticked, the others stay pressable but say how to pick another (DoD: no greyed-out choices).
 */
import { useId } from 'react';
import { useTranslation } from 'react-i18next';

import { MoodIcon } from '@/components/icons/MoodIcon';
import { Chip } from '@/components/ui/Chip';
import { FieldProblem } from '@/components/ui/FieldProblem';
import { MAXIMUM_STORY_MOODS } from '@/schemas/story';

import { moodName } from '../api/moods';
import { useMoods } from '../hooks/useMoods';
import { toggledMoods } from '../lib/moodChoices';

/** What the field needs. */
interface MoodPickerFieldProps {
  /** The ticked moods' slugs, in the order ticked. */
  moodSlugs: string[];
  /** Called with the new list. */
  onChange: (moodSlugs: string[]) => void;
  /** The form's message for this field, already in words; none when it is fine. */
  errorMessage?: string;
}

/**
 * Renders the label, the twelve chips and the hint.
 *
 * @returns the field
 */
export function MoodPickerField({ moodSlugs, onChange, errorMessage }: MoodPickerFieldProps) {
  const { t, i18n } = useTranslation('writing');
  const fieldId = useId();
  const { moods, loadFailed } = useMoods();
  const isFull = moodSlugs.length >= MAXIMUM_STORY_MOODS;
  // Step 1: the hint says how many may be picked, or how to swap once two are ticked.
  const hint = isFull
    ? t('moods.full', { max: MAXIMUM_STORY_MOODS })
    : t('moods.hint', { max: MAXIMUM_STORY_MOODS });
  return (
    <div
      role="group"
      aria-labelledby={`${fieldId}-label`}
      aria-describedby={`${fieldId}-hint`}
      className="flex flex-col gap-3"
    >
      <p id={`${fieldId}-label`} className="m-0 type-label font-semibold text-ink-heading">
        {t('moods.label')}{' '}
        <span className="type-meta font-normal text-ink-muted">{t('newStory.optional')}</span>
      </p>
      {/* Step 2: one chip per mood, in the list's order. */}
      <ul aria-label={t('moods.groupLabel')} className="m-0 flex list-none flex-wrap gap-2 p-0">
        {moods.map((mood) => (
          <li key={mood.slug}>
            <Chip
              isPressed={moodSlugs.includes(mood.slug)}
              onPressedChange={() => {
                const next = toggledMoods(moodSlugs, mood.slug);
                if (next !== null) onChange(next);
              }}
            >
              {/* The mood's 14 px line icon beside its name (DESIGN, 18 Dec 2026). */}
              <span className="inline-flex items-center gap-2">
                <MoodIcon moodSlug={mood.slug} size={14} />
                {moodName(mood, i18n.language)}
              </span>
            </Chip>
          </li>
        ))}
      </ul>
      <p id={`${fieldId}-hint`} className="m-0 type-meta text-ink-muted" aria-live="polite">
        {hint}
      </p>
      <FieldProblem id={`${fieldId}-load`} isShown={loadFailed}>
        {t('moods.loadFailed')}
      </FieldProblem>
      <FieldProblem id={`${fieldId}-error`} isShown={errorMessage !== undefined}>
        {errorMessage}
      </FieldProblem>
    </div>
  );
}
