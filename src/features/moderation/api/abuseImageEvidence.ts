/**
 * The evidence about a suspected child sexual abuse image, on its safeguarding case (bundle
 * ADMIN-2, part e2b; Robert's brief of 2 Nov 2026, section 4).
 *
 * The image itself is deleted at once and never kept; what is kept is the case, the account, the
 * times, the scrambled IP address, the file's SHA-256 hash and a description for the police, for
 * 5 years or longer under a legal hold. The IP addresses stay 12 months, longer only when the police
 * ask for them in that time (S1-E10-23).
 * Who calls it: hooks/useAbuseImageEvidence.ts (AbuseImageEvidencePanel on the case page).
 * What it calls next: admin_abuse_image_evidence(), admin_describe_abuse_image(),
 * admin_set_evidence_hold() and admin_close_account_for_abuse_image()
 * (…_admin2_e2b_abuse_image_evidence.sql), and admin_hold_abuse_image_notice()
 * (…_s1_e10_18_report_route.sql). Each checks the safeguarding permission and writes
 * the audit log in the same transaction.
 */
import type { Json } from '@/lib/database.types';
import type { AppSupabaseClient } from '@/lib/supabase';

import { failureFromCode, ModerationError } from './moderationQueue';

/** The uploader's notice, which waits for the police report (S1-E10-18). */
export interface WaitingNotice {
  isWaiting: boolean;
  /** When it leaves on its own, police report or not (24 hours after the decision). */
  dueAt: string;
  sentAt: string | null;
  /** The police's request to wait longer, if one is recorded: the last day, who and their number. */
  policeHoldUntil: string | null;
  policeHoldName: string | null;
  policeHoldReference: string | null;
}

/** The two addresses copied when staff confirmed the image (S1-E10-23); null fields mean none held. */
export interface RecordAddresses {
  hasSignUpIp: boolean;
  /** The month whose key scrambled the sign-up address, or null. */
  signUpIpPeriod: string | null;
  /** The last session's full address; it may not be the one the picture was uploaded from. */
  sessionIp: string | null;
  sessionIpAt: string | null;
}

/** The police request behind a legal hold (S1-E10-23). */
export interface PoliceRequest {
  name: string;
  reference: string;
  /** The day they asked, "YYYY-MM-DD". */
  requestedOn: string;
}

/** The evidence, as the case page shows it (never a scrambled IP itself). */
export interface AbuseImageEvidence {
  id: string;
  source: 'moderator' | 'known_image_match';
  uploadedAt: string;
  reportedAt: string;
  fileSha256: string | null;
  hasScrambledIp: boolean;
  /** The month whose key scrambled the IP ("2026-11"), or null. */
  ipPeriod: string | null;
  description: string;
  describedBy: string | null;
  keepUntil: string;
  legalHold: boolean;
  legalHoldReason: string | null;
  policeRequest: PoliceRequest | null;
  /** The addresses, or null when none were copied or they are deleted. */
  addresses: RecordAddresses | null;
  /** When the addresses go, unless the police ask for them before then. */
  addressesUntil: string;
  /** True while a legal hold with a police request in time keeps them past that date. */
  addressesHeld: boolean;
  /** The case that holds an address for the same account when this record lacks one, or null. */
  addressesInCase: string | null;
  accountClosed: boolean;
  uploaderIsStaff: boolean;
  /** The uploader's language, for the message they get when their account is closed. */
  uploaderLocale: string;
  /** True once a referral to an authority is logged on the case (S1-E10-18). */
  policeReported: boolean;
  /** The notice, or null while the account wasn't closed from this case. */
  notice: WaitingNotice | null;
}

/** A JSON object's fields, or an empty object for anything else. */
function fieldsOf(value: Json | null): Record<string, Json | undefined> {
  if (value === null || typeof value !== 'object' || Array.isArray(value)) return {};
  return value;
}

/** Reads a text field, or null. */
function textOrNull(record: Record<string, Json | undefined>, key: string): string | null {
  const value = record[key];
  return typeof value === 'string' ? value : null;
}

/**
 * Reads the notice part of the answer.
 *
 * @param value - the "notice" object
 * @returns the notice, or null when none was made
 */
function noticeFrom(value: Json | undefined): WaitingNotice | null {
  const fields = fieldsOf(value ?? null);
  const dueAt = textOrNull(fields, 'dueAt');
  if (dueAt === null) return null;
  return {
    isWaiting: fields.isWaiting === true,
    dueAt,
    sentAt: textOrNull(fields, 'sentAt'),
    policeHoldUntil: textOrNull(fields, 'policeHoldUntil'),
    policeHoldName: textOrNull(fields, 'policeHoldName'),
    policeHoldReference: textOrNull(fields, 'policeHoldReference'),
  };
}

/**
 * Reads the addresses part of the answer.
 *
 * @param value - the "addresses" object
 * @returns the addresses, or null when the record has no such part
 */
function addressesFrom(value: Json | undefined): RecordAddresses | null {
  if (value === undefined || value === null) return null;
  const fields = fieldsOf(value);
  return {
    hasSignUpIp: textOrNull(fields, 'signUpIpScrambled') !== null,
    signUpIpPeriod: textOrNull(fields, 'signUpIpPeriod'),
    sessionIp: textOrNull(fields, 'sessionIp'),
    sessionIpAt: textOrNull(fields, 'sessionIpAt'),
  };
}

/**
 * Reads the police request part of the answer.
 *
 * @param value - the "policeRequest" object
 * @returns the request, or null when none is recorded
 */
function policeRequestFrom(value: Json | undefined): PoliceRequest | null {
  const fields = fieldsOf(value ?? null);
  const requestedOn = textOrNull(fields, 'requestedOn');
  if (requestedOn === null) return null;
  return {
    name: textOrNull(fields, 'name') ?? '',
    reference: textOrNull(fields, 'reference') ?? '',
    requestedOn,
  };
}

/**
 * Turns the database's JSON into the evidence, or null when the case has none.
 *
 * @param value - what admin_abuse_image_evidence() returned
 * @returns the evidence, or null
 */
export function evidenceFrom(value: Json | null): AbuseImageEvidence | null {
  const fields = fieldsOf(value);
  const id = textOrNull(fields, 'id');
  if (id === null) return null;
  return {
    id,
    source: textOrNull(fields, 'source') === 'moderator' ? 'moderator' : 'known_image_match',
    uploadedAt: textOrNull(fields, 'uploadedAt') ?? '',
    reportedAt: textOrNull(fields, 'reportedAt') ?? '',
    fileSha256: textOrNull(fields, 'fileSha256'),
    hasScrambledIp: fields.hasScrambledIp === true,
    ipPeriod: textOrNull(fields, 'ipPeriod'),
    description: textOrNull(fields, 'description') ?? '',
    describedBy: textOrNull(fields, 'describedBy'),
    keepUntil: textOrNull(fields, 'keepUntil') ?? '',
    legalHold: fields.legalHold === true,
    legalHoldReason: textOrNull(fields, 'legalHoldReason'),
    policeRequest: policeRequestFrom(fields.policeRequest),
    addresses: addressesFrom(fields.addresses),
    addressesUntil: textOrNull(fields, 'addressesUntil') ?? '',
    addressesHeld: fields.addressesHeld === true,
    addressesInCase: textOrNull(fields, 'addressesInCase'),
    accountClosed: fields.accountClosed === true,
    uploaderIsStaff: fields.uploaderIsStaff === true,
    uploaderLocale: textOrNull(fields, 'uploaderLocale') ?? 'ro',
    policeReported: fields.policeReported === true,
    notice: noticeFrom(fields.notice),
  };
}

/**
 * Reads the evidence about a case's picture.
 *
 * @param client - the shared Supabase client
 * @param caseId - the case
 * @returns the evidence, or null when the case has none
 * Errors: throws ModerationError('not_allowed') without the safeguarding permission.
 */
export async function fetchAbuseImageEvidence(
  client: AppSupabaseClient,
  caseId: string,
): Promise<AbuseImageEvidence | null> {
  const { data, error } = await client.rpc('admin_abuse_image_evidence', {
    target_case_id: caseId,
  });
  if (error !== null) throw new ModerationError(failureFromCode(error.code));
  return evidenceFrom(data);
}

/** One change a safeguarding moderator makes to the evidence or the account. */
export type EvidenceChange =
  | { kind: 'describe'; evidenceId: string; description: string }
  | {
      kind: 'hold';
      evidenceId: string;
      shouldHold: boolean;
      reason: string;
      policeRequest: PoliceRequest | null;
    }
  | { kind: 'close_account'; caseId: string; note: string; message: string }
  /** The police asked for the notice to wait; a null day ends that (S1-E10-18). */
  | {
      kind: 'hold_notice';
      caseId: string;
      policeName: string;
      policeReference: string;
      waitUntil: string | null;
    };

/**
 * Sends one change.
 *
 * @param client - the shared Supabase client
 * @param change - the change
 * Errors: throws ModerationError: 'refused' for a blank or too long text, 'not_allowed' without
 *   the safeguarding permission.
 */
export async function changeEvidence(
  client: AppSupabaseClient,
  change: EvidenceChange,
): Promise<void> {
  let result: { error: { code: string } | null };
  if (change.kind === 'describe') {
    result = await client.rpc('admin_describe_abuse_image', {
      evidence_id: change.evidenceId,
      description_text: change.description,
    });
  } else if (change.kind === 'hold') {
    result = await client.rpc('admin_set_evidence_hold', {
      evidence_id: change.evidenceId,
      should_hold: change.shouldHold,
      reason_given: change.reason,
      police_requested_on: change.policeRequest?.requestedOn,
      police_name: change.policeRequest?.name.trim(),
      police_reference: change.policeRequest?.reference.trim(),
    });
  } else if (change.kind === 'hold_notice') {
    result = await client.rpc('admin_hold_abuse_image_notice', {
      target_case_id: change.caseId,
      police_name: change.policeName,
      police_reference: change.policeReference,
      // The generated type can't say so, but a null day is how the wait ends.
      wait_until: change.waitUntil as string,
    });
  } else {
    result = await client.rpc('admin_close_account_for_abuse_image', {
      target_case_id: change.caseId,
      note_text: change.note,
      account_message: change.message,
    });
  }
  if (result.error !== null) throw new ModerationError(failureFromCode(result.error.code));
}
