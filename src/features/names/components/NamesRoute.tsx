/**
 * NamesRoute: reads an address under /character-names and shows its page (S1-E3-28).
 *
 * One component serves every address, because the last part can be a letter or a page number
 * (src/lib/characterNames.ts reads it, for the server too).
 * Who calls it: src/app/router.tsx. What it calls: NamesPage or NamesListPage.
 */
import { useLocation } from 'react-router';

import { NotFoundPage } from '@/app/shell/NotFoundPage';
import { parseCharacterNamesPath } from '@/lib/characterNames';
import { pathWithoutPlace } from '@/lib/websitePlace';

import { NamesListPage } from './NamesListPage';
import { NamesPage } from './NamesPage';

/**
 * Renders the page of the address.
 *
 * @returns the page, or "This page isn't here" for an address no page can have
 */
export function NamesRoute() {
  const { pathname } = useLocation();
  const place = parseCharacterNamesPath(pathWithoutPlace(pathname));
  if (place === null) return <NotFoundPage />;
  const { languageSlug, letter, page } = place;
  // The key starts the card, the steps and the ten names afresh for another language.
  if (languageSlug === null || (letter === '' && page === 1)) {
    return <NamesPage key={languageSlug ?? ''} languageSlug={languageSlug} />;
  }
  return <NamesListPage place={{ languageSlug, letter, page }} />;
}
