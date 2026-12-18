/**
 * useStoryListMoods: the moods the See all filter offers, only those on stories this reader may
 * see (MOODS-2; the same rule as useStoryListGenres).
 *
 * Who calls it: components/MoodFilterSelect.tsx. What it calls:
 * src/features/writing/api/moods.ts → story_list_moods(). The answer depends on the reader
 * (their age, blocks and country), so it is cached per person.
 */
import { useQuery } from '@tanstack/react-query';

import { useSession } from '@/features/auth/hooks/useSession';
import { fetchStoryListMoods, type Mood } from '@/features/writing/api/moods';
import { getSupabaseClient } from '@/lib/supabase';

/** Writers tick moods slowly, so five minutes is fresh enough. */
const moodsFreshMilliseconds = 5 * 60 * 1000;

/**
 * Loads the moods in use.
 *
 * @param isWanted - false while the filter panel is closed, so the list is read only when needed
 * @returns moods (empty while loading or when the read failed)
 */
export function useStoryListMoods(isWanted: boolean): Mood[] {
  const { userId, isKnown } = useSession();
  const moods = useQuery<Mood[]>({
    queryKey: ['story-list-moods', userId],
    enabled: isWanted && isKnown,
    staleTime: moodsFreshMilliseconds,
    queryFn: async () => {
      // Step 1: the client, or a plain error when the app has no database (shown as no moods).
      const client = await getSupabaseClient();
      if (client === null) throw new Error('The app is not connected to its database.');
      // Step 2: the moods in use on stories this reader may see.
      return fetchStoryListMoods(client);
    },
  });
  return moods.data ?? [];
}
