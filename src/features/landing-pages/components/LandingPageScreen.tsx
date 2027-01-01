/**
 * LandingPageScreen: the public page at /c/<slug>, for contests and campaigns (story S1-E11-14;
 * bundle CONTESTS-13a1).
 *
 * It shows the live version in the visitor's interface language when the page has every text in it,
 * and in English otherwise (LOCALISE-2, S1-E18-21), "has ended" from the take-down date, and the app's own Not found
 * page when there is no page to show (none, archived or not live yet).
 * A contest's page also says "Sponsored by" when a sponsor's campaign credits the contest (bundle
 * SPONSORS-b3; S1-E12-02 criterion 3).
 * A page that rests (src/lib/restingPages.ts, S1-E20-19) leads to the home page instead.
 * The About us page ends with its live numbers (S1-E5-15), which no other page has.
 * Who shows it: the router. What it calls: usePublicLandingPage, LandingPageView, SponsoredByLine
 * and AboutNumbers.
 */
import { lazy, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { Navigate, useLocation, useParams } from 'react-router';

import { NotFoundPage } from '@/app/shell/NotFoundPage';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { SearchTitle } from '@/components/ui/SearchTitle';
import { SponsoredByLine } from '@/features/ads/components/SponsoredByLine';
import { landingLanguageShown } from '@/lib/landingPageRead';
import { homePathFor, isRestingLandingPage } from '@/lib/restingPages';
import type { LandingLanguage } from '@/schemas/landingPages';

import { usePublicLandingPage } from '../hooks/usePublicLandingPage';
import { wordsOf } from '../lib/blocks';
import { useLandingPageTranslation } from '../registerLandingPageTranslations';

import { LandingPageView } from './LandingPageView';

/** The About us page's live numbers, loaded only there (S1-E5-15). */
const AboutNumbers = lazy(() => import('./about/AboutNumbers'));

/**
 * The section a page ends with that staff don't write: the numbers, on the About us page only.
 *
 * @returns the section, or undefined on every other page
 */
function lastSectionOf(slug: string, language: LandingLanguage): ReactNode {
  return slug === 'about' ? <AboutNumbers language={language} /> : undefined;
}

/**
 * Renders the screen.
 *
 * @returns the page, or the way to the home page while this page rests
 */
export function LandingPageScreen() {
  const { slug = '' } = useParams();
  const { pathname } = useLocation();
  // The server forwards an opened address; this is for a link followed inside the app (S1-E20-19).
  if (isRestingLandingPage(slug)) return <Navigate replace to={homePathFor(pathname)} />;
  return <PublishedPage slug={slug} />;
}

/**
 * Renders the published version of one page.
 *
 * @param props - the page's name
 * @returns the page, a loading line, an error or Not found
 */
function PublishedPage({ slug }: { slug: string }) {
  const { i18n } = useTranslation();
  const { t } = useLandingPageTranslation();
  const page = usePublicLandingPage(slug, i18n.language);
  if (page.isError) {
    return (
      <PageContainer className="pt-12 pb-6">
        <Notice tone="error">{t('loadFailed')}</Notice>
      </PageContainer>
    );
  }
  // Grey blocks at the page's height until the words arrive (SPEED-2).
  if (page.data === undefined) return <PagePlaceholder />;
  if (page.data === null) return <NotFoundPage />;
  const { page: published, extras } = page.data;
  // The reader's own language when the page is complete in it, the whole English page otherwise.
  const language = landingLanguageShown(published.languages, i18n.language);
  const hero = published.content.blocks.find((block) => block.kind === 'hero');
  return (
    <PageContainer className="flex flex-col gap-4 pt-8 pb-12">
      {/* SEO-FIX-4: staff's search title or the hero's, then the site's name where it fits, the
          same text server/landing-preview.ts writes. */}
      {hero === undefined ? (
        <title>{t('documentTitle')}</title>
      ) : (
        <SearchTitle
          title={
            published.content.search?.[language]?.title.trim() || wordsOf(hero, language, 'title')
          }
        />
      )}
      {/* A contest's sponsor, if it has one today; other page types never have a credit. */}
      {published.type === 'contest' && <SponsoredByLine kind="contest_page" slug={slug} />}
      <LandingPageView
        content={published.content}
        language={language}
        hasEnded={published.state === 'ended'}
        takeDownOn={published.take_down_on}
        pageType={published.type}
        extras={extras}
        lastSection={lastSectionOf(slug, language)}
      />
    </PageContainer>
  );
}
