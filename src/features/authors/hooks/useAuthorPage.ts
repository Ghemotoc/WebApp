/**
 * useAuthorPage and useAuthorPortrait: the page of a classic writer and its picture
 * (story S1-E5-17).
 *
 * Who calls them: AuthorPage and AuthorPortrait. What they call: api/authorPage.ts →
 * classic_author_page() and Storage. A visitor's first answer arrives with the page
 * (server/start-data.ts).
 */
import { useQuery } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';

import { fetchAuthorPage, fetchPortraitAddress } from '../api/authorPage';

/** A portrait's address works for 30 minutes; asking again after 20 keeps it fresh. */
const portraitFreshForMilliseconds = 20 * 60 * 1000;

/**
 * Follows a writer's page.
 *
 * @param slug - the writer's address name
 * @returns the query: data is the page, the address it moved to, or null for no page
 */
export function useAuthorPage(slug: string) {
  const { userId, isKnown } = useSession();
  const { i18n } = useTranslation();
  return useQuery({
    // The reader's age decides what counts, and the language which translation is shown.
    queryKey: ['author-page', slug, userId, i18n.language],
    enabled: isKnown,
    queryFn: async () => fetchAuthorPage(await requireClient(), slug),
  });
}

/**
 * Follows the address of a portrait.
 *
 * @param path - the file, or null for a writer without a portrait
 * @returns the query: data is the address, or null when there is none
 */
export function useAuthorPortrait(path: string | null) {
  return useQuery({
    queryKey: ['author-portrait', path],
    enabled: path !== null,
    staleTime: portraitFreshForMilliseconds,
    refetchInterval: portraitFreshForMilliseconds,
    queryFn: async () => (path === null ? null : fetchPortraitAddress(await requireClient(), path)),
  });
}
