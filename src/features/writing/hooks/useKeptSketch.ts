/**
 * useKeptSketch: the signed-in member's kept home page sketch, and Delete (KEEPIT-1).
 *
 * Who calls it: KeptSketchCard on Write. What it calls: api/keptSketch.ts and useSession, so
 * nobody signed out asks the database. Making a story from the card refreshes it through
 * keptSketchKey (useNewStoryForm), so the card goes once the sketch is chapter 1.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';

import { discardKeptSketch, fetchKeptSketch } from '../api/keptSketch';

/**
 * The cache key of a member's kept sketch.
 *
 * @param userId - the signed-in member, or null
 * @returns the key
 */
export function keptSketchKey(userId: string | null) {
  return ['kept-sketch', userId] as const;
}

/**
 * Follows the kept sketch and offers Delete.
 *
 * @returns the sketch (null when none, while loading or signed out), whether reading it failed,
 *   and the delete mutation
 */
export function useKeptSketch() {
  const { userId } = useSession();
  const queryClient = useQueryClient();
  const query = useQuery({
    queryKey: keptSketchKey(userId),
    enabled: userId !== null,
    queryFn: async () => fetchKeptSketch(await requireClient()),
  });
  const discard = useMutation({
    mutationFn: async () => discardKeptSketch(await requireClient()),
    onSuccess: async () => queryClient.invalidateQueries({ queryKey: keptSketchKey(userId) }),
  });
  return { sketch: query.data ?? null, loadFailed: query.isError, discard };
}
