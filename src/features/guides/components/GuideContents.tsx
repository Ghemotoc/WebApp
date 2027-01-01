/**
 * GuideContents: "In this guide", beside the steps from 1200 px (boards A13n-Guide and
 * A13n-GuideReading; the look Robert approved on 28 Dec 2026; story S1-E11-123).
 *
 * The list stays 24 px under the header while the steps go by, and leaves with the last one: it
 * sticks inside the same grid row as the steps, so no script moves it. The step being read has the
 * lilac fill, a filled number and bold words (shape and weight, not color alone; WCAG 1.4.1). A
 * line parts the steps from the exercise, linked by its own name. A list taller than the window
 * scrolls by itself and keeps the current step in sight.
 * Who shows it: GuideReading. What it calls: lib/stepAnchors.ts.
 */
import { useEffect, useRef } from 'react';

import { withBrand } from '@/features/website/lib/brandText';
import { languageAttributes } from '@/lib/text-direction';
import { cn } from '@/lib/utils';
import type { GuideStep } from '@/schemas/guides';

import { challengeAnchor, contentsLabel, stepAnchor } from '../lib/stepAnchors';
import { useGuidesTranslation } from '../registerGuidesTranslations';

/** The gap between the header and the contents, and between the contents and the window's end. */
const windowGap = 24;

/** One step's row. */
interface StepRowProps {
  number: number;
  heading: string;
  isCurrent: boolean;
}

/**
 * One step: its number in a circle and its words, one link.
 *
 * @returns the list item
 */
function StepRow({ number, heading, isCurrent }: StepRowProps) {
  return (
    <li>
      <a
        href={`#${stepAnchor(number)}`}
        aria-current={isCurrent ? 'true' : undefined}
        className={cn(
          '-mx-2 flex min-h-11 items-center gap-3 rounded-field px-2 py-2 type-label no-underline hover:underline',
          isCurrent ? 'bg-hero font-semibold text-ink-heading' : 'font-normal text-ink',
        )}
      >
        <span
          aria-hidden="true"
          className={cn(
            'grid size-7 shrink-0 place-items-center rounded-full border type-meta font-heading font-semibold',
            isCurrent
              ? 'border-chip-on bg-chip-on text-chip-on-text'
              : 'border-control-border text-ink-heading',
          )}
        >
          {number}
        </span>
        <span className="min-w-0 wrap-anywhere">{contentsLabel(heading)}</span>
      </a>
    </li>
  );
}

/** What the contents need. */
interface GuideContentsProps {
  steps: readonly GuideStep[];
  /** The number of the step being read, from 1. */
  currentStep: number;
  /** The exercise's title, the last link. */
  challengeTitle: string;
  /** The guide's language, which can differ from the interface (WCAG 2.2, 3.1.2). */
  language: string;
  /** The header's height, which the list stays under. */
  headerHeight: number;
  className?: string;
}

/**
 * Keeps the current step in sight inside a list taller than the window. Only the list moves,
 * never the page.
 *
 * @param currentStep - the number of the step being read
 * @returns the ref for the scrolling list
 */
function useCurrentStepInSight(currentStep: number) {
  const list = useRef<HTMLElement>(null);
  useEffect(() => {
    const box = list.current;
    const row = box?.querySelector<HTMLElement>('[aria-current="true"]');
    if (box === null || row === null || row === undefined) return;
    // Step 1: where the row starts and ends inside the list.
    const start = row.offsetTop;
    const end = start + row.offsetHeight;
    // Step 2: move the list just enough when the row is above or below what shows.
    if (start < box.scrollTop) box.scrollTop = start;
    else if (end > box.scrollTop + box.clientHeight) box.scrollTop = end - box.clientHeight;
  }, [currentStep]);
  return list;
}

/**
 * Renders the contents.
 *
 * @returns the navigation landmark
 */
export function GuideContents({
  steps,
  currentStep,
  challengeTitle,
  language,
  headerHeight,
  className,
}: GuideContentsProps) {
  const { t } = useGuidesTranslation();
  const list = useCurrentStepInSight(currentStep);
  const top = headerHeight + windowGap;
  return (
    <nav
      ref={list}
      aria-labelledby="guide-contents"
      style={{ top, maxHeight: `calc(100dvh - ${top + windowGap}px)` }}
      // The 12 px around the rows leave room for the current step's fill and the focus ring.
      className={cn('sticky -mx-3 flex-col gap-2 self-start overflow-y-auto px-3 pb-1', className)}
    >
      <h2 id="guide-contents" className="m-0 type-subheading text-ink-heading">
        {t('guides.inThisGuide')}
      </h2>
      <ol {...languageAttributes(language)} className="m-0 flex list-none flex-col p-0">
        {steps.map((step, index) => (
          <StepRow
            key={`${index}-${step.heading}`}
            number={index + 1}
            heading={step.heading}
            isCurrent={index + 1 === currentStep}
          />
        ))}
      </ol>
      <p {...languageAttributes(language)} className="m-0 border-t border-border pt-2">
        <a
          href={`#${challengeAnchor}`}
          className="flex min-h-11 items-center type-label font-normal wrap-anywhere text-ink no-underline hover:underline"
        >
          {withBrand(challengeTitle)}
        </a>
      </p>
    </nav>
  );
}
