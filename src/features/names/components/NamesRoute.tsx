/**
 * NamesRoute: reads an address under /character-names or /character-last-names and shows its page
 * (S1-E3-28, S1-E3-34).
 *
 * One component serves every address, because the last part can be a letter or a page number
 * (src/lib/characterNames.ts reads it, for the server too).
 * Who calls it: src/app/router.tsx. What it calls: NamesPage or NamesListPage.
 */
import { useLocation } from 'react-router';

import { NotFoundPage } from '@/app/shell/NotFoundPage';
import { parseCharacterNamesPath } from '@/lib/characterNames';
import { pathWithoutPlace } from '@/lib/websitePlace';

import { NamesKindContext } from '../hooks/useNamesKind';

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
  const { kind, languageSlug, letter, page } = place;
  const isFirstPage = languageSlug === null || (letter === '' && page === 1);
  // The key starts the card, the steps and the ten names afresh for another language or kind.
  return (
    <NamesKindContext value={kind}>
      {isFirstPage ? (
        <NamesPage key={`${kind} ${languageSlug ?? ''}`} languageSlug={languageSlug} />
      ) : (
        <NamesListPage place={{ kind, languageSlug, letter, page }} />
      )}
    </NamesKindContext>
  );
}
