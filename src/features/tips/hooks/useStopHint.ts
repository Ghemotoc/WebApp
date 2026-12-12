/**
 * useStopHint: closes a hint for new members when the member does what it explains (the brief's
 * stop rules: H1 a genre opened or followed, H2 who can comment changed, H4 the first chapter
 * published, H5 the first comment posted, H7 a writing guide opened).
 *
 * It is quiet on purpose: a failure never stops the member's own action, and the hint simply
 * stays for its remaining visits. A visitor's or staff account's hint is never asked about.
 * Who calls it: the pages whose own action stops a hint.
 * What it calls: close_member_hint() through api/memberHints.ts, and the cached tips, so a hint
 * on screen leaves at once; it loads none of the hints' screen code.
 */
import { useQueryClient } from '@tanstack/react-query';
import { useCallback } from 'react';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';

import { closeHint, type InPlaceHintKey, type MemberHints } from '../api/memberHints';

import { memberHintsQueryKey } from './useMemberHints';

/**
 * Gives a function that closes one hint in the background.
 *
 * @param key - which hint the page can stop
 * @returns stopHint(): call it when the member did what the hint explains
 */
export function useStopHint(key: InPlaceHintKey): () => void {
  const queryClient = useQueryClient();
  const { userId } = useSession();
  return useCallback(() => {
    if (userId === null) return;
    const cacheKey = [memberHintsQueryKey, userId];
    const state = queryClient.getQueryData<MemberHints>(cacheKey);
    // Nothing to do when the tips never loaded on this visit's pages, for staff, or when the
    // hint is already closed.
    if (state === undefined || state.isStaff || state.hints[key]?.isClosed === true) return;
    // Step 1: the hint leaves the page at once.
    const before = state.hints[key] ?? { timesShown: 0, lastShownOn: null, isClosed: false };
    queryClient.setQueryData<MemberHints>(cacheKey, {
      ...state,
      hints: { ...state.hints, [key]: { ...before, isClosed: true } },
    });
    // Step 2: the database remembers it; a failure is logged without personal data (rule 12).
    void requireClient()
      .then(async (client) => closeHint(client, key))
      .catch((error: unknown) => {
        console.warn('Could not close the tip', error instanceof Error ? error.name : 'unknown');
      });
  }, [queryClient, userId, key]);
}
