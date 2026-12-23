/**
 * CookView: a recipe one step at a time (COOK-4a, board K03), opened from "Open cook view" above
 * a Recipe chapter's steps. One step fills the screen in big type, readable from a metre away
 * with floury hands; the step count and Exit cook view are always on screen; the step's timer is
 * the big main button; Previous and Next step are large, and ← and → move too. Space starts or
 * pauses the step's timer and Escape leaves. The step's photo shows under its words (S1-E3-14). The screen stays on where the browser allows it.
 *
 * It is a native <dialog> opened with showModal() over the whole page, so the chapter, ads and
 * comments sit behind it and focus stays inside: the view is a tool (board K03). Timers started
 * on one step keep running on the others (RecipeStepTimer's cookOther place) and never move on
 * by themselves; the view stays mounted while closed, so a timer keeps running after Exit cook
 * view and is still there when the view opens again. "For this step" from the board is left out: a recipe's steps don't name their
 * ingredients yet.
 * Who uses it: RecipeChapter. What it calls: RecipeStepTimer and useScreenWakeLock.
 */
import { useEffect, useId, useRef, type RefObject } from 'react';

import { Button } from '@/components/ui/Button';
import { ActionIcon } from '@/components/icons/ActionIcon';
import type { RecipeFields } from '@/schemas/layoutFields';

import { useRecipeTranslation } from '../registerRecipeTranslations';

import type { ChapterPictures } from './LayoutPictureView';
import { RecipeStepTimer } from './RecipeStepTimer';
import { useScreenWakeLock } from './useScreenWakeLock';

/** What the cook view needs. */
export interface CookViewProps {
  /** The chapter's title, in the bar. */
  title: string;
  steps: RecipeFields['steps'];
  /** The chapter's pictures by ID, for the steps' photos. */
  pictures: ChapterPictures;
  /** True while the view is open. */
  isOpen: boolean;
  /** The step on screen, 0 for the first. */
  step: number;
  onStepChange: (step: number) => void;
  /** Called by Exit cook view and Escape. */
  onExit: () => void;
}

/** Keeps the native dialog's open state in step with isOpen. */
function useModalDialog(isOpen: boolean) {
  const dialogRef = useRef<HTMLDialogElement>(null);
  useEffect(() => {
    const dialog = dialogRef.current;
    if (dialog === null) return;
    if (isOpen && !dialog.open) dialog.showModal();
    if (!isOpen && dialog.open) dialog.close();
  }, [isOpen]);
  return dialogRef;
}

/**
 * The cook view's keys while it is open: ← and → move, and Space presses the step's timer unless
 * a button already has the focus (that button's own Space press wins). Escape is the dialog's own
 * cancel event.
 *
 * @param isOpen - true while the view is open
 * @param dialogRef - the dialog, to find the step's timer button
 * @param move - moves by one step (-1 or 1)
 */
function useCookKeys(
  isOpen: boolean,
  dialogRef: RefObject<HTMLDialogElement | null>,
  move: (by: number) => void,
) {
  const moveRef = useRef(move);
  // Keep the latest move() without adding a listener on every step change.
  useEffect(() => {
    moveRef.current = move;
  });
  useEffect(() => {
    if (!isOpen) return;
    function onKeyDown(event: KeyboardEvent) {
      if (event.key === 'ArrowLeft' || event.key === 'ArrowRight') {
        event.preventDefault();
        moveRef.current(event.key === 'ArrowLeft' ? -1 : 1);
        return;
      }
      if (event.key === ' ' && !(event.target instanceof HTMLButtonElement)) {
        event.preventDefault();
        dialogRef.current?.querySelector<HTMLButtonElement>('[data-cook-timer]')?.click();
      }
    }
    document.addEventListener('keydown', onKeyDown);
    return () => document.removeEventListener('keydown', onKeyDown);
  }, [isOpen, dialogRef]);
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

/**
 * Every step's timer, mounted for as long as the chapter is open so a timer keeps running when
 * the reader moves on or leaves the view. The step on screen shows its timer big; other steps'
 * timers show small once started, and nothing while idle.
 *
 * @returns the timers row
 */
function CookTimers({ steps, current }: { steps: RecipeFields['steps']; current: number | null }) {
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
              place={index === current ? 'cookCurrent' : 'cookOther'}
            />
          </div>
        ),
      )}
    </div>
  );
}

/** The bar: Exit cook view, the chapter's title and the keyboard line. */
function CookBar(props: {
  title: string;
  titleId: string;
  isScreenOn: boolean;
  onExit: () => void;
}) {
  const { t } = useRecipeTranslation();
  return (
    <header className="flex flex-wrap items-center gap-4 border-b border-border px-6 py-3">
      <Button variant="secondary" onClick={props.onExit}>
        <ActionIcon name="arrowLeft" size={18} aria-hidden="true" />
        {t('cook.exit')}
      </Button>
      <h2 id={props.titleId} className="m-0 min-w-0 grow type-subheading text-ink-heading">
        {props.title}
      </h2>
      <p className="m-0 type-meta text-ink-muted">
        {t('cook.keys')}
        {props.isScreenOn ? ` ${t('cook.screenOn')}` : ''}
      </p>
    </header>
  );
}

/**
 * The photo of the step on screen, small enough to keep the buttons in sight. The view is a tool,
 * so a photo that can't be shown leaves no box here, and Report stays in the chapter behind it.
 */
function CookPicture(props: {
  step: RecipeFields['steps'][number] | undefined;
  pictures: ChapterPictures;
}) {
  const picture = props.step?.picture;
  const view = picture === undefined ? undefined : props.pictures[picture.id];
  if (picture === undefined || view?.state !== 'visible' || view.url === null) return null;
  return (
    <img
      src={view.url}
      alt={picture.alt}
      decoding="async"
      className="block h-auto max-h-80 w-auto max-w-full rounded-card"
    />
  );
}

/** Previous and Next step, large; each is aria-disabled at its end of the recipe. */
function CookNav(props: { isFirst: boolean; isLast: boolean; move: (by: number) => void }) {
  const { t } = useRecipeTranslation();
  return (
    <div className="flex flex-wrap justify-center gap-4">
      <Button
        variant="secondary"
        size="hero"
        aria-disabled={props.isFirst || undefined}
        onClick={() => props.move(-1)}
      >
        <ActionIcon name="arrowLeft" size={20} aria-hidden="true" />
        {t('cook.previous')}
      </Button>
      <Button
        variant="secondary"
        size="hero"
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
 * Renders the cook view.
 *
 * @returns the dialog; while closed it holds only the timers, so nothing else is on the page twice
 */
export function CookView(props: CookViewProps) {
  const { t } = useRecipeTranslation();
  const dialogRef = useModalDialog(props.isOpen);
  const titleId = useId();
  const isScreenOn = useScreenWakeLock(props.isOpen);
  const count = props.steps.length;
  const step = Math.min(props.step, Math.max(count - 1, 0));
  /** Moves by one step, staying inside the recipe. */
  function move(by: number) {
    const next = step + by;
    if (next >= 0 && next < count) props.onStepChange(next);
  }
  useCookKeys(props.isOpen, dialogRef, move);
  const timers = <CookTimers steps={props.steps} current={props.isOpen ? step : null} />;
  return (
    <dialog
      ref={dialogRef}
      aria-labelledby={titleId}
      className="fixed inset-0 m-0 h-full max-h-none w-full max-w-none border-0 bg-paper p-0 text-ink"
      onCancel={(event) => {
        // Escape: leave through onExit so the chapter returns to the same step.
        event.preventDefault();
        props.onExit();
      }}
    >
      {props.isOpen && count > 0 ? (
        <div className="flex min-h-full flex-col">
          <CookBar
            title={props.title}
            titleId={titleId}
            isScreenOn={isScreenOn}
            onExit={props.onExit}
          />
          <div className="mx-auto flex w-full max-w-[960px] grow flex-col items-center justify-center gap-8 px-6 py-12 text-center">
            <div aria-live="polite" className="flex flex-col items-center gap-4">
              <p className="m-0 type-label font-semibold text-ink-heading">
                {t('cook.stepOf', { number: step + 1, count })}
              </p>
              <StepDots count={count} current={step} />
              <p className="m-0 max-w-none type-title text-ink">{props.steps[step]?.text}</p>
            </div>
            <CookPicture step={props.steps[step]} pictures={props.pictures} />
            {timers}
            <CookNav isFirst={step === 0} isLast={step === count - 1} move={move} />
          </div>
        </div>
      ) : (
        timers
      )}
    </dialog>
  );
}
