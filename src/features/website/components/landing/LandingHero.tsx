/**
 * LandingHero: the top of the landing page for visitors (NEWLOOK-3b; board A02, "the two-colour
 * title beside the sky panel with its paper passage and bookmark"; 56 px since LANDING-FIX-1a).
 *
 * On the left: the small line above the title (only when staff write one, LANDING-FIX-1a), the
 * title on two lines (the second in raspberry, #FF6B9A at night), the line under it, Join free and Start reading, and the note under the
 * buttons. On the right: the passage panel. Under 1024 px the panel moves under the words. Every
 * word comes from the published CMS version (never the locale files, decided 17 Oct 2026, 19:14);
 * the `lang` attribute is the copy's language, which can differ from the interface after a
 * fallback (WCAG 2.2, 3.1.2).
 * Who uses it: WebsiteHomePage. What it calls: HeadlineLines and LandingPassagePanel.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { languageAttributes } from '@/lib/text-direction';
import type { HomePageContent } from '@/schemas/websiteContent';

import { withBrand } from '../../lib/brandText';
import { HeadlineLines } from '../HeadlineLines';

import { LandingPassagePanel } from './LandingPassagePanel';

/** What the hero needs. */
interface LandingHeroProps {
  page: HomePageContent;
  language: string;
}

/**
 * The two buttons: Join free (the page's one main button) and Start reading.
 *
 * @returns the button row
 */
function HeroButtons({ page }: { page: HomePageContent }) {
  return (
    <div className="flex flex-wrap gap-3">
      <Link to="/sign-up" className={buttonClassName({ size: 'hero' })}>
        {withBrand(page.primaryButton)}
      </Link>
      <Link to="/discover" className={buttonClassName({ variant: 'secondary', size: 'hero' })}>
        {withBrand(page.secondaryButton)}
      </Link>
    </div>
  );
}

/**
 * Renders the hero.
 *
 * @returns the hero section
 */
export function LandingHero({ page, language }: LandingHeroProps) {
  return (
    // From 1024 px the words take two fifths and the classic passage three fifths, so the passage
    // has room to run longer (Robert, 12 Dec 2026, 16:14 UTC: "more like 40/60").
    <header className="grid items-center gap-12 pt-12 lg:grid-cols-[minmax(0,2fr)_minmax(0,3fr)] lg:gap-16 lg:pt-20">
      {/* Step 1: the words, on the left (or on top under 1024 px). */}
      <div {...languageAttributes(language)} className="flex min-w-0 flex-col gap-6">
        {/* The small line above the title, only when staff write one: no eyebrows unless they add
            something (Robert, 14 Dec 2026, 09:17 UTC; LANDING-FIX-1a). */}
        {page.eyebrow.trim() !== '' && <p className="eyebrow m-0">{withBrand(page.eyebrow)}</p>}
        {/* 56 px from 1024 px, one step under the old 72, so Join free stays in the first screen
            of an 800 px tall window (LANDING-FIX-1a, finding F8). */}
        <h1 className="m-0 type-display lg:type-display-2 break-words text-ink-heading">
          <HeadlineLines
            first={withBrand(page.headlineFirst)}
            second={withBrand(page.headlineSecond)}
          />
        </h1>
        <p className="m-0 max-w-[500px] type-lead text-ink">{withBrand(page.lede)}</p>
        <HeroButtons page={page} />
        {page.heroNote.trim() !== '' && (
          <p className="m-0 type-meta text-ink-muted">{withBrand(page.heroNote)}</p>
        )}
      </div>
      {/* Step 2: the passage panel, on the right (or underneath). */}
      <LandingPassagePanel />
    </header>
  );
}
