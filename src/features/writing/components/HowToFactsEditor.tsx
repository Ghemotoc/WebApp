/**
 * HowToFactsEditor: "Difficulty and time" at the top of a How-to chapter (COOK-3a, board K02):
 * the difficulty (Easy, Some practice, Hard), the time in hours and minutes, and what the guide
 * makes ("4 legs, 45 cm").
 *
 * The time is typed as hours and minutes because projects run longer than recipes ("2 h 30
 * min"); it is saved as one number of minutes (howToDraft's totalMinutesOf()). Nothing is refused
 * while typing; once a publish is refused, Difficulty and Time say what is missing (design books
 * item 9).
 * Who uses it: HowToFieldsEditor. What it calls: Select, TextInput and FieldProblem.
 */
import { FieldProblem } from '@/components/ui/FieldProblem';
import { Select } from '@/components/ui/Select';
import { TextInput } from '@/components/ui/TextInput';
import { DIFFICULTIES } from '@/schemas/layoutFields';

import type { HowToFieldsState } from '../hooks/useHowToFields';
import type { Difficulty, HowToDraft } from '../lib/howToDraft';
import { useEditorTranslation } from '../registerEditorTranslations';

/** The typed fields of the facts. */
type FactField = 'hours' | 'minutes' | 'makes';

/** The difficulty choices: "Pick one" first, then the three levels. */
function useDifficultyOptions() {
  const { t } = useEditorTranslation();
  return [
    { value: '', label: t('howTo.pickDifficulty') },
    ...DIFFICULTIES.map((level) => ({ value: level, label: t(`howTo.levels.${level}`) })),
  ];
}

/** The hours and minutes, with the problem under them once a publish was refused. */
function TimeFields(props: { howTo: HowToFieldsState; change: (f: FactField, v: string) => void }) {
  const { t } = useEditorTranslation();
  const { draft, problems, isShowingProblems } = props.howTo;
  const isMissing = isShowingProblems && problems.missing.includes('time');
  return (
    <fieldset
      className="m-0 flex flex-col gap-2 border-0 p-0"
      aria-describedby={isMissing ? 'how-to-time-problem' : undefined}
    >
      <legend className="type-label text-ink">{t('howTo.time')}</legend>
      <div className="flex flex-wrap gap-4">
        <TextInput
          id="how-to-hours"
          label={t('howTo.hoursField')}
          value={draft.hours}
          inputMode="numeric"
          maxLength={4}
          autoComplete="off"
          className="w-24"
          onChange={(event) => props.change('hours', event.target.value)}
        />
        <TextInput
          id="how-to-minutes"
          label={t('howTo.minutesField')}
          value={draft.minutes}
          inputMode="numeric"
          maxLength={3}
          autoComplete="off"
          className="w-24"
          onChange={(event) => props.change('minutes', event.target.value)}
        />
      </div>
      <FieldProblem id="how-to-time-problem" isShown={isMissing}>
        {t('howTo.missing.time')}
      </FieldProblem>
    </fieldset>
  );
}

/**
 * Renders the facts.
 *
 * @param props.howTo - the guide's state (useHowToFields)
 * @returns the Difficulty drop-down, the time and Makes
 */
export function HowToFactsEditor({ howTo }: { howTo: HowToFieldsState }) {
  const { t } = useEditorTranslation();
  const difficultyOptions = useDifficultyOptions();
  const isDifficultyMissing =
    howTo.isShowingProblems && howTo.problems.missing.includes('difficulty');
  /** One typed field changed. */
  function change(field: FactField, value: string) {
    howTo.update((current): HowToDraft => ({ ...current, [field]: value }));
  }
  return (
    <section aria-labelledby="how-to-facts-heading" className="flex flex-col gap-4">
      <h2 id="how-to-facts-heading" className="m-0 type-subheading text-ink-heading">
        {t('howTo.facts')}
      </h2>
      <div className="flex flex-col gap-2">
        <Select
          id="how-to-difficulty"
          label={t('howTo.difficulty')}
          isLabelVisible
          isLabelAbove
          options={difficultyOptions}
          value={howTo.draft.difficulty}
          descriptionId={isDifficultyMissing ? 'how-to-difficulty-problem' : undefined}
          isInvalid={isDifficultyMissing}
          onChange={(level) =>
            howTo.update((current) => ({ ...current, difficulty: level as Difficulty | '' }))
          }
        />
        <FieldProblem id="how-to-difficulty-problem" isShown={isDifficultyMissing}>
          {t('howTo.missing.difficulty')}
        </FieldProblem>
      </div>
      <TimeFields howTo={howTo} change={change} />
      <TextInput
        id="how-to-makes"
        label={t('howTo.makes')}
        hint={t('howTo.makesHint')}
        value={howTo.draft.makes}
        maxLength={120}
        autoComplete="off"
        onChange={(event) => change('makes', event.target.value)}
      />
    </section>
  );
}
