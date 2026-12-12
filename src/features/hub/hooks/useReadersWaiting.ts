/**
 * useReadersWaiting: how many readers wait for the next chapter of the story on the Writing card
 * (NEWLOOK-3c; boards A01 and A03).
 *
 * Who calls it: HomeWritingCard. What it calls: api/readersWaiting.ts, only while signed in and
 * once the card knows which story it shows.
 */
import { useQuery } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';

import { fetchReadersWaiting } from '../api/readersWaiting';

/** What the card gets: nothing yet, a count, or "fewer than 5" (hidden). */
export type ReadersWaiting =
  { kind: 'unknown' } | { kind: 'count'; count: number } | { kind: 'fewerThanFive' };

/**
 * Follows the number for one of the caller's stories.
 *
 * @param storySlug - the story, or null when the card shows none
 * @returns the state; a failed read stays unknown, so the card just leaves the words out
 */
export function useReadersWaiting(storySlug: string | null): ReadersWaiting {
  const { userId } = useSession();
  const waiting = useQuery<number | null>({
    queryKey: ['readers-waiting', userId, storySlug],
    enabled: userId !== null && storySlug !== null,
    queryFn: async () => fetchReadersWaiting(await requireClient(), storySlug ?? ''),
  });
  // Step 1: nothing to say while loading, after a failure or without a story.
  if (!waiting.isSuccess) return { kind: 'unknown' };
  // Step 2: null is the database's "fewer than 5"; a number is shown as it is.
  if (waiting.data === null) return { kind: 'fewerThanFive' };
  return { kind: 'count', count: waiting.data };
}
