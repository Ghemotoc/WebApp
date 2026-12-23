/**
 * Manual age checks for staff (story S1-E2-08, part 08b; board AdminUsers 8.5, the manual age
 * checks panel).
 *
 * Who calls it: hooks/useManualAgeChecks.ts.
 * What it calls next: admin_manual_age_checks() and admin_decide_manual_age_check()
 * (…_s1_e2_08b_manual_age_checks.sql, DIDIT-1b), and api/ageProofs.ts to delete a proof of age
 * before the decision. The database checks the role (owner, admin, moderator), logs each year of
 * birth shown, refuses a decision while a proof file remains and writes the decision to the audit
 * log.
 */
import type { Database } from '@/lib/database.types';
import type { AppSupabaseClient } from '@/lib/supabase';

import { deleteManualCheckProof } from './ageProofs';

/** One finished Didit check in the history. */
export interface AgeCheckAttempt {
  threshold: number;
  outcome: 'passed' | 'failed';
  method: Database['public']['Enums']['age_check_method'];
  at: string;
}

/** One open request, as staff see it. Never a picture, a document or the user ID. */
export interface ManualAgeCheckRequest {
  requestId: string;
  handle: string | null;
  birthYear: number | null;
  birthMonth: number | null;
  ageBand: Database['public']['Enums']['age_band'];
  ageCheckResult: Database['public']['Enums']['age_check_result'];
  requestedAt: string;
  answerBy: string;
  attempts: AgeCheckAttempt[];
  /** A proof of age waits to be looked at (DIDIT-1b). */
  hasProof: boolean;
  /** The nightly job deleted the proof after 30 days before anyone decided; listed first. */
  isProofExpired: boolean;
  /** Staff asked for the document to correct a wrong date of birth (S1-E2-28). */
  isForBirthDate: boolean;
}

/** What staff can decide. */
export type ManualDecision = 'passed_13' | 'passed_18' | 'refused';

/** Why a call was refused, in words the page can explain. */
export type ManualAgeCheckFailure =
  | 'not_allowed'
  | 'refused'
  | 'unreachable'
  // S1-E2-28: what is wrong with the date of birth typed from the document.
  | 'date_needed'
  | 'date_does_not_fit'
  | 'not_a_past_day'
  | 'unchanged'
  | 'proof_needed';

/** The database's hints about the date, which the page explains one by one. */
const dateFailures: ManualAgeCheckFailure[] = [
  'date_needed',
  'date_does_not_fit',
  'not_a_past_day',
  'unchanged',
  'proof_needed',
];

/** One decision, as the form gives it. */
export interface ManualDecisionChange {
  requestId: string;
  decision: ManualDecision;
  reason: string;
  /** The date of birth the document shows, when the account's is wrong; otherwise null. */
  correctedBirthDate: string | null;
}

/** The error a refused call throws. */
export class ManualAgeCheckError extends Error {
  constructor(public readonly failure: ManualAgeCheckFailure) {
    super(`Manual age check call failed: ${failure}`);
  }
}

/**
 * The failure for a database error: a hint about the date, 42501 not allowed, 23514 a refused
 * decision.
 *
 * @returns the failure
 */
function failureFrom({ code, hint }: { code?: string; hint?: string }): ManualAgeCheckFailure {
  const dateFailure = dateFailures.find((failure) => failure === hint);
  if (dateFailure !== undefined) return dateFailure;
  if (code === '42501') return 'not_allowed';
  if (code === '23514') return 'refused';
  return 'unreachable';
}

/**
 * Lists the open requests, oldest first.
 *
 * @param client - the shared Supabase client
 * @returns the requests
 * Errors: throws ManualAgeCheckError('not_allowed') for support, content editors and members.
 */
export async function listManualAgeChecks(
  client: AppSupabaseClient,
): Promise<ManualAgeCheckRequest[]> {
  const { data, error } = await client.rpc('admin_manual_age_checks');
  if (error !== null) throw new ManualAgeCheckError(failureFrom(error));
  return data.map((row) => ({
    requestId: row.request_id,
    handle: row.handle,
    birthYear: row.birth_year,
    birthMonth: row.birth_month,
    ageBand: row.age_band,
    ageCheckResult: row.age_check_result,
    requestedAt: row.requested_at,
    answerBy: row.answer_by,
    attempts: row.attempts as unknown as AgeCheckAttempt[],
    hasProof: row.has_proof,
    isProofExpired: row.proof_expired,
    isForBirthDate: row.is_for_birth_date,
  }));
}

/**
 * Records a decision on one request, after deleting its proof of age.
 *
 * @param client - the shared Supabase client
 * @param change - the request, the decision, the reason the person will read and, when the account's
 *   date of birth is wrong, the one the document shows
 * Errors: throws ManualAgeCheckError with the reason the database gave; unreachable when the
 *   files couldn't be deleted (the decision then waits, and the files stay for a retry).
 */
export async function decideManualAgeCheck(
  client: AppSupabaseClient,
  change: ManualDecisionChange,
): Promise<void> {
  const decision = {
    request_id: change.requestId,
    decision: change.decision,
    reason: change.reason,
    ...(change.correctedBirthDate === null
      ? {}
      : { corrected_birth_date: change.correctedBirthDate }),
  };
  // Step 1: the date is checked while the document still exists, so a slip can be read again.
  const checked = await client.rpc('admin_check_birth_date_of_proof', decision);
  if (checked.error !== null) throw new ManualAgeCheckError(failureFrom(checked.error));
  // Step 2: the files go first (board S12: "Deciding deletes the file"); the database refuses the
  // decision while one is still in the bucket.
  await deleteManualCheckProof(client, change.requestId).catch(() => {
    throw new ManualAgeCheckError('unreachable');
  });
  // Step 3: the decision, its reason, the result and the corrected date on the account.
  const { error } = await client.rpc('admin_decide_manual_age_check', decision);
  if (error !== null) throw new ManualAgeCheckError(failureFrom(error));
}
