/**
 * LandingSteps: "Start in 3 steps" on the home page (NEWLOOK-3b; redrawn in S1-E11-85, the
 * drawing Robert approved on 23 Dec 2026): the shared band of three steps on the red thread, the
 * live offer line and Join free.
 * Every word comes from the CMS (steps); the block stays away while staff leave it empty.
 * Who shows it: WebsiteHomePage. What it calls: ThreadSteps and OfferClosingLine.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { OfferClosingLine } from '@/features/join-prompt/components/OfferClosingLine';
import { languageAttributes } from '@/lib/text-direction';
import type { HomeSteps } from '@/schemas/websiteContent';

import { withBrand } from '../../lib/brandText';

import { ThreadSteps } from './ThreadSteps';

/**
 * Renders the block.
 *
 * @param props.steps - the block's words from the CMS
 * @param props.language - the copy's language
 * @returns the section
 */
export function LandingSteps({ steps, language }: { steps: HomeSteps; language: string }) {
  const items = steps.items.map((step) => ({
    title: withBrand(step.title),
    body: withBrand(step.body),
  }));
  return (
    <div {...languageAttributes(language)}>
      <ThreadSteps heading={withBrand(steps.heading)} steps={items}>
        {/* The one real deadline, above the last Join free, for visitors (LANDING-FIX-1a). */}
        <OfferClosingLine language={language} className="mb-5 text-center" />
        <Link to="/sign-up" className={buttonClassName({ size: 'hero' })}>
          {withBrand(steps.button)}
        </Link>
      </ThreadSteps>
    </div>
  );
}
