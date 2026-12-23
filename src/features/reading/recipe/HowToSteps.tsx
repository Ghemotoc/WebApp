/**
 * HowToSteps: the numbered steps of a How-to chapter (COOK-3b, board K02), each with a tick the
 * reader presses when it is done and, under it, the writer's check line ("Check: the line goes
 * all round") and the step's photo when there is one (S1-E3-14). The ticks stay on this device (useRecipeTicks).
 * Who uses it: HowToChapter. What it calls: TickButton and LayoutPictureView.
 */
import { cn } from '@/lib/utils';
import type { HowToFields } from '@/schemas/layoutFields';

import { useRecipeTranslation } from '../registerRecipeTranslations';

import { LayoutPictureView, type ChapterPictures } from './LayoutPictureView';
import { TickButton } from './TickButton';
import type { RecipeTicks } from './useRecipeTicks';

/**
 * Renders the steps.
 *
 * @param props.steps - the guide's steps, in order
 * @param props.pictures - the chapter's pictures by ID, for the steps' photos
 * @param props.ticks - the steps' ticks on this device
 * @returns the Steps heading and an ordered list
 */
export function HowToSteps({
  steps,
  pictures,
  ticks,
}: {
  steps: HowToFields['steps'];
  pictures: ChapterPictures;
  ticks: RecipeTicks;
}) {
  const { t } = useRecipeTranslation();
  if (steps.length === 0) return null;
  return (
    <section aria-labelledby="how-to-steps" className="mb-8 flex flex-col gap-3">
      <h2 id="how-to-steps" className="m-0 type-heading text-ink-heading">
        {t('howTo.steps')}
      </h2>
      <ol className="m-0 flex list-none flex-col gap-5 p-0">
        {steps.map((step, index) => {
          const isDone = ticks.isTicked(index);
          return (
            <li key={index} className={cn('flex gap-4', isDone && 'text-ink-muted')}>
              <TickButton
                isTicked={isDone}
                label={t('howTo.stepDone', { number: index + 1 })}
                onToggle={() => ticks.toggle(index)}
              />
              <div className="min-w-0 grow">
                <p className="m-0 type-reading">
                  <span className="font-semibold">{index + 1}. </span>
                  {step.text}
                </p>
                {step.check !== undefined && (
                  <p className="m-0 mt-1 type-meta text-ink-muted">
                    {t('howTo.check', { check: step.check })}
                  </p>
                )}
                <LayoutPictureView picture={step.picture} pictures={pictures} place="step" />
              </div>
            </li>
          );
        })}
      </ol>
    </section>
  );
}
