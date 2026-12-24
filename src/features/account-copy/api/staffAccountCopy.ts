/**
 * Where a banned person's data copy stands, and sending a new link: the staff side (S1-E13-10).
 *
 * Who calls it: hooks/useStaffAccountCopy.ts. What it calls: admin_banned_copy() and
 * admin_send_banned_copy(), which check the role themselves and write the staff log. Staff never see the
 * link or the file.
 */
import { z } from 'zod';

import type { AppSupabaseClient } from '@/lib/supabase';

import { leftOutItemsSchema, type LeftOutItem } from './leftOutItems';

/** Why the link can't leave by itself. */
export type StaffCopyCheck = 'case_open' | 'child_image' | 'email_not_confirmed' | 'safeguarding';

/** The shape admin_banned_copy() answers; null without a live ban or while the switch is off. */
const staffCopySchema = z
  .object({
    checks: z.array(z.enum(['case_open', 'child_image', 'email_not_confirmed', 'safeguarding'])),
    may_send: z.boolean(),
    is_queued: z.boolean(),
    sent_at: z.string().nullable(),
    expires_at: z.string().nullable(),
    opened_at: z.string().nullable(),
    left_out: leftOutItemsSchema.nullable(),
  })
  .nullable();

/** Where the copy stands, for the account page. */
export interface StaffAccountCopy {
  /** Every reason that holds the link back; empty when it leaves by itself. */
  checks: StaffCopyCheck[];
  maySend: boolean;
  isQueued: boolean;
  sentAt: string | null;
  expiresAt: string | null;
  openedAt: string | null;
  /** Null when this role may not see the list. */
  leftOut: LeftOutItem[] | null;
}

/** The refusals the database names in its hint. */
const hintedFailures = ['note', 'not_banned', 'case_open', 'safeguarding'] as const;

/** Why a call failed, in words the page can explain. */
export type StaffCopyFailure = (typeof hintedFailures)[number] | 'not_allowed' | 'unreachable';

/** The error a refused call throws. */
export class StaffCopyError extends Error {
  constructor(public readonly failure: StaffCopyFailure) {
    super(`Data copy call failed: ${failure}`);
    this.name = 'StaffCopyError';
  }
}

/**
 * Turns a database refusal into a reason.
 *
 * @returns the hint when it names one, not_allowed for a role refusal, else unreachable
 */
function failureFrom(error: { code?: string; hint?: string | null }): StaffCopyFailure {
  const hinted = hintedFailures.find((failure) => failure === error.hint);
  if (hinted !== undefined) return hinted;
  return error.code === '42501' ? 'not_allowed' : 'unreachable';
}

/**
 * Reads where the copy stands.
 *
 * @param userId - the account
 * @returns the copy, or null when the account has none
 * Errors: throws StaffCopyError.
 */
export async function fetchStaffAccountCopy(
  client: AppSupabaseClient,
  userId: string,
): Promise<StaffAccountCopy | null> {
  const { data, error } = await client.rpc('admin_banned_copy', { target_user_id: userId });
  if (error !== null) throw new StaffCopyError(failureFrom(error));
  const parsed = staffCopySchema.safeParse(data);
  if (!parsed.success) throw new StaffCopyError('unreachable');
  if (parsed.data === null) return null;
  const row = parsed.data;
  return {
    checks: row.checks,
    maySend: row.may_send,
    isQueued: row.is_queued,
    sentAt: row.sent_at,
    expiresAt: row.expires_at,
    openedAt: row.opened_at,
    leftOut: row.left_out,
  };
}

/**
 * Sends the person a new link.
 *
 * @param note - what staff checked, for the staff log
 * Errors: throws StaffCopyError.
 */
export async function sendAccountCopyLink(
  client: AppSupabaseClient,
  userId: string,
  note: string,
): Promise<void> {
  const { error } = await client.rpc('admin_send_banned_copy', {
    target_user_id: userId,
    note_text: note,
  });
  if (error !== null) throw new StaffCopyError(failureFrom(error));
}
