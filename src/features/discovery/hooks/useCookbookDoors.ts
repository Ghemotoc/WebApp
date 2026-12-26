/**
 * useCookbookDoors: the four genre doors' counts under the Cookbooks and guides shelf (COOK-4e,
 * board K06).
 *
 * Who calls it: components/CookbookShelf.tsx. What it calls: api/cookbookDoors.ts →
 * cookbook_genre_counts(). The counts follow the languages the reader reads, like the genre
 * pages they open (MARKETS-2c), so a door never promises books its page doesn't list.
 */
import { useQuery } from '@tanstack/react-query';

import { useSession } from '@/features/auth/hooks/useSession';
import { useReadingLanguageFilter } from '@/features/language/hooks/useReadingLanguages';
import { getSupabaseClient } from '@/lib/supabase';
import { languageFilterFor } from '@/lib/storyListQuestion';

import { fetchCookbookDoors, type CookbookDoor } from '../api/cookbookDoors';
import { plainList } from '../lib/listAddresses';

import { storyListQueryKey } from './useStoryShelf';

/**
 * Loads the doors.
 *
 * @returns doors (an empty list while loading or when the read fails)
 */
export function useCookbookDoors() {
  const { userId, isKnown } = useSession();
  const reading = useReadingLanguageFilter();
  // The same language filter the cookbooks list gets, so the doors and the shelf agree.
  const language = languageFilterFor(plainList('cookbooks'), reading.languages ?? []);
  const doors = useQuery<CookbookDoor[]>({
    // Under the lists' key, so a block or a follow refreshes the counts with the rows.
    queryKey: [storyListQueryKey, 'cookbook-doors', userId, language],
    enabled: isKnown && reading.languages !== null,
    queryFn: async () => {
      const client = await getSupabaseClient();
      if (client === null) throw new Error('The app is not connected to its database.');
      return fetchCookbookDoors(client, language);
    },
  });
  return { doors: doors.data ?? [] };
}
