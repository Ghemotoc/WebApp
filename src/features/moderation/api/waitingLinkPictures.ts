/**
 * waitingLinkPictures: reads how many link picture files wait too long to be deleted (S1-E10-45).
 *
 * Who calls it: useWaitingLinkPictures (Today). What it calls: admin_waiting_link_pictures(), which
 * gives the number only, never a file, a story or a picture.
 */
import type { AppSupabaseClient } from '@/lib/supabase';

import { ModerationError, failureFromCode } from './moderationQueue';

/**
 * Reads the number.
 *
 * @param client - the shared Supabase client
 * @returns how many files have waited for more than 30 minutes
 * Errors: throws ModerationError('not_allowed') without the safeguarding permission.
 */
export async function fetchWaitingLinkPictures(client: AppSupabaseClient): Promise<number> {
  const { data, error } = await client.rpc('admin_waiting_link_pictures');
  if (error !== null) throw new ModerationError(failureFromCode(error.code));
  return data;
}
