/**
 * The data of the pages with names for characters (S1-E3-28): a page, a list and new random names.
 *
 * Who calls them: NamesPage, NamesListPage, NameCard, TenNames and HelpMePick. What they call:
 * api/characterNames.ts. A visitor's first answer arrives with the page (server/start-data.ts).
 */
import { useQuery } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useAnswerOnPress } from '@/lib/useAnswerOnPress';

import {
  fetchNamesList,
  fetchNamesPage,
  fetchRandomNames,
  type RandomNamesChoice,
} from '../api/characterNames';

/**
 * Follows the main page or a language's page. It is asked once: asking again would swap the
 * random names while somebody reads them.
 *
 * @param languageSlug - the language of the names, or null for the main page
 * @returns the query: data is the page, or null when there is none
 */
export function useNamesPage(languageSlug: string | null) {
  const { i18n } = useTranslation();
  return useQuery({
    queryKey: ['names-page', languageSlug, i18n.language],
    staleTime: Infinity,
    queryFn: async () => fetchNamesPage(await requireClient(), i18n.language, languageSlug),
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
  return useQuery({
    queryKey: ['names-list', place.languageSlug, place.letter, place.page, i18n.language],
    staleTime: Infinity,
    queryFn: async () => fetchNamesList(await requireClient(), i18n.language, place),
  });
}

/**
 * Picks new random names when asked. The last ones stay until the next ones are here.
 *
 * @returns the last answer in `data`; `mutate` takes the language, the letter and how many
 */
export function useRandomNames() {
  const { i18n } = useTranslation();
  return useAnswerOnPress(async (choice: Omit<RandomNamesChoice, 'language'>) =>
    fetchRandomNames(await requireClient(), { ...choice, language: i18n.language }),
  );
}
