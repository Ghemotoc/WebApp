/**
 * The data of the pages with names for characters (S1-E3-28): a page, a list and new random names.
 *
 * Who calls them: NamesPage, NamesListPage, NameCard, TenNames and HelpMePick. What they call:
 * api/characterNames.ts. A visitor's first answer arrives with the page (server/start-data.ts).
 */
import { useQuery } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';

import { requireClient } from '@/features/account/hooks/useMyNames';
import type { NamesKind } from '@/lib/characterNames';
import { useAnswerOnPress } from '@/lib/useAnswerOnPress';

import {
  fetchNamesList,
  fetchNamesPage,
  fetchRandomNames,
  type RandomNamesChoice,
} from '../api/characterNames';

import { useNamesKind } from './useNamesKind';

/**
 * Follows the main page or a language's page. It is asked once: asking again would swap the
 * random names while somebody reads them.
 *
 * @param languageSlug - the language of the names, or null for the main page
 * @param ask - where it isn't the page's own: the kind, and whether the page is needed now
 * @returns the query: data is the page, or null when there is none
 */
export function useNamesPage(
  languageSlug: string | null,
  ask: { kind?: NamesKind; isNeeded?: boolean } = {},
) {
  const { i18n } = useTranslation();
  const pageKind = useNamesKind();
  const { kind = pageKind, isNeeded = true } = ask;
  return useQuery({
    queryKey: ['names-page', kind, languageSlug, i18n.language],
    enabled: isNeeded,
    staleTime: Infinity,
    queryFn: async () =>
      fetchNamesPage(await requireClient(), i18n.language, { kind, languageSlug }),
  });
}

/**
 * Follows one page of a list.
 *
 * @param place - the language of the names, the letter (empty for one list) and the page
 * @returns the query: data is the list, or null when there is none
 */
export function useNamesList(place: { languageSlug: string; letter: string; page: number }) {
  const { i18n } = useTranslation();
  const kind = useNamesKind();
  return useQuery({
    queryKey: ['names-list', kind, place.languageSlug, place.letter, place.page, i18n.language],
    staleTime: Infinity,
    queryFn: async () => fetchNamesList(await requireClient(), i18n.language, { ...place, kind }),
  });
}

/**
 * Picks new random names when asked. The last ones stay until the next ones are here.
 *
 * @returns the last answer in `data`; `mutate` takes the language, the letter and how many
 */
export function useRandomNames() {
  const { i18n } = useTranslation();
  const kind = useNamesKind();
  return useAnswerOnPress(async (choice: Omit<RandomNamesChoice, 'language' | 'kind'>) =>
    fetchRandomNames(await requireClient(), { ...choice, kind, language: i18n.language }),
  );
}
