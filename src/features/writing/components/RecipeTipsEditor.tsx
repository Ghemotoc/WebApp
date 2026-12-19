/**
 * RecipeTipsEditor: the Tips box and "The story behind it" at the end of a Recipe chapter
 * (COOK-2a, board K04): short tips, each in its own field with "Add tip" under them, then one
 * longer optional text about where the dish comes from.
 *
 * Board K04's "The story behind it" holds no names or relationships (COOK plan, Robert's answers,
 * 13 Dec 2026), so the field asks only where the dish comes from and why it matters.
 * Who uses it: RecipeFieldsEditor. What it calls: TextInput, Textarea, Button and
 * RecipeRowButtons.
 */
import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { Textarea } from '@/components/ui/Textarea';
import { TextInput } from '@/components/ui/TextInput';
import { ActionIcon } from '@/components/icons/ActionIcon';

import { useFocusAfterAdd } from '../hooks/useFocusAfterAdd';
import type { RecipeFieldsState } from '../hooks/useRecipeFields';
import { moveRow, newRowKey, type TipDraft } from '../lib/recipeDraft';
import { useEditorTranslation } from '../registerEditorTranslations';

import { RecipeRowButtons } from './RecipeRowButtons';

/** The most tips a recipe holds, and the length of each (layout_tips(): 20 of 300). */
const MAXIMUM_TIPS = 20;
const MAXIMUM_TIP_LENGTH = 300;

/** The most characters in "The story behind it" (layout_story_behind(): 4,000). */
const MAXIMUM_STORY_BEHIND_LENGTH = 4000;

/** One tip with its buttons. */
function TipRow(props: { tip: TipDraft; index: number; recipe: RecipeFieldsState }) {
  const { t } = useEditorTranslation();
  const { tip, index, recipe } = props;
  const rowName = t('recipe.tip', { number: index + 1 });
  return (
    <li className="flex flex-col gap-3 border-b border-hairline pb-4">
      <TextInput
        id={`recipe-tip-${tip.key}`}
        label={rowName}
        value={tip.text}
        maxLength={MAXIMUM_TIP_LENGTH}
        autoComplete="off"
        onChange={(event) =>
          recipe.update((current) => ({
            ...current,
            tips: current.tips.map((each) =>
              each.key === tip.key ? { ...each, text: event.target.value } : each,
            ),
          }))
        }
      />
      <RecipeRowButtons
        rowName={rowName}
        index={index}
        count={recipe.draft.tips.length}
        onMove={(step) =>
          recipe.update((current) => ({ ...current, tips: moveRow(current.tips, index, step) }))
        }
        onRemove={() =>
          recipe.update((current) => ({
            ...current,
            tips: current.tips.filter((each) => each.key !== tip.key),
          }))
        }
      />
    </li>
  );
}

/**
 * Renders the Tips box and the story behind the dish.
 *
 * @param props.recipe - the recipe's state (useRecipeFields)
 * @returns the tips with "Add tip", then "The story behind it"
 */
export function RecipeTipsEditor({ recipe }: { recipe: RecipeFieldsState }) {
  const { t } = useEditorTranslation();
  const focusSoon = useFocusAfterAdd();
  const tips = recipe.draft.tips;
  const isFull = tips.length >= MAXIMUM_TIPS;
  /** Adds an empty tip and puts the focus in it. */
  function addTip() {
    if (isFull) return;
    const key = newRowKey();
    recipe.update((current) => ({ ...current, tips: [...current.tips, { key, text: '' }] }));
    focusSoon(`recipe-tip-${key}`);
  }
  return (
    <>
      <section aria-labelledby="recipe-tips-heading" className="flex flex-col gap-4">
        <h2 id="recipe-tips-heading" className="m-0 type-subheading text-ink-heading">
          {t('recipe.tips')}
        </h2>
        {tips.length > 0 && (
          <ol className="m-0 flex list-none flex-col gap-4 p-0">
            {tips.map((tip, index) => (
              <TipRow key={tip.key} tip={tip} index={index} recipe={recipe} />
            ))}
          </ol>
        )}
        <ButtonRow>
          <Button variant="secondary" aria-disabled={isFull} onClick={addTip}>
            <ActionIcon name="plus" aria-hidden="true" />
            {t('recipe.addTip')}
          </Button>
        </ButtonRow>
      </section>
      <Textarea
        id="recipe-story-behind"
        label={t('recipe.storyBehind')}
        hint={t('recipe.storyBehindHint')}
        value={recipe.draft.storyBehind}
        rows={5}
        maxLength={MAXIMUM_STORY_BEHIND_LENGTH}
        onChange={(event) =>
          recipe.update((current) => ({ ...current, storyBehind: event.target.value }))
        }
      />
    </>
  );
}
