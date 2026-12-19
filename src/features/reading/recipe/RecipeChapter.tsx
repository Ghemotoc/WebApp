/**
 * RecipeChapter: a Recipe chapter in the reader (COOK-2b, board K01), drawn from its fields in
 * place of the Markdown text: the facts row, Ingredients with the servings scaler and ticks,
 * numbered Steps with timers, then Tips, The story behind it, the allergen and diet line and the
 * fixed food safety line.
 *
 * A lazy chunk (with its own "recipes" texts), so the chapter reader's first download doesn't
 * grow for every chapter. When the fields can't be read, or hold neither ingredients nor steps,
 * the chapter's Markdown text shows instead (`fallback`): it is written from the same fields on
 * every save (COOK-2a), so nothing is lost. Right-click, copy, cut and dragging are off as on any
 * writer's text (useCopyProtection).
 * Who uses it: ReadingPaper's ChapterTextBlock, through React.lazy. What it calls: the parts in
 * this folder and readRecipeFields().
 */
import { useRef, useState, type ReactNode } from 'react';

import { useCopyProtection } from '../hooks/useCopyProtection';
import { useRecipeTranslation } from '../registerRecipeTranslations';

import { readRecipeFields, recipeServes } from './recipeReading';
import { RecipeFactsRow } from './RecipeFactsRow';
import { RecipeIngredients } from './RecipeIngredients';
import { RecipeNotes } from './RecipeNotes';
import { RecipeSteps } from './RecipeSteps';

/** What the recipe view needs. */
export interface RecipeChapterProps {
  chapterId: string;
  /** get_chapter()'s layout_fields, unread. */
  layoutFields: unknown;
  /** The writer's pen name or @username, under The story behind it. */
  writerName: string;
  /** What shows when the fields can't be used: the chapter's own text. */
  fallback: ReactNode;
}

/**
 * Renders the recipe, or the fallback.
 *
 * @returns the recipe sections inside a protected box
 */
export default function RecipeChapter(props: RecipeChapterProps) {
  const { t } = useRecipeTranslation();
  const boxRef = useRef<HTMLDivElement>(null);
  const fields = readRecipeFields(props.layoutFields);
  const writtenServes = fields === null ? 0 : recipeServes(fields);
  // The reader's servings start at the recipe's own number (board K01's scaler).
  const [chosenServes, setChosenServes] = useState(writtenServes);
  useCopyProtection(boxRef, false);
  if (fields === null) return <>{props.fallback}</>;
  return (
    <div ref={boxRef} data-protected-text="" role="group" aria-label={t('label')}>
      <RecipeFactsRow fields={fields} />
      <RecipeIngredients
        chapterId={props.chapterId}
        fields={fields}
        recipeServes={writtenServes}
        chosenServes={chosenServes}
        onServesChange={setChosenServes}
      />
      <RecipeSteps steps={fields.steps} />
      <RecipeNotes fields={fields} writerName={props.writerName} />
    </div>
  );
}
