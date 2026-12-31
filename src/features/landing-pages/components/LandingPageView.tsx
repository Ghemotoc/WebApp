/**
 * LandingPageView: a whole landing page, its hero box, then its blocks (story
 * S1-E11-14; bundle CONTESTS-13a1).
 *
 * Since NEWLOOK-3d (board A10 of the website new look) the top is LandingHero: an open hero with
 * the live count's yellow box beside the title. The plum theme is the board's open hero; gold,
 * sage and sky draw it in a box tinted from the pill palette (criterion 2: no colour of the
 * admin's own). From the take-down date the page says "Ended on 30 November" above
 * everything else (criterion 11; user story 1.10).
 * Who shows it: LandingPageScreen for visitors, and the editor's phone and desktop previews.
 * LANDING-FIX-1b: each page's hero has its own look (lib/heroLook.ts); the Write and Read heroes
 * take in the page's try_editor or first_chapter block (its "partner").
 * What it calls: LandingHero, then LandingBlockView for every block after it, handing each the
 * page's main button (LandingJoinButton), which the Steps block draws again under its steps.
 * A page that ends in its own call to action (LANDING-CTA) leaves the steps without the button,
 * so the main button isn't drawn three times on one page.
 */
import { Suspense, type ReactNode } from 'react';

import { formatCalendarDate } from '@/lib/local-time';
import type { LandingBlock, LandingContent, LandingLanguage } from '@/schemas/landingPages';

import type { LandingExtras } from '../api/landingPages';
import { useLandingPageTranslation } from '../registerLandingPageTranslations';

import { HeroTitle } from './HeroText';
import { ContestResultsBlock } from './ContestResultsBlock';
import { LandingBlockView } from './LandingBlockView';
import { LandingHero } from './LandingHero';
import { LandingJoinButton } from './LandingJoinButton';
import { heroPartnerOf, isAboutKind } from '../lib/heroLook';
import { languageAttributes } from '@/lib/text-direction';

/** What the view needs. */
interface LandingPageViewProps {
  content: LandingContent;
  language: LandingLanguage;
  /** True from the take-down date: the page says it has ended. */
  hasEnded: boolean;
  /** The page's type, for the ended note ("This contest has ended"). */
  pageType: string;
  /** The pictures and story cards (part a2a). */
  extras: LandingExtras;
  /** True in the editor's preview. */
  isPreview?: boolean;
  /** The take-down date (ISO), for "Ended on 30 November"; null when none was set. */
  takeDownOn?: string | null;
  /** A section that isn't one of the staff's blocks, at the page's end (About us: its numbers). */
  lastSection?: ReactNode;
}

/**
 * The last day a page ran: the day before its take-down date, so writing month's page, taken
 * down on 1 December, ended on 30 November.
 *
 * @param takeDownOn - the take-down date (ISO), or null
 * @returns the last day as an ISO date, or null
 */
function lastDayOf(takeDownOn: string | null): string | null {
  if (takeDownOn === null) return null;
  const day = new Date(`${takeDownOn}T12:00:00Z`);
  if (Number.isNaN(day.getTime())) return null;
  day.setUTCDate(day.getUTCDate() - 1);
  return day.toISOString().slice(0, 10);
}

/**
 * The line a page shows once it has ended: "This campaign has ended.", then "Ended on 30
 * November" when the date is known (story 1.10).
 *
 * @returns the status line
 */
function EndedLine({
  pageType,
  takeDownOn,
  language,
}: Pick<LandingPageViewProps, 'pageType' | 'language'> & { takeDownOn: string | null }) {
  const { t } = useLandingPageTranslation();
  const lastDay = lastDayOf(takeDownOn);
  // The type's line ("This campaign has ended."), then the last day when it is known.
  const typeLine = t(`ended.${pageType}`, { defaultValue: t('ended.campaign') });
  const text =
    lastDay === null
      ? typeLine
      : `${typeLine} ${t('ended.on', { date: formatCalendarDate(lastDay, language), lng: language })}`;
  return (
    <p
      role="status"
      className="m-0 rounded-card border border-border bg-surface p-4 font-semibold text-ink"
    >
      {text}
    </p>
  );
}

/**
 * What stands on the page while the About us sections load (ABOUT-3 keeps them in their own files;
 * no other page waits here): the lilac band with the title, already where they will be. It is at
 * least a window tall and stands for every block at once, so the footer and the later blocks never
 * show first and then jump (SPEED-2).
 *
 * @returns the band
 */
function WaitingHero({
  hero,
  language,
}: {
  hero: LandingBlock | undefined;
  language: LandingLanguage;
}) {
  return (
    <div className="min-h-dvh">
      <header className="rounded-card bg-card-lilac p-6 sm:p-12 lg:p-16">
        <HeroTitle hero={hero} language={language} titleSize="lg:type-display-1" />
      </header>
    </div>
  );
}

/**
 * Renders the page.
 *
 * @returns the article
 */
export function LandingPageView({
  content,
  language,
  hasEnded,
  pageType,
  extras,
  isPreview = false,
  takeDownOn = null,
  lastSection,
}: LandingPageViewProps) {
  // Step 1: the hero is the first block; the checks before publishing make sure there is one.
  const hero = content.blocks.find((block) => block.kind === 'hero');
  // LANDING-FIX-1b: the Write and Read heroes hold the page's try-it editor or first chapter
  // themselves, so that block is drawn inside the hero and left out of the list below.
  const partner = heroPartnerOf(hero, content.blocks);
  const rest = content.blocks.filter((block) => block.kind !== 'hero' && block !== partner);
  // The steps repeat the main button only on a page with no call to action of its own.
  const hasCallToAction = rest.some((block) => block.kind === 'call_to_action');
  const joinButton = hasCallToAction ? undefined : (
    <LandingJoinButton hero={hero} language={language} hasEnded={hasEnded} />
  );
  // ABOUT-3: the About us page marks itself, so its grey boxes drop their edge (board v5.6).
  const isAboutPage = rest.some((block) => isAboutKind(block.kind));
  return (
    <article
      {...languageAttributes(language)}
      data-about-page={isAboutPage ? '' : undefined}
      className="group/landing flex flex-col gap-16"
    >
      {hasEnded && <EndedLine pageType={pageType} takeDownOn={takeDownOn} language={language} />}
      <Suspense fallback={<WaitingHero hero={hero} language={language} />}>
        {/* Step 2: the hero box with the page's one h1 and the live count (board A10). */}
        <LandingHero
          hero={hero}
          partner={partner}
          content={content}
          theme={content.theme}
          language={language}
          hasEnded={hasEnded}
          extras={extras}
          isPreview={isPreview}
        />
        {/* Step 3: every other block, in the order the admin set, across the page (board A10). */}
        <div className="flex min-w-0 flex-col gap-16">
          {rest.map((block) => (
            <LandingBlockView
              key={block.id}
              block={block}
              language={language}
              extras={extras}
              isPreview={isPreview}
              joinButton={joinButton}
            />
          ))}
          {/* Step 4: a contest's published results (contests part b2b). */}
          {extras.results != null && <ContestResultsBlock results={extras.results} />}
          {/* Step 5: the page's own last section, if it has one (S1-E5-15). */}
          {lastSection}
        </div>
      </Suspense>
    </article>
  );
}
