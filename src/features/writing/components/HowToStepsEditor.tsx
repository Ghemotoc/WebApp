/**
 * HowToStepsEditor: the Steps box of a How-to chapter (COOK-3a, board K02): numbered steps, each
 * a text box with an optional check line ("the seam lies flat") and an optional photo (S1-E3-14),
 * and "Add step" under the list.
 *
 * Readers tick each step as they go (COOK-3b), and the check line tells them the step is done. A
 * step left empty is dropped when saved, but publishing is refused while one is empty: once the
 * writer tries, the step says "Step 3 is empty. Write it or remove it." beside it. Switching a
 * written chapter to How-to turns its paragraphs into steps, and a note above the list says so.
 * Who uses it: HowToFieldsEditor. What it calls: Textarea, TextInput, Button, Notice,
 * FieldProblem, LayoutPictureField, RecipeRowButtons and moveRow().
 */
import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { FieldProblem } from '@/components/ui/FieldProblem';
import { Notice } from '@/components/ui/Notice';
import { Textarea } from '@/components/ui/Textarea';
import { TextInput } from '@/components/ui/TextInput';
import { ActionIcon } from '@/components/icons/ActionIcon';

import { useFocusAfterAdd } from '../hooks/useFocusAfterAdd';
import type { HowToFieldsState } from '../hooks/useHowToFields';
import { MAXIMUM_HOW_TO_STEPS, type HowToStepDraft } from '../lib/howToDraft';
import { MAXIMUM_STEP_LENGTH, moveRow, newRowKey } from '../lib/recipeDraft';
import { useEditorTranslation } from '../registerEditorTranslations';

import { LayoutPictureField } from './LayoutPictureField';
import { RecipeRowButtons } from './RecipeRowButtons';

/** The most characters a check line takes (the schema's 300). */
const MAXIMUM_CHECK_LENGTH = 300;

/** One step: its words, its check line, its photo and its buttons. */
function StepRow(props: { step: HowToStepDraft; index: number; howTo: HowToFieldsState }) {
  const { t } = useEditorTranslation();
  const { step, index, howTo } = props;
  const number = index + 1;
  const rowName = t('howTo.step', { number });
  const isEmpty = howTo.isShowingProblems && howTo.problems.emptySteps.includes(number);
  /** One field of this step changed. */
  function change(next: Partial<HowToStepDraft>) {
    howTo.update((current) => ({
      ...current,
      steps: current.steps.map((each) => (each.key === step.key ? { ...each, ...next } : each)),
    }));
  }
  return (
    <li className="flex flex-col gap-3 border-b border-hairline pb-4">
      <Textarea
        id={`how-to-step-${step.key}`}
        label={rowName}
        value={step.text}
        rows={3}
        maxLength={MAXIMUM_STEP_LENGTH}
        errorMessage={isEmpty ? t('howTo.stepEmpty', { number }) : undefined}
        onChange={(event) => change({ text: event.target.value })}
      />
      <TextInput
        id={`how-to-step-${step.key}-check`}
        label={t('howTo.check')}
        hint={t('howTo.checkHint')}
        value={step.check}
        maxLength={MAXIMUM_CHECK_LENGTH}
        autoComplete="off"
        onChange={(event) => change({ check: event.target.value })}
      />
      <LayoutPictureField
        id={`how-to-step-${step.key}-picture`}
        rowName={rowName}
        picture={step.picture}
        onChange={(picture) => change({ picture })}
      />
      <RecipeRowButtons
        rowName={rowName}
        index={index}
        count={howTo.draft.steps.length}
        onMove={(direction) =>
          howTo.update((current) => ({
            ...current,
            steps: moveRow(current.steps, index, direction),
          }))
        }
        onRemove={() =>
          howTo.update((current) => ({
            ...current,
            steps: current.steps.filter((each) => each.key !== step.key),
          }))
        }
      />
    </li>
  );
}

/**
 * Renders the Steps box.
 *
 * @param props.howTo - the guide's state (useHowToFields)
 * @returns the heading, the steps and "Add step"
 */
export function HowToStepsEditor({ howTo }: { howTo: HowToFieldsState }) {
  const { t } = useEditorTranslation();
  const focusSoon = useFocusAfterAdd();
  const steps = howTo.draft.steps;
  const isMissing = howTo.isShowingProblems && howTo.problems.missing.includes('steps');
  const isFull = steps.length >= MAXIMUM_HOW_TO_STEPS;
  /** Adds an empty step at the end and puts the focus in it. */
  function addStep() {
    if (isFull) return;
    const key = newRowKey();
    howTo.update((current) => ({
      ...current,
      steps: [...current.steps, { key, text: '', check: '', picture: null }],
    }));
    focusSoon(`how-to-step-${key}`);
  }
  return (
    <section aria-labelledby="how-to-steps-heading" className="flex flex-col gap-4">
      <h2 id="how-to-steps-heading" className="m-0 type-subheading text-ink-heading">
        {t('howTo.steps')}
      </h2>
      {howTo.cameFromText && <Notice tone="info">{t('howTo.fromText')}</Notice>}
      <FieldProblem id="how-to-steps-problem" isShown={isMissing}>
        {t('howTo.missing.steps')}
      </FieldProblem>
      {steps.length > 0 && (
        <ol className="m-0 flex list-none flex-col gap-4 p-0">
          {steps.map((step, index) => (
            <StepRow key={step.key} step={step} index={index} howTo={howTo} />
          ))}
        </ol>
      )}
      <ButtonRow>
        <Button
          variant="secondary"
          aria-describedby={isMissing ? 'how-to-steps-problem' : undefined}
          aria-disabled={isFull}
          onClick={addStep}
        >
          <ActionIcon name="plus" aria-hidden="true" />
          {t('howTo.addStep')}
        </Button>
      </ButtonRow>
    </section>
  );
}
