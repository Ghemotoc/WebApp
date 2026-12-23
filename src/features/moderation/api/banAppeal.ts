/**
 * An appeal against a ban that came by email: what staff see on the account, and recording it (S1-E10-30;
 * DSA art. 20; Terms, section 9).
 *
 * Who calls it: hooks/useBanAppeal.ts. What it calls: admin_ban_appeal() and admin_record_appeal(), which
 * check the role themselves (moderation and support staff) and write the staff log.
 */
import { z } from 'zod';

import type { AppSupabaseClient } from '@/lib/supabase';

/** The shape admin_ban_appeal() answers; null when the account has no live ban. */
const banAppealSchema = z
  .object({
    decided_on: z.string().nullable(),
    appeal_until: z.string().nullable(),
    has_email: z.boolean(),
    appeal: z
      .object({
        reference: z.string(),
        status: z.enum(['open', 'upheld', 'overturned']),
        sent_on: z.string(),
      })
      .nullable(),
  })
  .nullable();

/** What the account page shows about appeals against the ban. */
export interface BanAppeal {
  /** The day of the decision, yyyy-mm-dd; null while the person hasn't been told about the ban. */
  decidedOn: string | null;
  /** The last day an email counts as in time, yyyy-mm-dd. */
  appealUntil: string | null;
  /** False when the address is deleted, so the answer goes by hand. */
  hasEmail: boolean;
  /** The newest appeal against this ban. */
  appeal: { reference: string; status: 'open' | 'upheld' | 'overturned'; sentOn: string } | null;
}

/** The refusals the database names in its hint. */
const hintedFailures = [
  'not_banned',
  'not_told',
  'received_on',
  'too_late',
  'explanation',
  'already_open',
] as const;

/** Why a call failed, in words the page can explain. */
export type BanAppealFailure = (typeof hintedFailures)[number] | 'not_allowed' | 'unreachable';

/** The error a refused call throws. */
export class BanAppealError extends Error {
  constructor(public readonly failure: BanAppealFailure) {
    super(`Ban appeal call failed: ${failure}`);
    this.name = 'BanAppealError';
  }
}

/**
 * Turns a database refusal into a reason.
 *
 * @returns the hint when it names one, not_allowed for a role refusal, else unreachable
 */
function failureFrom(error: { code?: string; hint?: string | null }): BanAppealFailure {
  const hinted = hintedFailures.find((failure) => failure === error.hint);
  if (hinted !== undefined) return hinted;
  return error.code === '42501' ? 'not_allowed' : 'unreachable';
}

/**
 * Reads whether an appeal can be recorded, and the newest one.
 *
 * @param userId - the account
 * @returns the state, or null when the account has no live ban
 * Errors: throws BanAppealError.
 */
export async function fetchBanAppeal(
  client: AppSupabaseClient,
  userId: string,
): Promise<BanAppeal | null> {
  const { data, error } = await client.rpc('admin_ban_appeal', { target_user_id: userId });
  if (error !== null) throw new BanAppealError(failureFrom(error));
  const parsed = banAppealSchema.safeParse(data);
  if (!parsed.success) throw new BanAppealError('unreachable');
  const row = parsed.data;
  if (row === null) return null;
  return {
    decidedOn: row.decided_on,
    appealUntil: row.appeal_until,
    hasEmail: row.has_email,
    appeal:
      row.appeal === null
        ? null
        : {
            reference: row.appeal.reference,
            status: row.appeal.status,
            sentOn: row.appeal.sent_on,
          },
  };
}

/** An appeal as staff typed it. */
export interface EmailedAppeal {
  /** The day the email arrived, yyyy-mm-dd. */
  receivedOn: string;
  /** The person's words. */
  message: string;
}

/**
 * Records an appeal.
 *
 * @param userId - the banned account
 * @param appeal - the day it arrived and the person's words
 * @returns the appeal's number
 * Errors: throws BanAppealError.
 */
export async function recordAppeal(
  client: AppSupabaseClient,
  userId: string,
  appeal: EmailedAppeal,
): Promise<string> {
  const { data, error } = await client.rpc('admin_record_appeal', {
    target_user_id: userId,
    received_on: appeal.receivedOn,
    explanation: appeal.message,
  });
  if (error !== null) throw new BanAppealError(failureFrom(error));
  const parsed = z.object({ reference: z.string() }).safeParse(data);
  if (!parsed.success) throw new BanAppealError('unreachable');
  return parsed.data.reference;
}
