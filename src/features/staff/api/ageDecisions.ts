/**
 * Accounts whose date of birth is in doubt: the list staff decide on, and what the form that closes one
 * needs (story S1-E2-32; Laura, LEGAL, and Vera, PRIVACY, 23 Dec 2026).
 *
 * Who calls it: hooks/useAgeDecisions.ts. What it calls: admin_age_decisions_waiting() and
 * admin_age_closing(), which check the role themselves. Closing goes through actOnAccount()
 * (userManagement.ts), like every action on an account.
 */
import { z } from 'zod';

import { ageClosingReasons, type AgeClosingReason } from '@/features/moderation/api/sanctions';
import type { AppSupabaseClient } from '@/lib/supabase';

import { UserManagementError, userManagementFailureOf } from './userManagement';

/** The shape admin_age_decisions_waiting() answers. */
const waitingSchema = z.array(
  z.object({
    user_id: z.string(),
    handle: z.string().nullable(),
    country_code: z.string().nullable(),
    asked_at: z.string().nullable(),
    is_proof_missing: z.boolean(),
    decide_by: z.string(),
  }),
);

/** The reasons for which the database can refuse a closing right now. */
const closingProblems = ['not_yet', 'proof_waiting', 'proof_not_due', 'unknown_reason'] as const;

/** The shape admin_age_closing() answers; null while the rules for closed accounts are off. */
const closingSchema = z
  .object({
    language: z.string(),
    reasons: z.array(
      z.object({
        reason: z.enum(ageClosingReasons),
        message: z.string(),
        problem: z.enum(closingProblems).nullable(),
      }),
    ),
  })
  .nullable();

/** One account that waits for a decision. */
export interface AgeDecisionWaiting {
  userId: string;
  handle: string | null;
  countryCode: string | null;
  /** When we asked for proof; null when nobody asked. */
  askedAt: string | null;
  /** True when it can be closed because no proof came. */
  isProofMissing: boolean;
  /** The day to decide by, yyyy-mm-dd in Romanian time. */
  decideBy: string;
}

/** One reason in the form that closes an account. */
export interface AgeClosingChoice {
  reason: AgeClosingReason;
  /** The words for the person, in the language of the account. */
  message: string;
  /** Why this reason can't be used now; null when it can. */
  problem: (typeof closingProblems)[number] | null;
}

/**
 * Reads the accounts that wait, first to decide first.
 *
 * @param client - the shared Supabase client
 * @returns the accounts
 * Errors: throws UserManagementError (not_allowed, unreachable); a zod error for another shape.
 */
export async function fetchAgeDecisions(client: AppSupabaseClient): Promise<AgeDecisionWaiting[]> {
  const { data, error } = await client.rpc('admin_age_decisions_waiting');
  if (error !== null) throw new UserManagementError(userManagementFailureOf(error));
  return waitingSchema.parse(data).map((row) => ({
    userId: row.user_id,
    handle: row.handle,
    countryCode: row.country_code,
    askedAt: row.asked_at,
    isProofMissing: row.is_proof_missing,
    decideBy: row.decide_by,
  }));
}

/**
 * Reads what the form needs for one account.
 *
 * @param client - the shared Supabase client
 * @param userId - the account
 * @returns the four reasons, or null while closing because of age isn't in use
 * Errors: throws UserManagementError (not_allowed, unreachable); a zod error for another shape.
 */
export async function fetchAgeClosing(
  client: AppSupabaseClient,
  userId: string,
): Promise<AgeClosingChoice[] | null> {
  const { data, error } = await client.rpc('admin_age_closing', { target_user_id: userId });
  if (error !== null) throw new UserManagementError(userManagementFailureOf(error));
  return closingSchema.parse(data)?.reasons ?? null;
}
