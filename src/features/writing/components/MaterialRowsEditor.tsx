/**
 * MaterialRowsEditor: the Materials box of a How-to chapter (COOK-3a, board K02): rows of amount,
 * unit, material and note, and "Add material" under the list.
 *
 * Unlike a recipe's units, a material's unit is typed ("sheet", "m", "roll"): projects measure in
 * too many ways for a list, and guides don't scale. Each row has Move up, Move down and Remove
 * (RecipeRowButtons). Readers see the materials as a list they can tick (COOK-3b).
 * Who uses it: HowToFieldsEditor. What it calls: TextInput, Button, FieldProblem,
 * RecipeRowButtons and moveRow().
 */
import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { FieldProblem } from '@/components/ui/FieldProblem';
import { TextInput } from '@/components/ui/TextInput';
import { ActionIcon } from '@/components/icons/ActionIcon';

import { useFocusAfterAdd } from '../hooks/useFocusAfterAdd';
import type { HowToFieldsState } from '../hooks/useHowToFields';
import { MAXIMUM_MATERIALS, type MaterialDraft } from '../lib/howToDraft';
import { moveRow, newRowKey } from '../lib/recipeDraft';
import { useEditorTranslation } from '../registerEditorTranslations';

import { RecipeRowButtons } from './RecipeRowButtons';

/** One row's four fields. */
function MaterialFields(props: {
  row: MaterialDraft;
  rowName: string;
  onChange: (next: MaterialDraft) => void;
}) {
  const { t } = useEditorTranslation();
  const { row, rowName } = props;
  const fieldId = `how-to-material-${row.key}`;
  return (
    <fieldset className="m-0 flex flex-wrap items-start gap-4 border-0 p-0">
      <legend className="sr-only">{rowName}</legend>
      <TextInput
        id={`${fieldId}-quantity`}
        label={t('howTo.quantity')}
        hint={t('howTo.quantityHint')}
        value={row.quantity}
        inputMode="decimal"
        maxLength={12}
        autoComplete="off"
        className="w-28"
        onChange={(event) => props.onChange({ ...row, quantity: event.target.value })}
      />
      <TextInput
        id={`${fieldId}-unit`}
        label={t('howTo.unit')}
        hint={t('howTo.unitHint')}
        value={row.unit}
        maxLength={30}
        autoComplete="off"
        className="w-32"
        onChange={(event) => props.onChange({ ...row, unit: event.target.value })}
      />
      <TextInput
        id={`${fieldId}-item`}
        label={t('howTo.item')}
        value={row.item}
        maxLength={120}
        autoComplete="off"
        onChange={(event) => props.onChange({ ...row, item: event.target.value })}
      />
      <TextInput
        id={`${fieldId}-note`}
        label={t('howTo.note')}
        value={row.note}
        maxLength={120}
        autoComplete="off"
        onChange={(event) => props.onChange({ ...row, note: event.target.value })}
      />
    </fieldset>
  );
}

/** One row with its move and remove buttons. */
function MaterialRow(props: { row: MaterialDraft; index: number; howTo: HowToFieldsState }) {
  const { t } = useEditorTranslation();
  const { row, index, howTo } = props;
  const rowName = t('howTo.materialRow', { number: index + 1 });
  return (
    <li className="flex flex-col gap-3 border-b border-hairline pb-4">
      <MaterialFields
        row={row}
        rowName={rowName}
        onChange={(next) =>
          howTo.update((current) => ({
            ...current,
            materials: current.materials.map((each) => (each.key === row.key ? next : each)),
          }))
        }
      />
      <RecipeRowButtons
        rowName={rowName}
        index={index}
        count={howTo.draft.materials.length}
        onMove={(step) =>
          howTo.update((current) => ({
            ...current,
            materials: moveRow(current.materials, index, step),
          }))
        }
        onRemove={() =>
          howTo.update((current) => ({
            ...current,
            materials: current.materials.filter((each) => each.key !== row.key),
          }))
        }
      />
    </li>
  );
}

/**
 * Renders the Materials box.
 *
 * @param props.howTo - the guide's state (useHowToFields)
 * @returns the heading, the rows and "Add material"
 */
export function MaterialRowsEditor({ howTo }: { howTo: HowToFieldsState }) {
  const { t } = useEditorTranslation();
  const focusSoon = useFocusAfterAdd();
  const rows = howTo.draft.materials;
  const isMissing = howTo.isShowingProblems && howTo.problems.missing.includes('materials');
  const isFull = rows.length >= MAXIMUM_MATERIALS;
  /** Adds an empty row at the end and puts the focus in its amount. */
  function add() {
    if (isFull) return;
    const key = newRowKey();
    const row: MaterialDraft = { key, quantity: '', unit: '', item: '', note: '' };
    howTo.update((current) => ({ ...current, materials: [...current.materials, row] }));
    focusSoon(`how-to-material-${key}-quantity`);
  }
  return (
    <section aria-labelledby="how-to-materials-heading" className="flex flex-col gap-4">
      <h2 id="how-to-materials-heading" className="m-0 type-subheading text-ink-heading">
        {t('howTo.materials')}
      </h2>
      <FieldProblem id="how-to-materials-problem" isShown={isMissing}>
        {t('howTo.missing.materials')}
      </FieldProblem>
      {rows.length > 0 && (
        <ol className="m-0 flex list-none flex-col gap-4 p-0">
          {rows.map((row, index) => (
            <MaterialRow key={row.key} row={row} index={index} howTo={howTo} />
          ))}
        </ol>
      )}
      <ButtonRow>
        <Button
          variant="secondary"
          aria-describedby={isMissing ? 'how-to-materials-problem' : undefined}
          aria-disabled={isFull}
          onClick={add}
        >
          <ActionIcon name="plus" aria-hidden="true" />
          {t('howTo.addMaterial')}
        </Button>
      </ButtonRow>
    </section>
  );
}
