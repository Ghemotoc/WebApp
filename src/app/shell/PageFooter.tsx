/**
 * PageFooter: the Footer with the right words in its first place (FOOTER-SEO-1).
 * - On a story's page and in the reader: the story statement (CALM-9s), or the site's short line
 *   while the statement loads. The page summary never loads there, so the reader's script budget
 *   stays as it was (e2e/reader-performance.spec.ts).
 * - Everywhere else: the page's own summary (FooterPageSummary, loaded lazily), with the site's
 *   short line (common shell.footer.about) shown until it arrives.
 * Who uses it: AppLayout. What it calls: Footer, StoryFooterAbout, FooterPageSummary,
 * isStoryStatementPath, useSession and the LanguageMenu for the footer's end.
 */
import { lazy, Suspense } from 'react';
import { useTranslation } from 'react-i18next';
import { useLocation } from 'react-router';

import { useSession } from '@/features/auth/hooks/useSession';
import { LanguageMenu } from '@/features/language/components/LanguageMenu';
import type { StoryStatement } from '@/features/reading/api/storyStatement';
import { StoryFooterAbout } from '@/features/reading/components/StoryFooterAbout';

import { Footer } from './Footer';
import type { FooterPageValues } from './footerPageContext';
import { isStoryStatementPath } from './footerStoryPath';

/** The page summaries, loaded on their own so the first download stays inside its budget. */
const FooterPageSummary = lazy(() => import('./FooterPageSummary'));

/**
 * The site's short line: shown while the summary loads, and on a story's page until its
 * statement arrives.
 *
 * @returns the paragraph
 */
function SiteLine() {
  const { t } = useTranslation();
  return <p className="m-0 max-w-[56ch] type-meta text-on-footer">{t('shell.footer.about')}</p>;
}

/**
 * Picks the words for the footer's first place, as the file header describes.
 *
 * @param props.storyStatement - the statement a story's page gave, or null
 * @param props.pageValues - the words another page gave its summary, or null
 * @param props.pathname - the page's path
 * @param props.isSignedIn - true for a signed-in member
 * @returns the words
 */
function FooterWords({
  storyStatement,
  pageValues,
  pathname,
  isSignedIn,
}: {
  storyStatement: StoryStatement | null;
  pageValues: FooterPageValues | null;
  pathname: string;
  isSignedIn: boolean;
}) {
  if (storyStatement !== null) return <StoryFooterAbout statement={storyStatement} />;
  if (isStoryStatementPath(pathname)) return <SiteLine />;
  return (
    <Suspense fallback={<SiteLine />}>
      <FooterPageSummary pathname={pathname} isSignedIn={isSignedIn} pageValues={pageValues} />
    </Suspense>
  );
}

/**
 * Renders the footer for the page on screen.
 *
 * @param props.storyStatement - the statement a story's page gave, or null
 * @param props.pageValues - the words another page gave its summary, or null
 * @param props.hasTabBar - true while the floating tab bar is on screen
 * @returns the footer
 */
export function PageFooter({
  storyStatement,
  pageValues,
  hasTabBar,
}: {
  storyStatement: StoryStatement | null;
  pageValues: FooterPageValues | null;
  hasTabBar: boolean;
}) {
  const { pathname } = useLocation();
  const { userId } = useSession();
  return (
    <Footer
      about={
        <FooterWords
          storyStatement={storyStatement}
          pageValues={pageValues}
          pathname={pathname}
          isSignedIn={userId !== null}
        />
      }
      endSlot={<LanguageMenu placement="footer" />}
      hasTabBar={hasTabBar}
    />
  );
}
