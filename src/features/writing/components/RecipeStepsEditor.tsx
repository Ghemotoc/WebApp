/**
 * RecipeStepsEditor: the Steps box of a Recipe chapter (COOK-2a, board K04): numbered steps, each
 * a text box with an optional timer in minutes and an optional photo (S1-E3-14), and "Add step"
 * under the list.
 *
 * Readers see the steps as a numbered list and, in the cook view, one step at a time with its
 * timer (COOK-4, board K03). A step left empty is dropped when saved, but publishing is refused
 * while one is empty: once the writer tries, the step says "Step 3 is empty. Write it or remove
 * it." beside it (board K04). Switching a written chapter to Recipe turns its paragraphs into
 * steps, and a note above the list says so.
 * Who uses it: RecipeFieldsEditor. What it calls: Textarea, TextInput, Button, Notice,
 * LayoutPictureField, RecipeRowButtons and moveRow().
 */
import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { FieldProblem } from '@/components/ui/FieldProblem';
import { Notice } from '@/components/ui/Notice';
import { Textarea } from '@/components/ui/Textarea';
import { TextInput } from '@/components/ui/TextInput';
import { ActionIcon } from '@/components/icons/ActionIcon';

import { useFocusAfterAdd } from '../hooks/useFocusAfterAdd';
import type { RecipeFieldsState } from '../hooks/useRecipeFields';
import {
  MAXIMUM_RECIPE_STEPS,
  MAXIMUM_STEP_LENGTH,
  moveRow,
  newRowKey,
  type StepDraft,
} from '../lib/recipeDraft';
import { useEditorTranslation } from '../registerEditorTranslations';

import { LayoutPictureField } from './LayoutPictureField';
import { RecipeRowButtons } from './RecipeRowButtons';

/** One step: its words, its timer, its photo and its buttons. */
function StepRow(props: { step: StepDraft; index: number; recipe: RecipeFieldsState }) {
  const { t } = useEditorTranslation();
  const { step, index, recipe } = props;
  const number = index + 1;
  const rowName = t('recipe.step', { number });
  const isEmpty = recipe.isShowingProblems && recipe.problems.emptySteps.includes(number);
  /** One field of this step changed. */
  function change(next: Partial<StepDraft>) {
    recipe.update((current) => ({
      ...current,
      steps: current.steps.map((each) => (each.key === step.key ? { ...each, ...next } : each)),
    }));
  }
  return (
    <li className="flex flex-col gap-3 border-b border-hairline pb-4">
      <Textarea
        id={`recipe-step-${step.key}`}
        label={rowName}
        value={step.text}
        rows={3}
        maxLength={MAXIMUM_STEP_LENGTH}
        errorMessage={isEmpty ? t('recipe.stepEmpty', { number }) : undefined}
        onChange={(event) => change({ text: event.target.value })}
      />
      <TextInput
        id={`recipe-step-${step.key}-timer`}
        label={t('recipe.timer')}
        hint={t('recipe.timerHint')}
        value={step.timer}
        inputMode="numeric"
        maxLength={5}
        autoComplete="off"
        className="w-24"
        onChange={(event) => change({ timer: event.target.value })}
      />
      <LayoutPictureField
        id={`recipe-step-${step.key}-picture`}
        rowName={rowName}
        picture={step.picture}
        onChange={(picture) => change({ picture })}
      />
      <RecipeRowButtons
        rowName={rowName}
        index={index}
        count={recipe.draft.steps.length}
        onMove={(direction) =>
          recipe.update((current) => ({
            ...current,
            steps: moveRow(current.steps, index, direction),
          }))
        }
        onRemove={() =>
          recipe.update((current) => ({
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
 * @param props.recipe - the recipe's state (useRecipeFields)
 * @returns the heading, the steps and "Add step"
 */
export function RecipeStepsEditor({ recipe }: { recipe: RecipeFieldsState }) {
  const { t } = useEditorTranslation();
  const focusSoon = useFocusAfterAdd();
  const steps = recipe.draft.steps;
  const isMissing = recipe.isShowingProblems && recipe.problems.missing.includes('steps');
  const isFull = steps.length >= MAXIMUM_RECIPE_STEPS;
  /** Adds an empty step at the end and puts the focus in it. */
  function addStep() {
    if (isFull) return;
    const key = newRowKey();
    recipe.update((current) => ({
      ...current,
      steps: [...current.steps, { key, text: '', timer: '', picture: null }],
    }));
    focusSoon(`recipe-step-${key}`);
  }
  return (
    <section aria-labelledby="recipe-steps-heading" className="flex flex-col gap-4">
      <h2 id="recipe-steps-heading" className="m-0 type-subheading text-ink-heading">
        {t('recipe.steps')}
      </h2>
      {recipe.cameFromText && <Notice tone="info">{t('recipe.fromText')}</Notice>}
      <FieldProblem id="recipe-steps-problem" isShown={isMissing}>
        {t('recipe.missing.steps')}
      </FieldProblem>
      {steps.length > 0 && (
        <ol className="m-0 flex list-none flex-col gap-4 p-0">
          {steps.map((step, index) => (
            <StepRow key={step.key} step={step} index={index} recipe={recipe} />
          ))}
        </ol>
      )}
      <ButtonRow>
        <Button
          variant="secondary"
          aria-describedby={isMissing ? 'recipe-steps-problem' : undefined}
          aria-disabled={isFull}
          onClick={addStep}
        >
          <ActionIcon name="plus" aria-hidden="true" />
          {t('recipe.addStep')}
        </Button>
      </ButtonRow>
    </section>
  );
}
