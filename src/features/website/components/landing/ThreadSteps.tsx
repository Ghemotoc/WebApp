/**
 * ThreadSteps: three numbered steps joined by the red thread, in a lilac band (S1-E11-85; made a
 * part of its own in S1-E11-92, so the home page and every landing page draw the same steps). The
 * thread runs down the left side under 1024 px and across from there; it draws itself once as the
 * steps come into view.
 * Who shows it: LandingSteps (the home page) and BuilderBlocks (a landing page's Steps block with
 * three steps). What it calls: useThreadReveal and ThreadStyles, the thread's own rules.
 */
import { useId, useRef, type ReactNode } from 'react';

import { useThreadReveal } from '../../hooks/useThreadReveal';

import { ThreadStyles } from './ThreadStyles';

/** One step's words. */
export interface ThreadStep {
  title: string;
  body: string;
}

/** What the band needs. */
interface ThreadStepsProps {
  heading: string;
  steps: readonly ThreadStep[];
  /** The id a link on the page jumps to, when there is one. */
  anchor?: string;
  /** What stands under the steps: the offer line and the main button. */
  children?: ReactNode;
}

/**
 * One step: its number on the thread, then its words.
 *
 * @returns the list item
 */
function Step({ step, place }: { step: ThreadStep; place: number }) {
  return (
    <li className="grid grid-cols-[62px_minmax(0,1fr)] content-start items-start gap-5 text-left lg:grid-cols-1 lg:justify-items-center lg:text-center">
      {/* The number is the list's own order; the circle repeats it for the eye. */}
      <span
        aria-hidden="true"
        className="landing-step-number inline-flex size-[62px] items-center justify-center rounded-full bg-chip-on font-story type-heading font-semibold text-chip-on-text"
      >
        {place + 1}
      </span>
      <div className="flex min-w-0 flex-col gap-1 pt-4 lg:gap-2 lg:pt-0">
        <h3 className="m-0 type-heading text-balance wrap-anywhere text-ink-heading">
          {step.title}
        </h3>
        <p className="m-0 wrap-anywhere text-ink lg:mx-auto lg:max-w-[32ch]">{step.body}</p>
      </div>
    </li>
  );
}

/**
 * Renders the band.
 *
 * @returns the section
 */
export function ThreadSteps({ heading, steps, anchor, children }: ThreadStepsProps) {
  const headingId = useId();
  const list = useRef<HTMLOListElement>(null);
  const isWaiting = useThreadReveal(list);
  return (
    <section
      id={anchor}
      aria-labelledby={headingId}
      className="flex scroll-mt-24 flex-col items-center rounded-card bg-tint px-5 py-8 text-center sm:px-8 sm:py-12 lg:p-16"
    >
      <ThreadStyles />
      <h2
        id={headingId}
        className="m-0 type-h2 text-balance text-ink-heading sm:type-title lg:type-display"
      >
        {heading}
      </h2>
      <ol
        ref={list}
        data-waiting={isWaiting}
        className="landing-thread m-0 mt-12 mb-10 grid w-full list-none gap-8 p-0 lg:grid-cols-3"
      >
        {steps.map((step, place) => (
          <Step key={`${String(place)}-${step.title}`} step={step} place={place} />
        ))}
      </ol>
      {children}
    </section>
  );
}
