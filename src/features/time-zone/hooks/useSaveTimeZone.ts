/**
 * useSaveTimeZone: sends the device's time zone once per visit, for a signed-in member (S1-E7-04).
 *
 * How: it waits for the `member_time_zone` switch, off until the Privacy notice names the time zone
 * (Vera and Laura, 23 Dec 2026). While it is off, or nobody is signed in, nothing is sent.
 * Who calls it: components/TimeZoneKeeper.tsx. What it calls: api/timeZone.ts.
 */
import { useEffect } from 'react';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useFeatureFlags } from '@/features/flags/hooks/useFeatureFlags';
import { deviceTimeZone } from '@/lib/local-time';

import { saveMyTimeZone } from '../api/timeZone';

/** Sends the zone; a failure waits for the next visit, because quiet hours still work without it. */
async function sendTimeZone() {
  try {
    await saveMyTimeZone(await requireClient(), deviceTimeZone());
  } catch (error) {
    console.warn('The time zone was not saved.', error);
  }
}

/**
 * Sends the time zone after signing in or opening the site.
 *
 * @param userId - the signed-in member, or null
 */
export function useSaveTimeZone(userId: string | null) {
  const isSwitchedOn = useFeatureFlags().isOn('member_time_zone', false);
  useEffect(() => {
    if (userId === null || !isSwitchedOn) return;
    void sendTimeZone();
  }, [userId, isSwitchedOn]);
}
