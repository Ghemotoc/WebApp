/**
 * RecipeChapter: a Recipe chapter in the reader (COOK-2b, board K01), drawn from its fields in
 * place of the Markdown text: the photo of the dish (S1-E3-14), the facts row, Ingredients with the servings scaler and ticks,
 * numbered Steps with timers, then Tips, The story behind it, the allergen and diet line and the
 * fixed food safety line. "Open cook view" shows the steps one at a time (COOK-4a, board K03);
 * its step is kept on this device for 12 hours, so after a reload the view opens again on the
 * same step, and Exit cook view brings the reader back to that step in the chapter. Print puts
 * the recipe on one A4 page at the chosen servings (COOK-4b, board K07; RecipePrintSheet).
 *
 * A lazy chunk (with its own "recipes" texts), so the chapter reader's first download doesn't
 * grow for every chapter. When the fields can't be read, or hold neither ingredients nor steps,
 * the chapter's Markdown text shows instead (`fallback`): it is written from the same fields on
 * every save (COOK-2a), so nothing is lost. Right-click, copy, cut and dragging are off as on any
 * writer's text (useCopyProtection).
 * Who uses it: ReadingPaper's RecipeOrText, through React.lazy. What it calls: the parts in
 * this folder, readRecipeFields() and the cook view memory.
 */
import { useRef, useState, type ReactNode } from 'react';

import { useCopyProtection } from '../hooks/useCopyProtection';
import { useRecipeTranslation } from '../registerRecipeTranslations';

import { LayoutPictureView, type ChapterPictures } from './LayoutPictureView';
import { readRecipeFields, recipeServes } from './recipeReading';
import { RecipeFactsRow } from './RecipeFactsRow';
import { RecipeIngredients } from './RecipeIngredients';
import { RecipeNotes } from './RecipeNotes';
import { RecipePrintSheet, type RecipeBook } from './RecipePrintSheet';
import { CookView } from './CookView';
import { readCookViewMemory, recipeStepId, saveCookViewMemory } from './cookViewMemory';
import { RecipeSteps } from './RecipeSteps';

/** What the recipe view needs. */
export interface RecipeChapterProps {
  chapterId: string;
  /** get_chapter()'s layout_fields, unread. */
  layoutFields: unknown;
  /** The chapter's pictures with their check state and address, by ID. */
  pictures: ChapterPictures;
  /** The chapter's title, in the cook view's bar and on the printed sheet. */
  chapterTitle: string;
  /** The book, its writer's @username and the recipe's number, for the printed sheet. */
  book: RecipeBook;
  /** The writer's pen name or @username, under The story behind it. */
  writerName: string;
  /** What shows when the fields can't be used: the chapter's own text. */
  fallback: ReactNode;
}

/**
 * The cook view's state: open or not and the step, both kept on this device (cookViewMemory).
 * A view left open less than 12 hours ago opens again on load, on the same step.
 *
 * @param chapterId - the chapter's ID
 * @returns isOpen, step and the open, goTo and exit actions
 */
function useCookView(chapterId: string) {
  const [remembered] = useState(() => readCookViewMemory(chapterId));
  const [isOpen, setIsOpen] = useState(remembered?.isOpen ?? false);
  const [step, setStep] = useState(remembered?.step ?? 0);
  return {
    isOpen,
    step,
    open: () => {
      setIsOpen(true);
      saveCookViewMemory(chapterId, step, true);
    },
    goTo: (next: number) => {
      setStep(next);
      saveCookViewMemory(chapterId, next, true);
    },
    // Back to the chapter, scrolled to the step the reader was on (board K03).
    exit: () => {
      setIsOpen(false);
      saveCookViewMemory(chapterId, step, false);
      document.getElementById(recipeStepId(step))?.scrollIntoView({ block: 'center' });
    },
  };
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
  const cookView = useCookView(props.chapterId);
  useCopyProtection(boxRef, false);
  if (fields === null) return <>{props.fallback}</>;
  return (
    // wrap-anywhere (inherited by every box inside, the cook view included): one very long word
    // a writer typed breaks instead of pushing a phone's page sideways (COOK-QA).
    <div
      ref={boxRef}
      data-protected-text=""
      // The lines stay as the writer typed them (S1-E20-20a, the rule is in index.css).
      data-own-lines=""
      role="group"
      aria-label={t('label')}
      className="wrap-anywhere"
    >
      <LayoutPictureView picture={fields.picture} pictures={props.pictures} place="text" />
      <RecipeFactsRow fields={fields} />
      <RecipeIngredients
        chapterId={props.chapterId}
        fields={fields}
        recipeServes={writtenServes}
        chosenServes={chosenServes}
        onServesChange={setChosenServes}
      />
      <RecipeSteps
        steps={fields.steps}
        pictures={props.pictures}
        onOpenCookView={cookView.open}
        onPrint={() => window.print()}
      />
      <RecipeNotes fields={fields} writerName={props.writerName} />
      <CookView
        title={props.chapterTitle}
        steps={fields.steps}
        pictures={props.pictures}
        isOpen={cookView.isOpen}
        step={cookView.step}
        onStepChange={cookView.goTo}
        onExit={cookView.exit}
      />
      <RecipePrintSheet
        fields={fields}
        chapterTitle={props.chapterTitle}
        book={props.book}
        recipeServes={writtenServes}
        chosenServes={chosenServes}
      />
    </div>
  );
}
