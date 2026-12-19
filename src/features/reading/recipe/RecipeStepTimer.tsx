/**
 * RecipeStepTimer: a step's timer button in the recipe reader (COOK-2b, board K01): "Start
 * 12 min", then the time left with Pause, and "12 min done" at the end, announced once. Several
 * steps' timers can run at once. It never moves on by itself.
 *
 * In the cook view (COOK-4a, board K03) the same timer has two more places: the step on screen
 * shows it as the big main button, and a timer started on another step stays running and shows
 * small under it with the step's number ("Step 5: Pause, 11:42 left"), so moving between steps
 * never stops a timer. An idle timer of another step draws nothing but keeps its place mounted.
 * Who uses it: RecipeSteps and CookView. What it calls: useStepTimer and useRecipeTimeWords.
 */
import { Button } from '@/components/ui/Button';
import { ActionIcon } from '@/components/icons/ActionIcon';

import { useRecipeTranslation } from '../registerRecipeTranslations';

import { useRecipeTimeWords } from './useRecipeTimeWords';
import { useStepTimer } from './useStepTimer';

/** Where the timer sits: in the chapter's steps, as the cook view's step, or another step's. */
export type StepTimerPlace = 'step' | 'cookCurrent' | 'cookOther';

/** Seconds as a clock: "11:42", or "1:05:00" from an hour up. */
function clockText(seconds: number): string {
  const hours = Math.floor(seconds / 3600);
  const minutes = Math.floor((seconds % 3600) / 60);
  const rest = String(seconds % 60).padStart(2, '0');
  return hours > 0 ? `${hours}:${String(minutes).padStart(2, '0')}:${rest}` : `${minutes}:${rest}`;
}

/** What a timer needs. */
interface RecipeStepTimerProps {
  /** The step's minutes. */
  minutes: number;
  /** The step's number, for the announcement at the end and the cook view's other timers. */
  stepNumber: number;
  /** Where it sits ("step" by default). */
  place?: StepTimerPlace;
}

/** The button's look in each place: the cook view's own step is the big main button. */
function buttonLook(place: StepTimerPlace, isDone: boolean) {
  if (place === 'cookCurrent')
    return { variant: 'primary', size: 'hero', className: 'mt-2' } as const;
  const variant = isDone ? 'primary' : 'secondary';
  return { variant, size: 'small', className: place === 'step' ? 'mt-2' : '' } as const;
}

/**
 * Renders the timer button and its spoken end.
 *
 * @returns the button and a polite live region, or nothing for another step's idle timer
 */
export function RecipeStepTimer({ minutes, stepNumber, place = 'step' }: RecipeStepTimerProps) {
  const { t } = useRecipeTranslation();
  const timeWords = useRecipeTimeWords();
  const timer = useStepTimer(minutes);
  // Another step's timer that hasn't started shows nothing, but stays mounted to keep its state.
  if (place === 'cookOther' && timer.phase === 'idle') return null;
  const time = timeWords(minutes);
  const left = clockText(timer.secondsLeft);
  const labels = {
    idle: t('timer.start', { time }),
    running: t('timer.pause', { time: left }),
    paused: t('timer.resume', { time: left }),
    done: t('timer.done', { time }),
  };
  const label = labels[timer.phase];
  const look = buttonLook(place, timer.phase === 'done');
  return (
    <>
      <Button
        variant={look.variant}
        size={look.size}
        className={look.className}
        onClick={timer.press}
        data-cook-timer={place === 'cookCurrent' ? '' : undefined}
      >
        <ActionIcon name="clock" size={place === 'cookCurrent' ? 24 : 18} aria-hidden="true" />
        {place === 'cookOther' ? t('cook.otherTimer', { number: stepNumber, timer: label }) : label}
      </Button>
      <span className="sr-only" aria-live="polite">
        {timer.phase === 'done' ? t('timer.finished', { number: stepNumber, time }) : ''}
      </span>
    </>
  );
}
