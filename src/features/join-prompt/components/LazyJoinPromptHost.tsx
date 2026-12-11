/**
 * LazyJoinPromptHost: the place of the join prompt for visitors (board A19), loading its code
 * only for a visitor who isn't logged in, so no member's first download carries any of it, and a
 * visitor's only after the page itself.
 * Who shows it: AppLayout, on every page; it draws something only once the session is known and
 * nobody is logged in.
 * What it calls: JoinPromptHost, lazily.
 */
import { lazy, Suspense } from 'react';

import { useSession } from '@/features/auth/hooks/useSession';
import { useFeatureFlags } from '@/features/flags/hooks/useFeatureFlags';

const JoinPromptHost = lazy(() => import('./JoinPromptHost'));

/**
 * Renders the host for a visitor once its code has loaded (nothing while it loads: it opens later
 * anyway), and nothing for a member or while staff have the join_prompt flag off.
 *
 * @returns the host, or nothing
 */
export function LazyJoinPromptHost() {
  const { userId, isKnown } = useSession();
  const { isOn } = useFeatureFlags();
  if (!isKnown || userId !== null || !isOn('join_prompt', false)) return null;
  return (
    <Suspense fallback={null}>
      <JoinPromptHost />
    </Suspense>
  );
}
