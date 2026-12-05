/**
 * LandingFacts: the lilac strip under the landing's hero (NEWLOOK-3b; board A02, the faces strip).
 *
 * Today it holds the facts line from the CMS ("Free classics · chapter 1 opens without signing
 * in · no ads based on what you read"). The faces of members 18 and over writing right now, with
 * their opt-out, join it in the faces row's own pull request after the page bundles (Robert,
 * 4 Dec 2026, 21:11 UTC). It stays away while the facts line is empty.
 * Who shows it: WebsiteHomePage. What it calls: nothing outside this file.
 */
import { languageAttributes } from '@/lib/text-direction';

import { withBrand } from '../../lib/brandText';

/**
 * Renders the strip.
 *
 * @param props.facts - the facts line from the CMS
 * @param props.language - the copy's language
 * @returns the strip, or nothing without facts
 */
export function LandingFacts({ facts, language }: { facts: string; language: string }) {
  if (facts.trim() === '') return null;
  return (
    <p
      {...languageAttributes(language)}
      className="m-0 rounded-card bg-tint px-6 py-6 text-center text-ink-heading lg:px-8"
    >
      {withBrand(facts)}
    </p>
  );
}
