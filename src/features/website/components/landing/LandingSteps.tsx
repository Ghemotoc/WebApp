/**
 * LandingSteps: "Start in 3 steps" on the home page (NEWLOOK-3b; redrawn in S1-E11-85, the
 * drawing Robert approved on 23 Dec 2026): a lilac band with the heading, three numbered steps
 * joined by the red thread, the live offer line and Join free. The thread runs down the left side
 * under 1024 px and across from there; it draws itself once as the steps come into view.
 * Every word comes from the CMS (steps); the block stays away while staff leave it empty.
 * Who shows it: WebsiteHomePage. What it calls: useThreadReveal and OfferClosingLine; the
 * thread's own rules are in LandingStyles.
 */
import { useRef } from 'react';
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { OfferClosingLine } from '@/features/join-prompt/components/OfferClosingLine';
import { languageAttributes } from '@/lib/text-direction';
import type { HomeSteps } from '@/schemas/websiteContent';

import { useThreadReveal } from '../../hooks/useThreadReveal';
import { withBrand } from '../../lib/brandText';

/**
 * One step: its number on the thread, then its words.
 *
 * @returns the list item
 */
function Step({ step, place }: { step: HomeSteps['items'][number]; place: number }) {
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
        <h3 className="m-0 type-heading text-balance text-ink-heading">{withBrand(step.title)}</h3>
        <p className="m-0 text-ink lg:mx-auto lg:max-w-[32ch]">{withBrand(step.body)}</p>
      </div>
    </li>
  );
}

/**
 * Renders the block.
 *
 * @param props.steps - the block's words from the CMS
 * @param props.language - the copy's language
 * @returns the section
 */
export function LandingSteps({ steps, language }: { steps: HomeSteps; language: string }) {
  const list = useRef<HTMLOListElement>(null);
  const isWaiting = useThreadReveal(list);
  return (
    <section
      aria-labelledby="landing-steps-heading"
      {...languageAttributes(language)}
      className="flex flex-col items-center rounded-card bg-tint px-5 py-8 text-center sm:px-8 sm:py-12 lg:p-16"
    >
      <h2
        id="landing-steps-heading"
        className="m-0 type-h2 text-balance text-ink-heading sm:type-title lg:type-display"
      >
        {withBrand(steps.heading)}
      </h2>
      <ol
        ref={list}
        data-waiting={isWaiting}
        className="landing-thread m-0 mt-12 mb-10 grid w-full list-none gap-8 p-0 lg:grid-cols-3"
      >
        {steps.items.map((step, place) => (
          <Step key={step.title} step={step} place={place} />
        ))}
      </ol>
      {/* The one real deadline, above the last Join free, for visitors (LANDING-FIX-1a). */}
      <OfferClosingLine language={language} className="mb-5 text-center" />
      <Link to="/sign-up" className={buttonClassName({ size: 'hero' })}>
        {withBrand(steps.button)}
      </Link>
    </section>
  );
}
