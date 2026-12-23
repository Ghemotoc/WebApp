/**
 * Saves the time zone of the member's device (S1-E7-04).
 *
 * Who calls it: hooks/useSaveTimeZone.ts.
 * What it calls next: save_my_time_zone() (…_s1_e7_04_quiet_hours_on_own_clock.sql), which keeps the
 * latest name on the member's own profile and ignores "UTC" and names it doesn't know.
 */
import type { AppSupabaseClient } from '@/lib/supabase';

/**
 * Sends the zone's name.
 *
 * @param client - the signed-in Supabase client
 * @param timeZone - the device's name for it ("Europe/Stockholm")
 * @returns nothing
 * @throws Error when the database refuses or can't be reached
 */
export async function saveMyTimeZone(client: AppSupabaseClient, timeZone: string): Promise<void> {
  const { error } = await client.rpc('save_my_time_zone', { device_time_zone: timeZone });
  // The zone itself stays out of the message, so it never reaches the error log.
  if (error !== null) throw new Error(`The time zone was not saved: ${error.message}`);
}
