/**
 * RecipeStepTimer: a step's timer button in the recipe reader (COOK-2b, board K01): "Start
 * 12 min", then the time left with Pause, and "12 min done" at the end, announced once. Several
 * steps' timers can run at once. It never moves on by itself.
 * Who uses it: RecipeSteps. What it calls: useStepTimer and useRecipeTimeWords.
 */
import { Button } from '@/components/ui/Button';
import { ActionIcon } from '@/components/icons/ActionIcon';

import { useRecipeTranslation } from '../registerRecipeTranslations';

import { useRecipeTimeWords } from './useRecipeTimeWords';
import { useStepTimer } from './useStepTimer';

/** Seconds as a clock: "11:42", or "1:05:00" from an hour up. */
function clockText(seconds: number): string {
  const hours = Math.floor(seconds / 3600);
  const minutes = Math.floor((seconds % 3600) / 60);
  const rest = String(seconds % 60).padStart(2, '0');
  return hours > 0 ? `${hours}:${String(minutes).padStart(2, '0')}:${rest}` : `${minutes}:${rest}`;
}

/**
 * Renders the timer button and its spoken end.
 *
 * @param props.minutes - the step's minutes
 * @param props.stepNumber - the step's number, for the announcement at the end
 * @returns the button and a polite live region
 */
export function RecipeStepTimer({ minutes, stepNumber }: { minutes: number; stepNumber: number }) {
  const { t } = useRecipeTranslation();
  const timeWords = useRecipeTimeWords();
  const timer = useStepTimer(minutes);
  const time = timeWords(minutes);
  const left = clockText(timer.secondsLeft);
  const labels = {
    idle: t('timer.start', { time }),
    running: t('timer.pause', { time: left }),
    paused: t('timer.resume', { time: left }),
    done: t('timer.done', { time }),
  };
  return (
    <>
      <Button
        variant={timer.phase === 'done' ? 'primary' : 'secondary'}
        size="small"
        className="mt-2"
        onClick={timer.press}
      >
        <ActionIcon name="clock" size={18} aria-hidden="true" />
        {labels[timer.phase]}
      </Button>
      <span className="sr-only" aria-live="polite">
        {timer.phase === 'done' ? t('timer.finished', { number: stepNumber, time }) : ''}
      </span>
    </>
  );
}
