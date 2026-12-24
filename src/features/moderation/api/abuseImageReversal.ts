/**
 * Reversing a decision about a suspected sexual image of a child: what the case page shows, the request,
 * its confirmation and the day the police were told (story S1-E10-29; Laura, LEGAL, and Nora, SAFETY,
 * 23 Dec 2026; GDPR art. 5(1)(d) and (e), 17(1) and 19).
 *
 * Who calls it: hooks/useAbuseImageReversal.ts and hooks/useOpenReversals.ts.
 * What it calls next: admin_abuse_image_reversal(), admin_reverse_abuse_image_decision(),
 * admin_confirm_abuse_image_reversal(), admin_withdraw_abuse_image_reversal(),
 * admin_log_reversal_told_police() and admin_open_abuse_image_reversals()
 * (…_s1_e10_29_reverse_abuse_image_decision.sql). Each checks the safeguarding permission and writes the
 * staff log itself; this file only passes the answers on.
 */
import type { Json } from '@/lib/database.types';
import type { AppSupabaseClient } from '@/lib/supabase';

import { failureFromCode, ModerationError } from './moderationQueue';

/** What was wrong with the decision. */
export type ReversalOutcome = 'not_abuse_image' | 'other_uploader';

/** What the case page shows about reversing the decision. */
export interface AbuseImageReversal {
  /** The decision stands, a request waits for another person, or the decision is reversed. */
  state: 'standing' | 'waiting' | 'done';
  /** The reader made the first decision, so someone else confirms. */
  needsOtherPerson: boolean;
  mayConfirm: boolean;
  /** The references of other standing records about the same account. */
  otherCases: string[];
  outcome: ReversalOutcome | null;
  reason: string;
  askedBy: string | null;
  askedAt: string | null;
  confirmedBy: string | null;
  confirmedAt: string | null;
  /** Nobody else held the permission, so one person decided alone. */
  confirmedAlone: boolean;
  pictureReturned: boolean;
  /** False while another decision keeps the account closed; null when it was never closed. */
  accountOpened: boolean | null;
  /** The record waits for the end of a police request. */
  keptForPolice: boolean;
  policeToTell: boolean;
  /** "YYYY-MM-DD", or null until staff log the day. */
  policeToldOn: string | null;
  /** A referral on the case is ticked as the police report. */
  reportedToPolice: boolean;
  /** "YYYY-MM-DD" while the police ask us to wait, that day included; else null. */
  policeWaitUntil: string | null;
  /** After a reversal: the request to wait that the member's notice carried, or null. */
  policeWaited: PoliceWait | null;
}

/** A request from the police not to tell the member yet. */
export interface PoliceWait {
  /** "YYYY-MM-DD". */
  until: string;
  name: string;
  reference: string;
}

/** One reversal that waits for someone, for Today. */
export interface OpenReversal {
  caseId: string;
  caseReference: string;
  /** To confirm, waiting for another person's confirmation, or the police to tell. */
  task: 'confirm' | 'wait' | 'police';
}

/** One change a safeguarding moderator makes. */
export type ReversalChange =
  | { kind: 'ask'; outcome: ReversalOutcome; reason: string }
  | { kind: 'confirm' }
  | { kind: 'withdraw' }
  | { kind: 'told_police'; toldOn: string };

/** A JSON object's fields, or an empty object for anything else. */
function fieldsOf(value: Json | null): Record<string, Json | undefined> {
  if (value === null || typeof value !== 'object' || Array.isArray(value)) return {};
  return value;
}

/** Reads a text, or null. */
function textOrNull(value: Json | undefined): string | null {
  return typeof value === 'string' ? value : null;
}

/** Reads the state; an unknown one counts as a decision that stands. */
function stateFrom(value: Json | undefined): AbuseImageReversal['state'] {
  return value === 'waiting' || value === 'done' ? value : 'standing';
}

/** Reads the outcome, or null before anyone asked. */
function outcomeFrom(value: Json | undefined): ReversalOutcome | null {
  return value === 'not_abuse_image' || value === 'other_uploader' ? value : null;
}

/** Reads the request to wait, or null when there was none. */
function policeWaitFrom(value: Json | undefined): PoliceWait | null {
  const fields = fieldsOf(value ?? null);
  const until = textOrNull(fields.until);
  if (until === null) return null;
  const name = textOrNull(fields.name) ?? '';
  return { until, name, reference: textOrNull(fields.reference) ?? '' };
}

/**
 * Turns the database's JSON into the reversal.
 *
 * @param value - what admin_abuse_image_reversal() returned
 * @returns the reversal, or null for a case that never had a record
 */
export function reversalFrom(value: Json | null): AbuseImageReversal | null {
  const fields = fieldsOf(value);
  if (textOrNull(fields.state) === null) return null;
  const otherCases = Array.isArray(fields.otherCases) ? fields.otherCases : [];
  return {
    state: stateFrom(fields.state),
    needsOtherPerson: fields.needsOtherPerson === true,
    mayConfirm: fields.mayConfirm === true,
    otherCases: otherCases.filter((reference) => typeof reference === 'string'),
    outcome: outcomeFrom(fields.outcome),
    reason: textOrNull(fields.reason) ?? '',
    askedBy: textOrNull(fields.askedBy),
    askedAt: textOrNull(fields.askedAt),
    confirmedBy: textOrNull(fields.confirmedBy),
    confirmedAt: textOrNull(fields.confirmedAt),
    confirmedAlone: fields.confirmedAlone === true,
    pictureReturned: fields.pictureReturned === true,
    accountOpened: typeof fields.accountOpened === 'boolean' ? fields.accountOpened : null,
    keptForPolice: fields.keptForPolice === true,
    policeToTell: fields.policeToTell === true,
    policeToldOn: textOrNull(fields.policeToldOn),
    reportedToPolice: fields.reportedToPolice === true,
    policeWaitUntil: textOrNull(fields.policeWaitUntil),
    policeWaited: policeWaitFrom(fields.policeWaited),
  };
}

/**
 * Reads the reversal of one case.
 *
 * @param client - the shared Supabase client
 * @param caseId - the case
 * @returns the reversal, or null for a case that never had a record
 * Errors: throws ModerationError('not_allowed') without the safeguarding permission.
 */
export async function fetchReversal(
  client: AppSupabaseClient,
  caseId: string,
): Promise<AbuseImageReversal | null> {
  const { data, error } = await client.rpc('admin_abuse_image_reversal', {
    target_case_id: caseId,
  });
  if (error !== null) throw new ModerationError(failureFromCode(error.code));
  return reversalFrom(data);
}

/** Calls the function behind one change. */
function callFor(client: AppSupabaseClient, caseId: string, change: ReversalChange) {
  const target = { target_case_id: caseId };
  if (change.kind === 'ask') {
    const answers = { outcome: change.outcome, reason_given: change.reason };
    return client.rpc('admin_reverse_abuse_image_decision', { ...target, ...answers });
  }
  if (change.kind === 'confirm') return client.rpc('admin_confirm_abuse_image_reversal', target);
  if (change.kind === 'withdraw') return client.rpc('admin_withdraw_abuse_image_reversal', target);
  return client.rpc('admin_log_reversal_told_police', { ...target, told_on: change.toldOn });
}

/**
 * Sends one change.
 *
 * @param client - the shared Supabase client
 * @param caseId - the case
 * @param change - the change
 * Errors: throws ModerationError: not_allowed without the permission, reversal_changed when someone else
 *   was faster or a value is missing, police_first while "someone else used the account" waits for the
 *   police, unreachable for anything else.
 */
export async function changeReversal(
  client: AppSupabaseClient,
  caseId: string,
  change: ReversalChange,
): Promise<void> {
  const { error } = await callFor(client, caseId, change);
  if (error === null) return;
  if (error.hint === 'police_first') throw new ModerationError('police_first');
  // P0002: nothing waits or stands any more. 23514: a request waits already, or a value is wrong.
  const hasChanged = error.code === 'P0002' || error.code === '23514';
  throw new ModerationError(hasChanged ? 'reversal_changed' : failureFromCode(error.code));
}

/** Reads the task; an unknown one is shown as one to confirm, so nobody overlooks it. */
function taskFrom(value: string): OpenReversal['task'] {
  return value === 'wait' || value === 'police' ? value : 'confirm';
}

/**
 * The reversals that wait for someone, oldest first.
 *
 * @param client - the shared Supabase client
 * @returns the list
 * Errors: throws ModerationError('not_allowed') without the safeguarding permission.
 */
export async function fetchOpenReversals(client: AppSupabaseClient): Promise<OpenReversal[]> {
  const { data, error } = await client.rpc('admin_open_abuse_image_reversals');
  if (error !== null) throw new ModerationError(failureFromCode(error.code));
  return data.map((row) => ({
    caseId: row.case_id,
    caseReference: row.case_reference,
    task: taskFrom(row.task),
  }));
}
