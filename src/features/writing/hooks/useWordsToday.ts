/**
 * useWordsToday: the words the signed-in writer has written today, for the editor's Today box
 * (board D05; NEWLOOK-7b).
 *
 * Saving a chapter changes the count, so the editor reads it again after each save (the caller
 * passes the save's version as `freshness`).
 * Who calls it: EditorTodayBox. What it calls: api/wordsToday.ts and useSession, so nobody signed
 * out asks the database.
 */
import { useQuery } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';

import { fetchWordsToday, writingDayToday } from '../api/wordsToday';

/**
 * Follows today's words.
 *
 * @param freshness - changes whenever a save lands, so the count is read again
 * @returns the words, or null while loading, signed out or after a failure
 */
export function useWordsToday(freshness: number): number | null {
  const { userId } = useSession();
  const day = writingDayToday();
  const query = useQuery({
    queryKey: ['words-today', userId, day, freshness],
    enabled: userId !== null,
    queryFn: async () => fetchWordsToday(await requireClient(), day),
    // Keep the last number on screen while the next save's count loads.
    placeholderData: (previous) => previous,
  });
  return query.data ?? null;
}
