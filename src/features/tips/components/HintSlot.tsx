/**
 * HintSlot: the place a hint for new members can show (board A16, H1 to H7), loading the hint's
 * code only for a signed-in member, so visitors and the reader's first download carry none of it
 * (S1-E4-01b, the reader's script budget).
 * Who shows it: Read (the genre chips), story settings (Who can comment), Story stats (the reads),
 * the chapter editor (under the top bar), the reader's comment box, another member's profile
 * (Report and Block) and Write (the top).
 * What it calls: MemberHint, lazily.
 */
import { lazy, Suspense } from 'react';

import { useSession } from '@/features/auth/hooks/useSession';

import type { MemberHintProps } from './MemberHint';

const MemberHint = lazy(() => import('./MemberHint'));

/**
 * Renders the hint's place: nothing for a visitor, the hint (when due) for a member.
 *
 * @param props - the hint, the control it explains, its link and its classes (MemberHint)
 * @returns the lazily loaded hint, or nothing
 */
export function HintSlot(props: MemberHintProps) {
  const { userId } = useSession();
  if (userId === null) return null;
  return (
    <Suspense fallback={null}>
      <MemberHint {...props} />
    </Suspense>
  );
}
