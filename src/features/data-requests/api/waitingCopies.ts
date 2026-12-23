/**
 * The data copies of banned people that wait for a staff check (S1-E13-13; GDPR art. 12(3)).
 *
 * Who calls it: hooks/useWaitingCopies.ts. What it calls: admin_banned_copies_waiting(), which checks the
 * role itself and leaves out a case about a child for staff without the safeguarding permission.
 */
import { z } from 'zod';

import type { AppSupabaseClient } from '@/lib/supabase';

/** The shape admin_banned_copies_waiting() answers. */
const waitingCopiesSchema = z.array(
  z.object({
    user_id: z.string(),
    handle: z.string(),
    checks: z.array(z.enum(['case_open', 'child_image', 'email_not_confirmed'])),
    owed_for: z.enum(['ban', 'request', 'closing', 'twelve_months']),
    request_id: z.string().nullable(),
    request_reference: z.string().nullable(),
    due_on: z.string(),
  }),
);

/** One copy that waits. */
export interface WaitingCopy {
  userId: string;
  handle: string;
  /** What staff must check before the link may leave. */
  checks: Array<'case_open' | 'child_image' | 'email_not_confirmed'>;
  /** Why the person is owed a copy. */
  owedFor: 'ban' | 'request' | 'closing' | 'twelve_months';
  /** The data request; null when there is none or this role can't open it. */
  requestId: string | null;
  requestReference: string | null;
  /** The day it is due, yyyy-mm-dd in Romanian time. */
  dueOn: string;
}

/**
 * Reads the list, first due first.
 *
 * @param client - the shared Supabase client
 * @returns the copies that wait; an empty list when there are none, or for a role that can't send one
 * Errors: throws when the call fails for another reason or the answer has another shape.
 */
export async function fetchWaitingCopies(client: AppSupabaseClient): Promise<WaitingCopy[]> {
  const { data, error } = await client.rpc('admin_banned_copies_waiting');
  // A role that can't send copies has nothing to do here, so it sees no list and no error.
  if (error?.code === '42501') return [];
  if (error !== null) throw new Error(`Waiting copies failed: ${error.code}`);
  return waitingCopiesSchema.parse(data).map((row) => ({
    userId: row.user_id,
    handle: row.handle,
    checks: row.checks,
    owedFor: row.owed_for,
    requestId: row.request_id,
    requestReference: row.request_reference,
    dueOn: row.due_on,
  }));
}
