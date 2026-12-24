/**
 * How many banned accounts the twelve-month deletion is about, while it only counts (S1-E13-12).
 *
 * Who calls it: hooks/useBannedContentCount.ts. What it calls: admin_banned_content_count(), which checks
 * the role itself and never says which accounts.
 */
import { z } from 'zod';

import type { AppSupabaseClient } from '@/lib/supabase';

/** The shape admin_banned_content_count() answers; null while the switch is off or once it deletes. */
const bannedContentCountSchema = z
  .object({
    months: z.number(),
    notice_days: z.number(),
    over: z.number(),
    soon: z.number(),
    next_on: z.string().nullable(),
  })
  .nullable();

/** The count, for the Data requests page. */
export interface BannedContentCount {
  /** How many months the content of a banned account is kept. */
  months: number;
  /** How many days before the deletion the email leaves. */
  noticeDays: number;
  /** Accounts whose months are over. */
  over: number;
  /** Accounts whose months are over within those days. */
  soon: number;
  /** The next date, yyyy-mm-dd in Romanian time. */
  nextOn: string | null;
}

/**
 * Reads the count.
 *
 * @param client - the shared Supabase client
 * @returns the count, or null when there is nothing to show
 * Errors: throws when the call is refused or the answer has another shape.
 */
export async function fetchBannedContentCount(
  client: AppSupabaseClient,
): Promise<BannedContentCount | null> {
  const { data, error } = await client.rpc('admin_banned_content_count');
  if (error !== null) throw new Error(`Banned content count failed: ${error.code}`);
  const row = bannedContentCountSchema.parse(data);
  if (row === null) return null;
  return {
    months: row.months,
    noticeDays: row.notice_days,
    over: row.over,
    soon: row.soon,
    nextOn: row.next_on,
  };
}
