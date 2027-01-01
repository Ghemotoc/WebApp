/**
 * FooterPageSummary: the footer's words for search engines on every page but a story's
 * (FOOTER-SEO-1; Robert, 19 Dec 2026, 14:54 UTC: the page description must be long again, change
 * on every page and use the keywords the SEO thread found). The rows, one per page in English and
 * Romanian, are in src/locales/<language>/footerPages.json, written by the SEO thread in "SEO:
 * footer page summaries for every page".
 *
 * Looks as the site's line looked before (type-meta, white, at most 56 characters a line; Robert,
 * 4 Dec 2026: the words sit beside the links, never in a band of their own).
 * The Footer loads this file lazily, so the 53 rows stay out of the first download, and AppLayout
 * never draws it on a story's page or in the reader (they keep the story statement, CALM-9s), so
 * the reader's script budget doesn't grow.
 * The summary is also the page's <meta name="description"> wherever the server wrote none
 * (pageDescription.ts, FOOTER-SEO-1 part 2).
 * Who uses it: AppLayout (through the Footer's `about`). What it calls: footerPageKeyFor, the
 * brand settings, i18next and showPageDescription.
 */
import { useEffect } from 'react';

import englishFooterPages from '@/locales/en/footerPages.json';
import romanianFooterPages from '@/locales/ro/footerPages.json';
import { brand } from '@/config/brand';
import { createNamespaceTranslations } from '@/lib/namespace-translations';

import { arrivalPage, type FooterPageValues } from './footerPageContext';
import { footerPageKeyFor, footerRowForMoment, footerRowToShow } from './footerPageKey';
import { descriptionToShow, showPageDescription } from './pageDescription';

const footerPagesTranslations = createNamespaceTranslations(
  'footerPages',
  romanianFooterPages,
  englishFooterPages,
);

/** What the summary needs. */
export interface FooterPageSummaryProps {
  /** The page's path, with or without a language in front. */
  pathname: string;
  /** True for a signed-in member (the home address is the Hub for them). */
  isSignedIn: boolean;
  /** The page's own words for its row, or null. */
  pageValues: FooterPageValues | null;
}

/**
 * Renders the page's summary as one paragraph.
 *
 * @returns the paragraph
 */
export default function FooterPageSummary({
  pathname,
  isSignedIn,
  pageValues,
}: FooterPageSummaryProps) {
  const { t } = footerPagesTranslations.useNamespaceTranslation();
  // Step 1: the row for this address ("story" never reaches here: AppLayout draws the statement).
  const addressChoice = footerPageKeyFor(pathname, isSignedIn);
  const addressKey = addressChoice === 'story' ? 'fallback' : addressChoice;
  // Step 2: the page's own row and words, where it gave them, without an offer that has ended.
  const key = footerRowForMoment(footerRowToShow(addressKey, pageValues), new Date());
  // Step 3: the row's words, with the site's name and the page's words in their places.
  const text = t(`pages.${key}`, { ...pageValues?.values, productName: brand.productName });
  // Step 4: the same words become the page's description where the server wrote none
  // (FOOTER-SEO-1 part 2; the server's words stay on the page they were written for).
  useEffect(() => {
    showPageDescription(descriptionToShow(pathname, text, arrivalPage));
  }, [pathname, text]);
  return <p className="m-0 max-w-[56ch] type-meta text-on-footer">{text}</p>;
}
