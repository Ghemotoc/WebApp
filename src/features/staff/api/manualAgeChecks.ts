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
}

/** What staff can decide. */
export type ManualDecision = 'passed_13' | 'passed_18' | 'refused';

/** Why a call was refused, in words the page can explain. */
export type ManualAgeCheckFailure = 'not_allowed' | 'refused' | 'unreachable';

/** The error a refused call throws. */
export class ManualAgeCheckError extends Error {
  constructor(public readonly failure: ManualAgeCheckFailure) {
    super(`Manual age check call failed: ${failure}`);
  }
}

/**
 * The failure for a database error code: 42501 not allowed, 23514 a refused decision.
 *
 * @returns the failure
 */
function failureFromCode(code: string | undefined): ManualAgeCheckFailure {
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
  if (error !== null) throw new ManualAgeCheckError(failureFromCode(error.code));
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
  }));
}

/**
 * Records a decision on one request, after deleting its proof of age.
 *
 * @param client - the shared Supabase client
 * @param change - the request, the decision and the reason the person will read
 * Errors: throws ManualAgeCheckError with the reason the database gave; unreachable when the
 *   files couldn't be deleted (the decision then waits, and the files stay for a retry).
 */
export async function decideManualAgeCheck(
  client: AppSupabaseClient,
  change: { requestId: string; decision: ManualDecision; reason: string },
): Promise<void> {
  // Step 1: the files go first (board S12: "Deciding deletes the file"); the database refuses the
  // decision while one is still in the bucket.
  await deleteManualCheckProof(client, change.requestId).catch(() => {
    throw new ManualAgeCheckError('unreachable');
  });
  // Step 2: the decision, its reason and the result on the account.
  const { error } = await client.rpc('admin_decide_manual_age_check', {
    request_id: change.requestId,
    decision: change.decision,
    reason: change.reason,
  });
  if (error !== null) throw new ManualAgeCheckError(failureFromCode(error.code));
}
