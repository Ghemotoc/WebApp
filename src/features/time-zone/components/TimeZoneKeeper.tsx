/**
 * TimeZoneKeeper: draws nothing; while someone is signed in, it keeps the time zone of their device
 * up to date, so quiet hours and reminders follow their own clock (S1-E7-04).
 *
 * Who shows it: AppLayout, once for the whole site. What it calls: useSession and useSaveTimeZone.
 */
import { useSession } from '@/features/auth/hooks/useSession';

import { useSaveTimeZone } from '../hooks/useSaveTimeZone';

/**
 * Runs the keeper.
 *
 * @returns nothing to draw
 */
export function TimeZoneKeeper() {
  const { userId } = useSession();
  useSaveTimeZone(userId);
  return null;
}
