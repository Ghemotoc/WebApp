/**
 * RecipeSteps: the numbered steps of a Recipe chapter (COOK-2b, board K01), each with its timer
 * button when the writer gave the step a time.
 * Who uses it: RecipeChapter. What it calls: RecipeStepTimer.
 */
import type { RecipeFields } from '@/schemas/layoutFields';

import { useRecipeTranslation } from '../registerRecipeTranslations';

import { RecipeStepTimer } from './RecipeStepTimer';

/**
 * Renders the steps.
 *
 * @param props.steps - the recipe's steps, in order
 * @returns the Steps heading and an ordered list
 */
export function RecipeSteps({ steps }: { steps: RecipeFields['steps'] }) {
  const { t } = useRecipeTranslation();
  if (steps.length === 0) return null;
  return (
    <section aria-labelledby="recipe-steps" className="mb-8 flex flex-col gap-3">
      <h2 id="recipe-steps" className="m-0 type-heading text-ink-heading">
        {t('steps.heading')}
      </h2>
      <ol className="m-0 flex list-none flex-col gap-5 p-0">
        {steps.map((step, index) => (
          <li key={index} className="flex gap-4">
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
            </div>
          </li>
        ))}
      </ol>
    </section>
  );
}
