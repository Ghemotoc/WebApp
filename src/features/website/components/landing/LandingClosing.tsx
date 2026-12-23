/**
 * LandingClosing: the last band of the home page, "Every story starts tangled." (S1-E11-85; the
 * drawing Robert approved on 23 Dec 2026): a pink box with the heading, a line about the free
 * writing guides, Start writing and Read the writing guides, and a ball of yarn unravelling along
 * the bottom. The words always stay in front of the yarn. The picture is the About us page's own
 * (public/about/unravel.webp) and loads only near the end of the page.
 * Every word comes from the CMS (closing); the band stays away while its heading is empty.
 * Who shows it: WebsiteHomePage. What it calls: nothing.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { languageAttributes } from '@/lib/text-direction';
import type { HomeClosing } from '@/schemas/websiteContent';

import { withBrand } from '../../lib/brandText';

/**
 * Renders the band.
 *
 * @param props.closing - the band's words from the CMS
 * @param props.language - the copy's language
 * @returns the section
 */
export function LandingClosing({ closing, language }: { closing: HomeClosing; language: string }) {
  return (
    <section
      aria-labelledby="landing-closing-heading"
      {...languageAttributes(language)}
      className="relative overflow-hidden rounded-card bg-card-pink px-5 pt-8 pb-18 sm:p-16"
    >
      <div className="relative z-10 flex flex-col gap-8">
        <h2
          id="landing-closing-heading"
          className="m-0 type-title text-balance text-on-card lg:max-w-[720px] lg:type-display-2"
        >
          {withBrand(closing.heading)}
        </h2>
        <p className="m-0 max-w-[560px] type-lead text-on-card">{withBrand(closing.body)}</p>
        <div className="flex flex-wrap gap-3">
          <Link to="/sign-up" className={buttonClassName({ size: 'hero' }, 'px-6')}>
            {withBrand(closing.primaryButton)}
          </Link>
          <Link
            to="/guides"
            className={buttonClassName({ variant: 'secondary', size: 'hero' }, 'px-6')}
          >
            {withBrand(closing.secondaryButton)}
          </Link>
        </div>
        {/* Room for the end of the yarn under the buttons. */}
        <span aria-hidden="true" className="hidden h-7 sm:block lg:h-12" />
      </div>
      <img
        src="/about/unravel.webp"
        width={1100}
        height={283}
        alt=""
        loading="lazy"
        decoding="async"
        className="absolute right-3 bottom-6 h-auto w-[calc(100%-24px)] max-w-none sm:right-12 sm:bottom-12 sm:w-[calc(100%-96px)]"
      />
    </section>
  );
}
