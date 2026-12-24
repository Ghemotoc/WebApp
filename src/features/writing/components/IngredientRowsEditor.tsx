/**
 * IngredientRowsEditor: the Ingredients box of a Recipe chapter (COOK-2a, board K04): rows of
 * amount, unit, ingredient and note, with group headings between them ("Dough", "Filling"), and
 * "Add ingredient" and "Add group heading" under the list.
 *
 * The unit is a drop-down of the units readers can scale (g, kg, ml, dl, l, tsp, tbsp, cup, piece) or
 * "to taste"; a row with no amount never scales (COOK plan, K01). A unit saved before that is not
 * in the list stays as an extra choice, so nothing a writer wrote is lost. Each row has Move up,
 * Move down and Remove (RecipeRowButtons).
 * Who uses it: RecipeFieldsEditor. What it calls: TextInput, Select, Button, FieldProblem,
 * RecipeRowButtons and moveRow().
 */
import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { FieldProblem } from '@/components/ui/FieldProblem';
import { Select } from '@/components/ui/Select';
import { TextInput } from '@/components/ui/TextInput';
import { ActionIcon } from '@/components/icons/ActionIcon';
import { RECIPE_UNITS } from '@/lib/recipe-amounts';

import { useFocusAfterAdd } from '../hooks/useFocusAfterAdd';
import type { RecipeFieldsState } from '../hooks/useRecipeFields';
import {
  moveRow,
  newRowKey,
  type IngredientDraft,
  type IngredientItemDraft,
} from '../lib/recipeDraft';
import { useEditorTranslation } from '../registerEditorTranslations';

import { RecipeRowButtons } from './RecipeRowButtons';

/** The most rows the list holds (layout_ingredients(): 100). */
const MAXIMUM_INGREDIENT_ROWS = 100;

/** The unit choices: none, the scalable units and "to taste", plus an older unit if the row has one. */
function useUnitOptions(currentUnit: string) {
  const { t } = useEditorTranslation();
  const options = [
    { value: '', label: t('recipe.noUnit') },
    ...RECIPE_UNITS.map((unit) => ({ value: unit, label: t(`recipe.unitNames.${unit}`) })),
  ];
  const isKnown = options.some((option) => option.value === currentUnit);
  return isKnown ? options : [...options, { value: currentUnit, label: currentUnit }];
}

/** One amount row's four fields. */
function IngredientItemFields(props: {
  row: IngredientItemDraft;
  rowName: string;
  onChange: (next: IngredientItemDraft) => void;
}) {
  const { t } = useEditorTranslation();
  const { row, rowName } = props;
  const unitOptions = useUnitOptions(row.unit);
  const fieldId = `recipe-ingredient-${row.key}`;
  return (
    <fieldset className="m-0 flex flex-wrap items-start gap-4 border-0 p-0">
      <legend className="sr-only">{rowName}</legend>
      <TextInput
        id={`${fieldId}-quantity`}
        label={t('recipe.quantity')}
        hint={t('recipe.quantityHint')}
        value={row.quantity}
        inputMode="decimal"
        maxLength={12}
        autoComplete="off"
        className="w-28"
        onChange={(event) => props.onChange({ ...row, quantity: event.target.value })}
      />
      <Select
        id={`${fieldId}-unit`}
        label={t('recipe.unit')}
        isLabelVisible
        isLabelAbove
        options={unitOptions}
        value={row.unit}
        onChange={(unit) => props.onChange({ ...row, unit })}
      />
      <TextInput
        id={`${fieldId}-item`}
        label={t('recipe.item')}
        value={row.item}
        maxLength={120}
        autoComplete="off"
        onChange={(event) => props.onChange({ ...row, item: event.target.value })}
      />
      <TextInput
        id={`${fieldId}-note`}
        label={t('recipe.note')}
        value={row.note}
        maxLength={120}
        autoComplete="off"
        onChange={(event) => props.onChange({ ...row, note: event.target.value })}
      />
    </fieldset>
  );
}

/** One row: a group heading or an amount row, with its move and remove buttons. */
function IngredientRow(props: { row: IngredientDraft; index: number; recipe: RecipeFieldsState }) {
  const { t } = useEditorTranslation();
  const { row, index, recipe } = props;
  const count = recipe.draft.ingredients.length;
  const rowName =
    row.kind === 'heading'
      ? t('recipe.headingRow', { number: index + 1 })
      : t('recipe.ingredientRow', { number: index + 1 });
  /** This row changed: the list with the new row in its place. */
  function replace(next: IngredientDraft) {
    recipe.update((current) => ({
      ...current,
      ingredients: current.ingredients.map((each) => (each.key === row.key ? next : each)),
    }));
  }
  return (
    <li className="flex flex-col gap-3 border-b border-hairline pb-4">
      {row.kind === 'heading' ? (
        <TextInput
          id={`recipe-ingredient-${row.key}-heading`}
          label={t('recipe.heading')}
          hint={t('recipe.headingHint')}
          value={row.heading}
          maxLength={80}
          autoComplete="off"
          onChange={(event) => replace({ ...row, heading: event.target.value })}
        />
      ) : (
        <IngredientItemFields row={row} rowName={rowName} onChange={replace} />
      )}
      <RecipeRowButtons
        rowName={rowName}
        index={index}
        count={count}
        onMove={(step) =>
          recipe.update((current) => ({
            ...current,
            ingredients: moveRow(current.ingredients, index, step),
          }))
        }
        onRemove={() =>
          recipe.update((current) => ({
            ...current,
            ingredients: current.ingredients.filter((each) => each.key !== row.key),
          }))
        }
      />
    </li>
  );
}

/**
 * Renders the Ingredients box.
 *
 * @param props.recipe - the recipe's state (useRecipeFields)
 * @returns the heading, the rows and the two add buttons
 */
export function IngredientRowsEditor({ recipe }: { recipe: RecipeFieldsState }) {
  const { t } = useEditorTranslation();
  const focusSoon = useFocusAfterAdd();
  const rows = recipe.draft.ingredients;
  const isMissing = recipe.isShowingProblems && recipe.problems.missing.includes('ingredients');
  const isFull = rows.length >= MAXIMUM_INGREDIENT_ROWS;
  /** Adds an amount row or a heading at the end and puts the focus in it. */
  function add(kind: 'item' | 'heading') {
    if (isFull) return;
    const key = newRowKey();
    const row: IngredientDraft =
      kind === 'heading'
        ? { key, kind, heading: '' }
        : { key, kind, quantity: '', unit: '', item: '', note: '' };
    recipe.update((current) => ({ ...current, ingredients: [...current.ingredients, row] }));
    focusSoon(`recipe-ingredient-${key}-${kind === 'heading' ? 'heading' : 'quantity'}`);
  }
  return (
    <section aria-labelledby="recipe-ingredients-heading" className="flex flex-col gap-4">
      <h2 id="recipe-ingredients-heading" className="m-0 type-subheading text-ink-heading">
        {t('recipe.ingredients')}
      </h2>
      <FieldProblem id="recipe-ingredients-problem" isShown={isMissing}>
        {t('recipe.missing.ingredients')}
      </FieldProblem>
      {rows.length > 0 && (
        <ol className="m-0 flex list-none flex-col gap-4 p-0">
          {rows.map((row, index) => (
            <IngredientRow key={row.key} row={row} index={index} recipe={recipe} />
          ))}
        </ol>
      )}
      <ButtonRow>
        <Button
          variant="secondary"
          aria-describedby={isMissing ? 'recipe-ingredients-problem' : undefined}
          aria-disabled={isFull}
          onClick={() => add('item')}
        >
          <ActionIcon name="plus" aria-hidden="true" />
          {t('recipe.addIngredient')}
        </Button>
        <Button variant="secondary" aria-disabled={isFull} onClick={() => add('heading')}>
          {t('recipe.addHeading')}
        </Button>
      </ButtonRow>
    </section>
  );
}
