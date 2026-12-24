/**
 * Appeals against decisions, for staff: the list and the decision (story S1-E10-07; DSA art. 20;
 * architecture 1.8.4, screen 8.4).
 *
 * Who calls it: hooks/useAppeals.ts (AppealsPage).
 * What it calls next: admin_appeals_queue(), admin_decide_appeal() and admin_mark_appeal_reviewed()
 * (…_s1_e10_07_appeals.sql, …_qa7_03_same_moderator_appeals.sql).
 * Each checks the caller's role, staff session and, for a safeguarding case, the permission; the
 * decision refuses the moderator who made the original decision while someone else could decide
 * (art. 20(6): "not solely on the basis of automated means", and a different person where
 * possible). Overturning restores a hidden or removed item, lifts a sanction and approves a
 * removed picture; a raised rating stays. The person is told either way. When nobody else could
 * decide, the original decider does, and the owner reviews that appeal afterwards (QA-7, M1).
 */
import type { Enums } from '@/lib/database.types';
import type { AppSupabaseClient } from '@/lib/supabase';

import { failureFromCode, ModerationError, refusalFrom } from './moderationQueue';

/** An appeal's state. */
export type AppealStatus = Enums<'appeal_status'>;

/** One appeal as the staff page shows it. */
export interface StaffAppeal {
  id: string;
  reference: string;
  status: AppealStatus;
  statementReference: string;
  statementAction: Enums<'statement_action'>;
  caseReference: string | null;
  itemSummary: string | null;
  appellantHandle: string | null;
  explanation: string;
  originalDeciderHandle: string | null;
  /** False for the moderator who made the original decision, while someone else could decide. */
  mayDecide: boolean;
  createdAt: string;
  decidedAt: string | null;
  decidedByHandle: string | null;
  decisionNote: string | null;
  messageToPerson: string | null;
  /** True when the original decider decided the appeal, because nobody else could (QA-7). */
  decidedByOriginalDecider: boolean;
  /** Such an appeal, not yet reviewed by the owner. */
  needsOwnerReview: boolean;
  /** True only for an owner, on an appeal that needs the review. */
  mayMarkReviewed: boolean;
  /** The day it arrived by email, yyyy-mm-dd; null when the person sent it on the site (S1-E10-30). */
  receivedOn: string | null;
  recordedByHandle: string | null;
  /** How the answer reaches a person who can't sign in; null when they read it on the site. */
  answerBy: 'email' | 'hand' | null;
}

/** A decision on an appeal. */
export interface AppealDecision {
  outcome: 'upheld' | 'overturned';
  /** For the team only. */
  note: string;
  /** What the person reads: the reasons (art. 20(5)). */
  messageToPerson: string;
}

/**
 * How the answer goes, from the database's word.
 *
 * @returns 'email', 'hand', or null
 */
function answerRouteFrom(word: string | null): StaffAppeal['answerBy'] {
  return word === 'email' || word === 'hand' ? word : null;
}

/**
 * Lists appeals, oldest first.
 *
 * @param client - the shared Supabase client
 * @param status - open, upheld or overturned; empty for all
 * @returns the appeals
 * Errors: throws ModerationError('not_allowed') for anyone who doesn't decide appeals.
 */
export async function listAppeals(
  client: AppSupabaseClient,
  status: AppealStatus | '',
): Promise<StaffAppeal[]> {
  const { data, error } = await client.rpc('admin_appeals_queue', {
    status_filter: status === '' ? undefined : status,
  });
  if (error !== null) throw new ModerationError(failureFromCode(error.code));
  return data.map((row) => ({
    id: row.id,
    reference: row.reference,
    status: row.status,
    statementReference: row.statement_reference,
    statementAction: row.statement_action,
    caseReference: row.case_reference,
    itemSummary: row.item_summary,
    appellantHandle: row.appellant_handle,
    explanation: row.explanation,
    originalDeciderHandle: row.original_decider_handle,
    mayDecide: row.may_decide,
    createdAt: row.created_at,
    decidedAt: row.decided_at,
    decidedByHandle: row.decided_by_handle,
    decisionNote: row.decision_note,
    messageToPerson: row.message_to_person,
    decidedByOriginalDecider: row.decided_by_original_decider,
    needsOwnerReview: row.needs_owner_review,
    mayMarkReviewed: row.may_mark_reviewed,
    receivedOn: row.received_on,
    recordedByHandle: row.recorded_by_handle,
    answerBy: answerRouteFrom(row.answer_by),
  }));
}

/**
 * Decides one appeal.
 *
 * @param client - the shared Supabase client
 * @param appealId - the appeal's ID
 * @param decision - the outcome, the team's note and the words to the person
 * Errors: throws ModerationError: not_allowed (42501: the original decider while someone else
 *   could decide, or no permission), still_under_18 (23514 with that hint: the appeal opens an Adult
 *   story of an account that still says under 18, S1-E2-28), refused (23514: decided already, or a
 *   missing message).
 */
export async function decideAppeal(
  client: AppSupabaseClient,
  appealId: string,
  decision: AppealDecision,
): Promise<void> {
  const { error } = await client.rpc('admin_decide_appeal', {
    target_appeal_id: appealId,
    outcome: decision.outcome,
    note_text: decision.note,
    message_to_person: decision.messageToPerson,
  });
  if (error === null) return;
  const isStillUnder18 = error.code === '23514' && error.hint === 'still_under_18';
  throw isStillUnder18 ? new ModerationError('still_under_18') : refusalFrom(error);
}

/**
 * The owner marks an appeal the original decider decided as reviewed (QA-7, finding M1).
 *
 * @param client - the shared Supabase client
 * @param appealId - the appeal's ID
 * Errors: throws ModerationError: not_allowed (42501: not an owner), refused (23514: the appeal
 *   needs no review, or had one already).
 */
export async function markAppealReviewed(
  client: AppSupabaseClient,
  appealId: string,
): Promise<void> {
  const { error } = await client.rpc('admin_mark_appeal_reviewed', { target_appeal_id: appealId });
  if (error !== null) throw new ModerationError(failureFromCode(error.code));
}
