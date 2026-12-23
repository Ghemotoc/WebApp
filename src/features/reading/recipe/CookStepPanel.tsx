/**
 * CookStepPanel: one step of a recipe with its number, its timer and Previous and Next step
 * (COOK-4a, board K03; a file of its own since S1-E11-99, so the Cookbooks page shows the cook
 * view's own step and not a drawing of it).
 * Who uses it: CookView, over the whole screen, and the landing pages' CookViewSample, in a card.
 * What it calls: CookTimers.
 */
import type { ReactNode } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import type { RecipeFields } from '@/schemas/layoutFields';

import { useRecipeTranslation } from '../registerRecipeTranslations';

import { CookTimers } from './CookTimers';

/** What the panel needs. */
interface CookStepPanelProps {
  steps: RecipeFields['steps'];
  /** The step on screen, 0 for the first. */
  step: number;
  /** Moves by one step (-1 or 1), staying inside the recipe. */
  move: (by: number) => void;
  /** The step's photo, under its words. */
  picture?: ReactNode;
  /** True in a card on a public page: smaller type and quiet buttons. */
  isSample?: boolean;
}

/** The colour of one progress dot: done, the current step, or still to come. */
function dotColour(index: number, current: number): string {
  if (index < current) return 'bg-ink-muted';
  if (index === current) return 'bg-link';
  return 'bg-border';
}

/** The thin progress row: done steps, the current one and those to come (decoration only). */
function StepDots({ count, current }: { count: number; current: number }) {
  return (
    <div aria-hidden="true" className="flex flex-wrap justify-center gap-2">
      {Array.from({ length: count }, (_, index) => (
        <span key={index} className={`h-2 w-6 rounded-full ${dotColour(index, current)}`} />
      ))}
    </div>
  );
}

/** Previous and Next step, large in the cook view; each is aria-disabled at its end of the recipe. */
function CookNav(props: {
  isFirst: boolean;
  isLast: boolean;
  isSample: boolean;
  move: (by: number) => void;
}) {
  const { t } = useRecipeTranslation();
  const size = props.isSample ? 'md' : 'hero';
  return (
    <div className="flex flex-wrap justify-center gap-4">
      <Button
        variant="secondary"
        size={size}
        aria-disabled={props.isFirst || undefined}
        onClick={() => props.move(-1)}
      >
        <ActionIcon name="arrowLeft" size={20} aria-hidden="true" />
        {t('cook.previous')}
      </Button>
      <Button
        variant="secondary"
        size={size}
        aria-disabled={props.isLast || undefined}
        onClick={() => props.move(1)}
      >
        {t('cook.next')}
        <ActionIcon name="arrowRight" size={20} aria-hidden="true" />
      </Button>
    </div>
  );
}

/**
 * Renders the step.
 *
 * @returns the step's number and words, its photo, the timers and the two buttons
 */
export function CookStepPanel({
  steps,
  step,
  move,
  picture,
  isSample = false,
}: CookStepPanelProps) {
  const { t } = useRecipeTranslation();
  const count = steps.length;
  return (
    <>
      <div aria-live="polite" className="flex flex-col items-center gap-4">
        <p className="m-0 type-label font-semibold text-ink-heading">
          {t('cook.stepOf', { number: step + 1, count })}
        </p>
        <StepDots count={count} current={step} />
        <p className={`m-0 max-w-none text-ink ${isSample ? 'type-h2' : 'type-title'}`}>
          {steps[step]?.text}
        </p>
      </div>
      {picture}
      <CookTimers steps={steps} current={step} currentPlace={isSample ? 'step' : 'cookCurrent'} />
      <CookNav isFirst={step === 0} isLast={step === count - 1} isSample={isSample} move={move} />
    </>
  );
}
