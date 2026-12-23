/**
 * LandingClosing: the last band of the home page, "Every story starts tangled." (S1-E11-85; the
 * drawing Robert approved on 23 Dec 2026): the shared closing band in pink with a line about the
 * free writing guides, Start writing and Read the writing guides, and the yarn along the bottom.
 * Every word comes from the CMS (closing); the band stays away while its heading is empty.
 * Who shows it: WebsiteHomePage. What it calls: ClosingBand.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { languageAttributes } from '@/lib/text-direction';
import type { HomeClosing } from '@/schemas/websiteContent';

import { withBrand } from '../../lib/brandText';

import { ClosingBand } from './ClosingBand';

/**
 * Renders the band.
 *
 * @param props.closing - the band's words from the CMS
 * @param props.language - the copy's language
 * @returns the band
 */
export function LandingClosing({ closing, language }: { closing: HomeClosing; language: string }) {
  return (
    <div {...languageAttributes(language)}>
      <ClosingBand
        place="below"
        heading={withBrand(closing.heading)}
        line={<p className="m-0 max-w-[560px] type-lead text-on-card">{withBrand(closing.body)}</p>}
        buttons={
          <>
            <Link to="/sign-up" className={buttonClassName({ size: 'hero' }, 'px-6')}>
              {withBrand(closing.primaryButton)}
            </Link>
            <Link
              to="/guides"
              className={buttonClassName({ variant: 'secondary', size: 'hero' }, 'px-6')}
            >
              {withBrand(closing.secondaryButton)}
            </Link>
          </>
        }
      />
    </div>
  );
}
