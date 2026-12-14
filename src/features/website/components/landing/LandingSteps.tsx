/**
 * LandingSteps: "Start in 3 steps" on the landing page (NEWLOOK-3b; board A02): a lilac box with
 * the heading, three numbered steps in plum circles and Join free under them. The same block
 * shows how a classic gets here on the Classics page (A18), so it takes its words as props.
 * Every word comes from the CMS (steps); the block stays away while staff leave it empty. Since
 * LANDING-FIX-1a the live offer line sits above Join free for visitors.
 * Who shows it: WebsiteHomePage. What it calls: OfferClosingLine.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { OfferClosingLine } from '@/features/join-prompt/components/OfferClosingLine';
import { languageAttributes } from '@/lib/text-direction';
import type { HomeSteps } from '@/schemas/websiteContent';

import { withBrand } from '../../lib/brandText';

/**
 * Renders the block.
 *
 * @param props.steps - the block's words from the CMS
 * @param props.language - the copy's language
 * @returns the section
 */
export function LandingSteps({ steps, language }: { steps: HomeSteps; language: string }) {
  return (
    <section
      aria-labelledby="landing-steps-heading"
      {...languageAttributes(language)}
      className="flex flex-col items-center gap-10 rounded-card bg-tint px-6 py-8 text-center lg:px-16 lg:py-14"
    >
      <h2 id="landing-steps-heading" className="m-0 type-title lg:type-display text-ink-heading">
        {withBrand(steps.heading)}
      </h2>
      <ol className="m-0 grid w-full list-none gap-6 p-0 md:grid-cols-3 md:gap-8">
        {steps.items.map((step, place) => (
          <li key={step.title} className="flex flex-col items-center gap-2">
            {/* The number is the list's own order; the circle repeats it for the eye. */}
            <span
              aria-hidden="true"
              className="inline-flex size-14 items-center justify-center rounded-full bg-chip-on font-story type-heading text-chip-on-text"
            >
              {place + 1}
            </span>
            <h3 className="m-0 mt-2 type-subheading text-ink-heading">{withBrand(step.title)}</h3>
            <p className="m-0 text-ink">{withBrand(step.body)}</p>
          </li>
        ))}
      </ol>
      {/* The one real deadline, above the last Join free, for visitors (LANDING-FIX-1a). */}
      <OfferClosingLine language={language} className="-mb-4 text-center" />
      <Link to="/sign-up" className={buttonClassName({ size: 'hero' })}>
        {withBrand(steps.button)}
      </Link>
    </section>
  );
}
