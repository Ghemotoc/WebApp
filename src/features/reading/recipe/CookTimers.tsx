/**
 * CookTimers: every step's timer of a recipe shown one step at a time (COOK-4a, board K03; a file of
 * its own since S1-E11-99).
 * Who uses it: CookStepPanel and CookView (while the view is closed). What it calls: RecipeStepTimer.
 */
import type { RecipeFields } from '@/schemas/layoutFields';

import { RecipeStepTimer, type StepTimerPlace } from './RecipeStepTimer';

/**
 * Every step's timer, mounted for as long as the chapter is open so a timer keeps running when
 * the reader moves on or leaves the view. The step on screen shows its timer big; other steps'
 * timers show small once started, and nothing while idle.
 *
 * @param props.steps - the recipe's steps
 * @param props.current - the step on screen, 0 for the first, or null while none is
 * @param props.currentPlace - how that step's timer looks: the big main button, or "step" for the
 *   quiet one on a public page
 * @returns the timers row
 */
export function CookTimers({
  steps,
  current,
  currentPlace = 'cookCurrent',
}: {
  steps: RecipeFields['steps'];
  current: number | null;
  currentPlace?: StepTimerPlace;
}) {
  return (
    <div className="flex flex-wrap justify-center gap-3">
      {steps.map((one, index) =>
        one.timer_minutes === undefined ? null : (
          <div
            key={index}
            className={index === current ? 'order-first flex w-full justify-center' : ''}
          >
            <RecipeStepTimer
              minutes={one.timer_minutes}
              stepNumber={index + 1}
              place={index === current ? currentPlace : 'cookOther'}
            />
          </div>
        ),
      )}
    </div>
  );
}
