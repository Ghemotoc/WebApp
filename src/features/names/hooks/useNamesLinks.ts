/**
 * useNamesLinks: the addresses of the names' pages in the language of the page ("/sv/character-names"
 * on the Swedish page), so nobody changes language by following a link (S1-E3-28).
 *
 * Who calls it: the components with links to a language, a letter or a page. What it calls:
 * characterNamesPath and pathAtPlace.
 */
import { useTranslation } from 'react-i18next';

import { characterNamesPath, type NamesAddress } from '@/lib/characterNames';
import { pathAtPlace } from '@/lib/websitePlace';

import { useNamesKind } from './useNamesKind';

/**
 * Gives the function that writes an address.
 *
 * @returns a function from a place ({ languageSlug: 'swedish', letter: 't' }) to its address; a
 *   part left out is the first page, no letter, the main page or the kind of names on this page
 */
export function useNamesLinks(): (place?: Partial<NamesAddress>) => string {
  const { i18n } = useTranslation();
  const kind = useNamesKind();
  return (place = {}) =>
    pathAtPlace(
      { country: '', language: i18n.language },
      characterNamesPath({ kind, languageSlug: null, letter: '', page: 1, ...place }),
    );
}
