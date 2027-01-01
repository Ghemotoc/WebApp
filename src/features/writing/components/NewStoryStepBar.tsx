/**
 * NewStoryStepBar: the five steps of a new story as one row over the form (NEWLOOK-7a, boards
 * D16, D02 and D17; kit .steps).
 *
 * Each step is a list item under a 4 px line: the line takes the selected colour once the step is
 * done or open, and a later step keeps the plain line. The small line says where the step stands
 * ("Step 1 · Fiction, English" with a tick when done, "Step 2 · now" when open, "Step 3" when
 * later) and the bold line names it; a done or open step's name is in the heading colour, a later
 * one stays muted. The open step carries aria-current="step". Below 600 px the row wraps to two
 * lines of three and two, so no name is cut.
 * Who shows it: NewStoryPage and, with three steps, ImportManuscriptPage (S1-E3-31). What it calls: nothing but the steps it is given; moving between
 * steps is the form foot's Next and Back (the board draws no link in the row).
 */
import { useTranslation } from 'react-i18next';

import { CheckIcon } from '@/components/icons/CheckIcon';
import { cn } from '@/lib/utils';

/** One step as the row shows it. */
export interface StepBarStep {
  key: string;
  title: string;
  /** What a done step holds, in a few words ("Fiction, English"). */
  summary: string;
}

/** What the row needs. */
export interface NewStoryStepBarProps {
  steps: readonly StepBarStep[];
  openIndex: number;
  /** The row's name for a screen reader; the new story's when left out. */
  label?: string;
  /** The columns at each width; five steps, three a line on a phone, when left out. */
  columnsClassName?: string;
}

/** Where one step stands. */
type StepState = 'done' | 'open' | 'later';

/** The small line: "Step 1 · Fiction, English", "Step 2 · now" or "Step 3". */
function StepWhere({
  number,
  state,
  summary,
}: {
  number: number;
  state: StepState;
  summary: string;
}) {
  const { t } = useTranslation('writing');
  if (state === 'open') return <span>{t('newStory.stepBar.now', { number })}</span>;
  if (state === 'later' || summary === '') {
    return <span>{t('newStory.stepBar.step', { number })}</span>;
  }
  return (
    <span className="inline-flex min-w-0 items-center gap-1">
      {/* A long summary is cut with "…"; the tick keeps its size beside it (S1-E3-22). */}
      <CheckIcon className="shrink-0" />
      <span className="min-w-0 truncate">{t('newStory.stepBar.done', { number, summary })}</span>
    </span>
  );
}

/**
 * Renders the row.
 *
 * @returns the ordered list of steps
 */
export function NewStoryStepBar({
  steps,
  openIndex,
  label,
  columnsClassName = 'grid-cols-3 sm:grid-cols-5',
}: NewStoryStepBarProps) {
  const { t } = useTranslation('writing');
  return (
    <ol
      aria-label={label ?? t('newStory.stepsLabel')}
      className={cn('m-0 mt-2 grid list-none gap-3 p-0', columnsClassName)}
    >
      {steps.map((step, index) => {
        let state: StepState = 'later';
        if (index < openIndex) state = 'done';
        if (index === openIndex) state = 'open';
        return (
          <li
            key={step.key}
            aria-current={state === 'open' ? 'step' : undefined}
            className={cn(
              'flex min-w-0 flex-col gap-1 border-t-4 pt-2 type-meta text-ink-muted',
              state === 'later' ? 'border-border' : 'border-chip-on',
            )}
          >
            <StepWhere number={index + 1} state={state} summary={step.summary} />
            <b
              className={cn(
                'font-semibold',
                state === 'later' ? 'text-ink-muted' : 'text-ink-heading',
              )}
            >
              {step.title}
            </b>
          </li>
        );
      })}
    </ol>
  );
}
