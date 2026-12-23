/**
 * RecipeFieldsEditor: what the paper shows in place of the text when a chapter's layout is Recipe
 * (COOK-2a, board K04): the list of what is missing (only after a refused publish), then the
 * photo of the dish (S1-E3-14), Serves and times, Ingredients, Steps, Tips and The story behind it.
 *
 * The chapter's text is written from these boxes on every save (useRecipeFields), so the writer
 * never types Markdown for a recipe. The allergen and diet ticks sit in the right column instead
 * (RecipeTicksBox), as board K04 draws "This recipe".
 * Who uses it: ChapterEditorPage (passed to EditorPaper as `recipeEditor`). What it calls:
 * LayoutPhotoSection, RecipeFactsEditor, IngredientRowsEditor, RecipeStepsEditor and RecipeTipsEditor.
 */
import type { RecipeFieldsState } from '../hooks/useRecipeFields';
import { useEditorTranslation } from '../registerEditorTranslations';

import { IngredientRowsEditor } from './IngredientRowsEditor';
import { LayoutPhotoSection } from './LayoutPhotoSection';
import { MissingPartsList } from './MissingPartsList';
import { RecipeFactsEditor } from './RecipeFactsEditor';
import { RecipeStepsEditor } from './RecipeStepsEditor';
import { RecipeTipsEditor } from './RecipeTipsEditor';

/** After a refused publish: what still has to be filled in, as a list at the top. */
function MissingRecipeParts({ recipe }: { recipe: RecipeFieldsState }) {
  const { t } = useEditorTranslation();
  const { missing, emptySteps } = recipe.problems;
  if (!recipe.isShowingProblems) return null;
  return (
    <MissingPartsList
      title={t('recipe.missingTitle')}
      parts={[
        ...missing.map((part) => t(`recipe.missing.${part}`)),
        ...emptySteps.map((number) => t('recipe.stepEmpty', { number })),
      ]}
    />
  );
}

/**
 * Renders the recipe's boxes.
 *
 * @param props.recipe - the recipe's state (useRecipeFields)
 * @returns the boxes, top to bottom in the order readers see them
 */
export function RecipeFieldsEditor({ recipe }: { recipe: RecipeFieldsState }) {
  const { t } = useEditorTranslation();
  return (
    <div className="mt-6 flex flex-col gap-8" aria-label={t('recipe.label')} role="group">
      <MissingRecipeParts recipe={recipe} />
      <LayoutPhotoSection
        id="recipe-photo"
        heading={t('recipe.photo')}
        hint={t('recipe.photoHint')}
        picture={recipe.draft.picture}
        onChange={(picture) => recipe.update((current) => ({ ...current, picture }))}
      />
      <RecipeFactsEditor recipe={recipe} />
      <IngredientRowsEditor recipe={recipe} />
      <RecipeStepsEditor recipe={recipe} />
      <RecipeTipsEditor recipe={recipe} />
    </div>
  );
}
