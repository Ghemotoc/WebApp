/**
 * RecipeSteps: the numbered steps of a Recipe chapter (COOK-2b, board K01), each with its timer
 * button when the writer gave the step a time and its photo when there is one (S1-E3-14). "Open cook view" sits beside the heading (COOK-4a,
 * board K01 and K03) with Print (COOK-4b, board K07: the browser's print dialog), and every step has an id (recipe-step-N) so Exit cook view can bring the
 * reader back to the step they were on.
 * Who uses it: RecipeChapter. What it calls: RecipeStepTimer and LayoutPictureView.
 */
import { Button } from '@/components/ui/Button';
import type { RecipeFields } from '@/schemas/layoutFields';

import { useRecipeTranslation } from '../registerRecipeTranslations';

import { recipeStepId } from './cookViewMemory';

import { LayoutPictureView, type ChapterPictures } from './LayoutPictureView';
import { RecipeStepTimer } from './RecipeStepTimer';

/**
 * Renders the steps.
 *
 * @param props.steps - the recipe's steps, in order
 * @param props.pictures - the chapter's pictures by ID, for the steps' photos
 * @param props.onOpenCookView - opens the cook view
 * @param props.onPrint - opens the browser's print dialog
 * @returns the Steps heading with Open cook view, and an ordered list
 */
export function RecipeSteps({
  steps,
  pictures,
  onOpenCookView,
  onPrint,
}: {
  steps: RecipeFields['steps'];
  pictures: ChapterPictures;
  onOpenCookView: () => void;
  onPrint: () => void;
}) {
  const { t } = useRecipeTranslation();
  if (steps.length === 0) return null;
  return (
    <section aria-labelledby="recipe-steps" className="mb-8 flex flex-col gap-3">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <h2 id="recipe-steps" className="m-0 type-heading text-ink-heading">
          {t('steps.heading')}
        </h2>
        <div className="flex flex-wrap gap-2">
          <Button variant="secondary" size="small" onClick={onOpenCookView}>
            {t('cook.open')}
          </Button>
          <Button variant="secondary" size="small" onClick={onPrint}>
            {t('print.button')}
          </Button>
        </div>
      </div>
      <ol className="m-0 flex list-none flex-col gap-5 p-0">
        {steps.map((step, index) => (
          <li key={index} id={recipeStepId(index)} className="flex scroll-mt-24 gap-4">
            <span
              aria-hidden="true"
              className="flex size-8 shrink-0 items-center justify-center rounded-full bg-surface type-label font-semibold text-ink-heading"
            >
              {index + 1}
            </span>
            <div className="min-w-0 grow">
              <p className="m-0 type-reading">{step.text}</p>
              {step.timer_minutes !== undefined && (
                <RecipeStepTimer minutes={step.timer_minutes} stepNumber={index + 1} />
              )}
              <LayoutPictureView picture={step.picture} pictures={pictures} place="step" />
            </div>
          </li>
        ))}
      </ol>
    </section>
  );
}
