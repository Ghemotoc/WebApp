/**
 * NotFoundPage: "This page isn't here", for any address the app doesn't know (story S1-E2-QA,
 * from Robert's staging check, 17 Oct 2026; redrawn in bundle 10 and, on the joining band, in
 * NEWLOOK-12b, board J29).
 *
 * It names the page, asks search engines to leave the address out (noindex) and shows the general
 * footer text (S1-E1-13). What the visitor sees is NotFoundBand, downloaded only here, so the
 * other pages, which carry this file, stay light (S1-E5-28).
 * Who shows it: the router's catch-all route (src/app/router.tsx), LandingPageScreen,
 * OlderAddressForward and LocalisedWebsiteLayout.
 * What it calls: NotFoundBand and useFooterPageValues.
 */
import { lazy, Suspense } from 'react';
import { useTranslation } from 'react-i18next';

import { useFooterPageValues } from './useFooterPageValues';

const NotFoundBand = lazy(async () => ({
  default: (await import('./NotFoundBand')).NotFoundBand,
}));

/**
 * Renders the page.
 *
 * @returns the "page not found" band
 */
export function NotFoundPage() {
  const { t } = useTranslation();
  // The general footer text: the address may look like a real page's ("/ro/search").
  useFooterPageValues({}, 'fallback');
  return (
    <>
      <title>{t('notFound.documentTitle')}</title>
      <meta name="robots" content="noindex" />
      {/* While the band loads, an empty screen keeps the footer from jumping up and down. */}
      <Suspense fallback={<div className="min-h-screen" />}>
        <NotFoundBand />
      </Suspense>
    </>
  );
}
