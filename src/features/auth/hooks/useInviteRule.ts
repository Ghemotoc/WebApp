/**
 * useInviteRule: whether the join page knows yet if it is by invitation (S1-E2-37). Until the
 * switches have loaded the page draws grey shapes, so nobody reads "The test is by invitation"
 * while joining is open.
 *
 * Who calls it: SignUpPage.
 * What it calls: nothing; it reads what useFeatureFlags found.
 */
import { useEffect, useState } from 'react';

import type { useFeatureFlags } from '@/features/flags/hooks/useFeatureFlags';

/** How long the page waits for the switches before it shows the form anyway. */
export const inviteRuleWaitMilliseconds = 5000;

/**
 * Says what the join page may show.
 *
 * @param flags - the public switches as loaded so far
 * @returns isKnown (false while the page should wait) and isInviteOnly
 */
export function useInviteRule(flags: ReturnType<typeof useFeatureFlags>) {
  const [hasWaitedTooLong, setHasWaitedTooLong] = useState(false);
  // Step 1: a slow or lost answer must not keep the form away for good.
  useEffect(() => {
    const timer = window.setTimeout(() => setHasWaitedTooLong(true), inviteRuleWaitMilliseconds);
    return () => window.clearTimeout(timer);
  }, []);
  // Step 2: with no answer the form shows, and the database refuses what it must.
  const hasGivenUp = !flags.isLoaded && (flags.hasFailed || hasWaitedTooLong);
  return {
    isKnown: flags.isLoaded || hasGivenUp,
    isInviteOnly: flags.isOn('invite_only', !hasGivenUp),
  };
}
