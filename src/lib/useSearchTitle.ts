/**
 * useSearchTitle: a public screen's <title> text, built by the same rule the server uses for the
 * first HTML (src/lib/searchTitle.ts; bundle SEO-FIX-4), so the tab, search results and crawlers
 * that run JavaScript all see the same title of about 50 to 60 characters.
 * Who calls it: the public screens' <title> elements (home, Read, Together, Help, guides, landing
 * pages and the chapter reader). What it calls: fitSearchTitle and the brand settings.
 */
import { useTranslation } from 'react-i18next';

import { brand } from '@/config/brand';

import { fitSearchTitle } from './searchTitle';
import { searchTitleExtras, type SearchTitleKind } from './searchTitleWords';

/**
 * Builds a screen's search title in the language the visitor reads the interface in.
 *
 * @param pageTitle - the screen's own title ("Getting started"); empty gives the site's name
 * @param kind - the kind of page, for its extra words; null for a page with none
 * @param extraParts - words of the page's own that go before the kind's words (a chapter's
 *   writer); none by default
 * @returns the title text
 */
export function useSearchTitle(
  pageTitle: string,
  kind: SearchTitleKind | null,
  extraParts: readonly string[] = [],
): string {
  const { i18n } = useTranslation();
  const kindWords = kind === null ? [] : searchTitleExtras(kind, i18n.language);
  return fitSearchTitle(pageTitle, [...extraParts, ...kindWords], brand.productName);
}
