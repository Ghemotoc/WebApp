/**
 * GuideContentsBar: a guide's contents on phones and tablets, under 1200 px (board
 * A13n-GuidePhone; the look Robert approved on 28 Dec 2026; story S1-E11-123).
 *
 * One lilac bar from edge to edge that stays under the header while the steps go by: "2 of 6 ·
 * Find the slips" on one line (cut with "…" when long; the button keeps the whole name). A press
 * opens the steps under it. Picking one closes the list and goes there; Escape, a press elsewhere
 * or the bar itself closes it too. The bar leaves with the last step, because it sticks inside the
 * box that holds the steps.
 * Who shows it: GuideReading. What it calls: lib/stepAnchors.ts.
 */
import { useEffect, useId, useRef, useState, type RefObject } from 'react';

import { ChevronDownIcon } from '@/components/icons/ChevronDownIcon';
import { languageAttributes } from '@/lib/text-direction';
import { cn } from '@/lib/utils';
import type { GuideStep } from '@/schemas/guides';

import { contentsLabel, stepAnchor } from '../lib/stepAnchors';
import { useGuidePageTranslation } from '../registerGuidePageTranslations';
import { useGuidesTranslation } from '../registerGuidesTranslations';

/** The bar's own height, which the open list leaves room for. */
const barHeight = 52;

/** What the bar needs. */
interface GuideContentsBarProps {
  steps: readonly GuideStep[];
  /** The number of the step being read, from 1. */
  currentStep: number;
  /** The guide's language, which can differ from the interface (WCAG 2.2, 3.1.2). */
  language: string;
  /** The header's height, which the bar stays under. */
  headerHeight: number;
  className?: string;
}

/**
 * Closes the open list on Escape (the focus goes back to the button) and on a press outside it.
 *
 * @param bar - the bar with its list
 * @param button - the button that opens it
 * @param isOpen - whether the list shows
 * @param close - closes it
 */
function useCloseOutside(
  bar: RefObject<HTMLElement | null>,
  button: RefObject<HTMLButtonElement | null>,
  isOpen: boolean,
  close: () => void,
) {
  useEffect(() => {
    if (!isOpen) return;
    function onKeyDown(event: KeyboardEvent) {
      if (event.key !== 'Escape') return;
      close();
      button.current?.focus();
    }
    function onPointerDown(event: PointerEvent) {
      if (event.target instanceof Node && bar.current?.contains(event.target)) return;
      close();
    }
    document.addEventListener('keydown', onKeyDown);
    document.addEventListener('pointerdown', onPointerDown);
    return () => {
      document.removeEventListener('keydown', onKeyDown);
      document.removeEventListener('pointerdown', onPointerDown);
    };
  }, [bar, button, isOpen, close]);
}

/** What the open list needs. */
interface StepListProps extends Pick<GuideContentsBarProps, 'steps' | 'currentStep' | 'language'> {
  onPick: () => void;
}

/**
 * The steps, each a link to its place on the page.
 *
 * @returns the list
 */
function StepList({ steps, currentStep, language, onPick }: StepListProps) {
  return (
    <ol {...languageAttributes(language)} className="m-0 flex list-none flex-col p-0">
      {steps.map((step, index) => {
        const number = index + 1;
        const isCurrent = number === currentStep;
        return (
          <li key={`${index}-${step.heading}`}>
            <a
              href={`#${stepAnchor(number)}`}
              aria-current={isCurrent ? 'true' : undefined}
              onClick={onPick}
              className={cn(
                'flex min-h-11 items-center gap-4 py-2 type-body no-underline hover:underline',
                isCurrent ? 'font-semibold text-ink-heading' : 'text-ink',
              )}
            >
              <span
                aria-hidden="true"
                className="w-5 shrink-0 font-heading font-semibold text-ink-heading"
              >
                {number}
              </span>
              <span className="min-w-0 wrap-anywhere">{contentsLabel(step.heading)}</span>
            </a>
          </li>
        );
      })}
    </ol>
  );
}

/**
 * Renders the bar and, when open, the list under it.
 *
 * @returns the navigation landmark
 */
export function GuideContentsBar({
  steps,
  currentStep,
  language,
  headerHeight,
  className,
}: GuideContentsBarProps) {
  const { t } = useGuidesTranslation();
  const { t: tBar } = useGuidePageTranslation();
  const listId = useId();
  const bar = useRef<HTMLElement>(null);
  const button = useRef<HTMLButtonElement>(null);
  const [isOpen, setIsOpen] = useState(false);
  // Step 1: Escape and a press outside close the list.
  const [close] = useState(() => () => setIsOpen(false));
  useCloseOutside(bar, button, isOpen, close);
  // Step 2: the step being read, in words.
  const heading = contentsLabel(steps[currentStep - 1]?.heading ?? '');
  const place = tBar('guidePage.stepOf', { number: currentStep, total: steps.length, heading });
  return (
    <nav
      ref={bar}
      aria-label={t('guides.inThisGuide')}
      style={{ top: headerHeight }}
      // The negative margins undo the page's side space, so the bar runs from edge to edge.
      className={cn(
        'sticky z-20 -mx-6 border-y border-hero-line bg-hero md:-mx-8 lg:-mx-16',
        className,
      )}
    >
      <button
        ref={button}
        type="button"
        aria-expanded={isOpen}
        aria-controls={listId}
        onClick={() => setIsOpen(!isOpen)}
        className="flex h-13 w-full items-center justify-between gap-4 px-6 text-start type-label font-semibold text-ink-heading outline-offset-[-4px] md:px-8 lg:px-16"
      >
        <span className="min-w-0 truncate">{place}</span>
        <ChevronDownIcon size={16} className={cn('shrink-0', isOpen && 'rotate-180')} />
      </button>
      {/* Step 3: the list stays on the page while hidden, so a picked link still takes the reader
          to its step after the list has closed. */}
      <div
        id={listId}
        hidden={!isOpen}
        style={{ maxHeight: `calc(100dvh - ${headerHeight + barHeight}px)` }}
        className="absolute inset-x-0 top-full overflow-y-auto border-b border-hero-line bg-hero px-6 pb-3 md:px-8 lg:px-16"
      >
        <StepList steps={steps} currentStep={currentStep} language={language} onPick={close} />
      </div>
    </nav>
  );
}
