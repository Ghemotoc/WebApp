/**
 * useForgetLastPerson: empties what this browser remembers for one person when that person logs out or
 * another person logs in, so each person starts with an empty page memory.
 *
 * What it forgets: every answer in the data cache (TanStack Query keeps them for a few minutes, so
 * pages open fast), and the recent searches. A draft of a thread stays, under its writer's user ID
 * (useThreadDraft), so nobody loses words. The result of a step that works only once, such as the link
 * of an email, stays on the page that shows it (one-time-step.ts).
 * Who calls it: AppProviders. What it calls: useSession, the query cache and clearRecentSearches().
 */
import type { QueryClient } from '@tanstack/react-query';
import { useEffect, useRef } from 'react';

import { useSession } from '@/features/auth/hooks/useSession';
import { clearRecentSearches } from '@/features/search/lib/recentSearches';
import { canBeAskedAgain } from '@/lib/one-time-step';

/**
 * Follows who is logged in and forgets the last person when that changes. Logging in as a visitor
 * forgets nothing. It also runs when the session ended in another tab.
 *
 * @param queryClient - the app's data cache
 */
export function useForgetLastPerson(queryClient: QueryClient): void {
  const { userId } = useSession();
  const lastUserId = useRef(userId);

  useEffect(() => {
    const hasLeft = lastUserId.current !== null && lastUserId.current !== userId;
    lastUserId.current = userId;
    if (!hasLeft) return;
    // Step 1: answers of pages that are closed go at once.
    queryClient.removeQueries({ type: 'inactive' });
    // Step 2: what is on screen is emptied and read again, as the person who looks now.
    void queryClient.resetQueries({ predicate: canBeAskedAgain });
    // Step 3: what they searched for, which this browser keeps for everybody who uses it.
    clearRecentSearches();
  }, [queryClient, userId]);
}
