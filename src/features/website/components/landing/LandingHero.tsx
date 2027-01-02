/**
 * LandingHero: the top of the home page for visitors (NEWLOOK-3b; redrawn in S1-E11-85, the
 * drawing Robert approved on 23 Dec 2026: "three lines at every width, one sentence each").
 *
 * One lilac band. On the left the title, one sentence a line with the last in raspberry (#FF6B9A
 * at night), the line under it, Start writing and Start reading and the note under the buttons. On
 * the right a passage of a classic on paper. Under 1024 px the passage moves under the words.
 * Every word comes from the published CMS version (never the locale files, decided 17 Oct 2026,
 * 19:14); the `lang` attribute is the copy's language, which can differ from the interface after a
 * fallback (WCAG 2.2, 3.1.2).
 * Who uses it: WebsiteHomePage. What it calls: HeadlineLines and LandingPassagePanel; the title's
 * size is in LandingStyles.
 */
import type { CSSProperties } from 'react';
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { sentencesOf } from '@/lib/sentences';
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
 * The two buttons: the page's one main button to the sign-up, and Start reading.
 *
 * @returns the button row
 */
function HeroButtons({ page }: { page: HomePageContent }) {
  return (
    <div className="flex flex-wrap gap-3">
      <Link to="/sign-up" className={buttonClassName({ size: 'hero' }, 'px-6')}>
        {withBrand(page.primaryButton)}
      </Link>
      <Link
        to="/discover"
        className={buttonClassName({ variant: 'secondary', size: 'hero' }, 'px-6')}
      >
        {withBrand(page.secondaryButton)}
      </Link>
    </div>
  );
}

/**
 * The title, sized so that its longest sentence fits its column on one line.
 *
 * @returns the page's one h1
 */
function HeroHeadline({ page }: { page: HomePageContent }) {
  const first = withBrand(page.headlineFirst);
  const second = withBrand(page.headlineSecond);
  // The longest sentence decides the size (the rule is in LandingStyles).
  const lengths = [...sentencesOf(first).map((sentence) => sentence.text.length), second.length];
  const size = { '--headline-letters': Math.max(1, ...lengths) } as CSSProperties;
  return (
    // The size follows the column, so it is no fixed step of the type scale (data-look-exempt).
    <div className="landing-headline" style={size} data-look-exempt>
      <h1 className="headline-with-accent m-0 font-story font-semibold break-words text-ink-heading">
        <HeadlineLines first={first} second={second} />
      </h1>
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
    <header className="mt-4 grid gap-y-4 rounded-card bg-tint px-3 pt-8 pb-3 sm:mt-8 sm:gap-y-10 sm:p-10 lg:grid-cols-[minmax(0,1.1fr)_minmax(0,1fr)] lg:grid-rows-[auto_1fr] lg:gap-x-12 lg:p-16">
      <div {...languageAttributes(language)} className="flex min-w-0 flex-col gap-4">
        {/* The small line above the title, only when staff write one: no eyebrows unless they add
            something (Robert, 14 Dec 2026, 09:17 UTC; LANDING-FIX-1a). */}
        {page.eyebrow.trim() !== '' && <p className="eyebrow m-0">{withBrand(page.eyebrow)}</p>}
        <HeroHeadline page={page} />
      </div>
      <div {...languageAttributes(language)} className="flex min-w-0 flex-col">
        <p className="landing-lead m-0 mb-6 text-ink sm:mb-8" data-look-exempt>
          {withBrand(page.lede)}
        </p>
        <HeroButtons page={page} />
        {page.heroNote.trim() !== '' && (
          <p className="m-0 mt-4 type-meta text-ink-muted">{withBrand(page.heroNote)}</p>
        )}
      </div>
      <LandingPassagePanel />
    </header>
  );
}
