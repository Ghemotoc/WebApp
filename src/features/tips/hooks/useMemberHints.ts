/**
 * useMemberHints: the signed-in member's tips for new members, and the two changes a tip makes:
 * counting a day it showed, and closing it for good (board A16).
 *
 * Who calls it: HomeTips (the Home box) and MemberHint (every hint in place).
 * What it calls: api/memberHints.ts, and useSession so a visitor who isn't signed in never asks.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';

import {
  closeHint,
  fetchMemberHints,
  noteHintShown,
  type HintKey,
  type MemberHints,
} from '../api/memberHints';

/** The query's first key; closing a tip changes the cached answer at once. */
export const memberHintsQueryKey = 'member-hints';

/**
 * Follows the member's tips. A failed read shows no tips: a tip is never needed to finish a task.
 *
 * @returns state (null while loading, signed out or after a failure)
 */
export function useMemberHints(): { state: MemberHints | null } {
  const { userId } = useSession();
  // One cache entry per person; the answer only changes when a tip is closed or counted, so it
  // stays fresh for the visit.
  const query = useQuery<MemberHints>({
    queryKey: [memberHintsQueryKey, userId],
    enabled: userId !== null,
    staleTime: Infinity,
    queryFn: async () => fetchMemberHints(await requireClient()),
  });
  return { state: query.data ?? null };
}

/**
 * Closes a tip for good. The cached answer changes first, so the tip leaves the page at once.
 *
 * @returns the mutation; mutate(key)
 */
export function useCloseHint() {
  const queryClient = useQueryClient();
  const { userId } = useSession();
  return useMutation({
    mutationFn: async (key: HintKey) => closeHint(await requireClient(), key),
    onMutate: (key: HintKey) => {
      // Step 1: mark it closed in the cache, keeping its count.
      queryClient.setQueryData<MemberHints>([memberHintsQueryKey, userId], (current) => {
        if (current === undefined) return current;
        const before = current.hints[key] ?? { timesShown: 0, lastShownOn: null, isClosed: false };
        return { ...current, hints: { ...current.hints, [key]: { ...before, isClosed: true } } };
      });
    },
  });
}

/**
 * Counts today as a day the hint showed (the database counts a day once). The cache is updated
 * the same way, so the hint isn't counted twice in one visit.
 *
 * @returns the mutation; mutate(key)
 */
export function useNoteHintShown() {
  const queryClient = useQueryClient();
  const { userId } = useSession();
  return useMutation({
    mutationFn: async (key: HintKey) => noteHintShown(await requireClient(), key),
    onMutate: (key: HintKey) => {
      queryClient.setQueryData<MemberHints>([memberHintsQueryKey, userId], (current) => {
        if (current === undefined) return current;
        const before = current.hints[key] ?? { timesShown: 0, lastShownOn: null, isClosed: false };
        const counted = {
          ...before,
          timesShown: before.timesShown + 1,
          lastShownOn: current.today,
        };
        return { ...current, hints: { ...current.hints, [key]: counted } };
      });
    },
  });
}
